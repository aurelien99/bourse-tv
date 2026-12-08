import Foundation

enum MarketError: Error, Equatable {
    case throttled(Int)
    case timeout
    case badStatus(Int)
    case empty
    case backoff
}

actor MarketClient {
    static let shared = MarketClient()

    private let session: URLSession
    private var memory: [String: CachedQuote] = [:]
    private var chartCache: [String: (at: Date, value: ChartSeries)] = [:]
    private var dailyCache: [String: DailyCloses] = [:]
    private var searchCache: [String: (at: Date, value: [SearchHit])] = [:]
    private var fundCache: [String: (at: Date, value: Fundamentals)] = [:]
    private var capCache: [String: (day: String, value: Double)] = [:]
    private var intradayCache: [String: IntradayCloses] = [:]
    private var crumb: (cookie: String, value: String, at: Date)?
    private var pausedUntil = Date.distantPast
    private var failureStreak = 0

    init() {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.httpCookieAcceptPolicy = .always
        configuration.httpShouldSetCookies = true
        configuration.httpCookieStorage = HTTPCookieStorage()
        configuration.timeoutIntervalForRequest = 8
        session = URLSession(configuration: configuration)
    }

    func quotes(for symbols: [String]) async throws -> QuoteRefresh {
        try Task.checkCancellation()
        let unique = symbols.reduce(into: [String]()) { result, symbol in
            if !result.contains(symbol) { result.append(symbol) }
        }
        if unique.isEmpty {
            return QuoteRefresh(quotes: [], missing: [], skipped: true)
        }
        let now = Date()
        let due = unique.filter { isDue($0, now: now) }
        if due.isEmpty {
            let quotes = unique.compactMap { memory[$0]?.quote }
            let missing = unique.filter { memory[$0] == nil }
            return QuoteRefresh(quotes: quotes, missing: missing, skipped: true)
        }
        if now < pausedUntil {
            throw MarketError.backoff
        }
        let payload = try await json(sparkURL(due))
        try Task.checkCancellation()
        let parsed = Self.parseSpark(payload, receivedAt: now)
        var quotes: [Quote] = []
        var found = Set<String>()
        for var quote in parsed {
            let canonical = due.first { $0.caseInsensitiveCompare(quote.symbol) == .orderedSame } ?? quote.symbol
            quote.symbol = canonical
            if let label = DisplayName.preferred[canonical] {
                quote.name = label
            }
            memory[canonical] = CachedQuote(quote: quote, at: now)
            quotes.append(quote)
            found.insert(canonical)
        }
        noteSuccess()
        let missing = due.filter { !found.contains($0) }
        return QuoteRefresh(quotes: quotes, missing: missing, skipped: false)
    }

    func chart(symbol: String, range: RangeKey) async throws -> ChartSeries {
        try Task.checkCancellation()
        let key = "\(symbol):\(range.rawValue)"
        if let cached = chartCache[key] {
            let ttl: TimeInterval = range == .d1 ? 30 : 120
            if Date().timeIntervalSince(cached.at) < ttl { return cached.value }
        }
        if Date() < pausedUntil { throw MarketError.backoff }
        guard let endpoint = URL(string: "https://query1.finance.yahoo.com/v8/finance/chart/\(Self.encode(symbol))?range=\(range.rawValue)&interval=\(range.interval)&includePrePost=false") else {
            throw MarketError.empty
        }
        let payload = try await json(endpoint)
        try Task.checkCancellation()
        guard let series = Self.parseChart(payload, symbol: symbol, range: range), series.points.count >= 2 else {
            throw MarketError.empty
        }
        let funds = try await fundamentals(symbol)
        let candles = series.candles
        let merged = ChartSeries(
            symbol: series.symbol,
            range: range,
            currency: series.currency,
            instrument: series.instrument,
            previousClose: series.previousClose,
            open: funds.open ?? Self.sessionOpen(candles, range: range),
            averageVolume: funds.averageVolume ?? Self.meanVolume(candles, range: range),
            marketCap: funds.marketCap,
            pe: funds.pe,
            eps: funds.eps,
            beta: funds.beta,
            dividendYield: funds.dividendYield,
            points: series.points,
            candles: candles
        )
        chartCache[key] = (Date(), merged)
        return merged
    }

    /// Clôtures quotidiennes d’un mois, sans les fondamentaux. Le cache reste sous l’intervalle
    /// de rafraîchissement le plus court pour que `receivedAt` dise l’âge réel des données.
    func dailyCloses(symbol: String) async throws -> DailyCloses {
        try Task.checkCancellation()
        if let cached = dailyCache[symbol], Date().timeIntervalSince(cached.receivedAt) < 20 { return cached }
        if Date() < pausedUntil { throw MarketError.backoff }
        guard let endpoint = URL(string: "https://query1.finance.yahoo.com/v8/finance/chart/\(Self.encode(symbol))?range=1mo&interval=1d&includePrePost=false") else {
            throw MarketError.empty
        }
        let payload = try await json(endpoint)
        try Task.checkCancellation()
        guard let closes = MarketClose.parseDaily(payload, symbol: symbol, receivedAt: Date()) else {
            throw MarketError.empty
        }
        dailyCache[symbol] = closes
        return closes
    }

    /// Séries à 5 minutes sur 5 jours, pour le tracé du Match : la dernière séance close de Paris y figure
    /// même pendant la séance du jour. Même cache court que les clôtures quotidiennes.
    func intraday(symbol: String) async throws -> IntradayCloses {
        try Task.checkCancellation()
        if let cached = intradayCache[symbol], Date().timeIntervalSince(cached.receivedAt) < 20 { return cached }
        if Date() < pausedUntil { throw MarketError.backoff }
        guard let endpoint = URL(string: "https://query1.finance.yahoo.com/v8/finance/chart/\(Self.encode(symbol))?range=5d&interval=5m&includePrePost=false") else {
            throw MarketError.empty
        }
        let payload = try await json(endpoint)
        try Task.checkCancellation()
        guard let series = MarketClose.parseIntraday(payload, symbol: symbol, receivedAt: Date()) else {
            throw MarketError.empty
        }
        intradayCache[symbol] = series
        return series
    }

    /// Taille des lots de `v7/finance/spark` pour les clôtures quotidiennes. La limite réelle de Yahoo n’est pas vérifiée.
    static let sparkBatch = 10
    /// Appels `quoteSummary` simultanés au plus, pour les capitalisations.
    static let capConcurrency = 4

    /// Clôtures quotidiennes d’un mois pour plusieurs symboles, par lots de `sparkBatch`.
    /// Un lot refusé arrête la série : le recul existant s’applique et les lots déjà reçus sont gardés.
    func dailyCloses(symbols: [String]) async throws -> [DailyCloses] {
        try Task.checkCancellation()
        let now = Date()
        var result: [DailyCloses] = []
        var due: [String] = []
        for symbol in symbols where !result.contains(where: { $0.symbol == symbol }) {
            if let cached = dailyCache[symbol], now.timeIntervalSince(cached.receivedAt) < 20 {
                result.append(cached)
            } else if !due.contains(symbol) {
                due.append(symbol)
            }
        }
        var failure: Error?
        for start in stride(from: 0, to: due.count, by: Self.sparkBatch) {
            if Date() < pausedUntil {
                failure = MarketError.backoff
                break
            }
            let batch = Array(due[start..<min(start + Self.sparkBatch, due.count)])
            do {
                let payload = try await json(sparkDailyURL(batch))
                try Task.checkCancellation()
                let received = Date()
                for closes in MarketClose.parseSparkDaily(payload, receivedAt: received) {
                    guard let symbol = batch.first(where: { $0.caseInsensitiveCompare(closes.symbol) == .orderedSame }) else { continue }
                    var named = closes
                    named.symbol = symbol
                    dailyCache[symbol] = named
                    result.append(named)
                }
                noteSuccess()
            } catch is CancellationError {
                throw CancellationError()
            } catch {
                failure = error
                break
            }
        }
        if result.isEmpty, let failure { throw failure }
        return result
    }

    /// Capitalisations du jour : cache par jour de Paris en plus du cache de 10 minutes des fondamentaux.
    /// Une capitalisation absente n’est pas inventée : elle manque dans le résultat.
    func marketCaps(symbols: [String]) async -> [String: Double] {
        let day = Self.parisDay(Date())
        var caps: [String: Double] = [:]
        var due: [String] = []
        for symbol in symbols {
            if let cached = capCache[symbol], cached.day == day {
                caps[symbol] = cached.value
            } else if !due.contains(symbol) {
                due.append(symbol)
            }
        }
        await withTaskGroup(of: (String, Double?).self) { group in
            var pending = due[...]
            for _ in 0..<Self.capConcurrency {
                guard let symbol = pending.popFirst() else { break }
                group.addTask { (symbol, try? await self.fundamentals(symbol).marketCap) }
            }
            while let (symbol, value) = await group.next() {
                if let value, value > 0, value.isFinite {
                    caps[symbol] = value
                    capCache[symbol] = (day, value)
                }
                if let next = pending.popFirst() {
                    group.addTask { (next, try? await self.fundamentals(next).marketCap) }
                }
            }
        }
        return caps
    }

    private static func parisDay(_ date: Date) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = CloseMarket.paris.timeZone
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return "\(parts.year ?? 0)-\(parts.month ?? 0)-\(parts.day ?? 0)"
    }

    func search(_ query: String) async throws -> [SearchHit] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard (1...40).contains(trimmed.count), trimmed.unicodeScalars.allSatisfy({ $0.value >= 32 }) else { return [] }
        let key = trimmed.lowercased()
        if let cached = searchCache[key], Date().timeIntervalSince(cached.at) < 300 { return cached.value }
        if Date() < pausedUntil { throw MarketError.backoff }
        guard var url = URLComponents(string: "https://query2.finance.yahoo.com/v1/finance/search") else { return [] }
        url.queryItems = [
            URLQueryItem(name: "q", value: trimmed),
            URLQueryItem(name: "quotesCount", value: "8"),
            URLQueryItem(name: "newsCount", value: "0"),
        ]
        guard let endpoint = url.url else { return [] }
        let payload = try await json(endpoint)
        try Task.checkCancellation()
        let hits = Self.parseSearch(payload)
        searchCache[key] = (Date(), hits)
        return hits
    }

    private func isDue(_ symbol: String, now: Date) -> Bool {
        guard let cached = memory[symbol] else { return true }
        return now.timeIntervalSince(cached.at) >= Sessions.minimumAge(symbol: symbol, now: now)
    }

    private func noteBackoff() {
        failureStreak = min(failureStreak + 1, 5)
        var delay = 30.0
        var step = 1
        while step < failureStreak {
            delay *= 2
            step += 1
        }
        pausedUntil = Date().addingTimeInterval(min(delay, 300))
    }

    private func noteSuccess() {
        failureStreak = 0
        pausedUntil = .distantPast
    }

    private func fundamentals(_ symbol: String) async throws -> Fundamentals {
        if let cached = fundCache[symbol], Date().timeIntervalSince(cached.at) < 600 { return cached.value }
        guard Date() >= pausedUntil, let auth = await yahooAuth() else { return .empty }
        guard var url = URLComponents(string: "https://query1.finance.yahoo.com/v10/finance/quoteSummary/X") else { return .empty }
        url.percentEncodedPath = "/v10/finance/quoteSummary/\(Self.encode(symbol))"
        url.queryItems = [
            URLQueryItem(name: "modules", value: "price,summaryDetail,defaultKeyStatistics"),
            URLQueryItem(name: "crumb", value: auth.crumb),
        ]
        guard let endpoint = url.url else { return .empty }
        var request = URLRequest(url: endpoint)
        request.setValue(Self.userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue(auth.cookie, forHTTPHeaderField: "Cookie")
        do {
            let (data, response) = try await session.data(for: request)
            try Task.checkCancellation()
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            if status == 401 || status == 429 {
                noteBackoff()
                crumb = nil
                return .empty
            }
            guard (200..<300).contains(status),
                  let payload = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let summary = payload["quoteSummary"] as? [String: Any],
                  let result = (summary["result"] as? [Any])?.first as? [String: Any]
            else { return .empty }
            let price = result["price"] as? [String: Any] ?? [:]
            let detail = result["summaryDetail"] as? [String: Any] ?? [:]
            let stats = result["defaultKeyStatistics"] as? [String: Any] ?? [:]
            let value = Fundamentals(
                open: Self.raw(price["regularMarketOpen"]),
                marketCap: Self.raw(price["marketCap"]),
                pe: Self.raw(detail["trailingPE"]) ?? Self.raw(stats["trailingPE"]),
                eps: Self.raw(stats["trailingEps"]),
                beta: Self.raw(detail["beta"]) ?? Self.raw(stats["beta"]),
                dividendYield: Self.raw(detail["dividendYield"]) ?? Self.raw(detail["trailingAnnualDividendYield"]),
                averageVolume: Self.raw(detail["averageVolume"]) ?? Self.raw(detail["averageDailyVolume10Day"])
            )
            fundCache[symbol] = (Date(), value)
            return value
        } catch is CancellationError {
            throw CancellationError()
        } catch let error as URLError where error.code == .cancelled {
            throw CancellationError()
        } catch {
            return .empty
        }
    }

    private func yahooAuth() async -> (cookie: String, crumb: String)? {
        if let crumb, Date().timeIntervalSince(crumb.at) < 1800 { return (crumb.cookie, crumb.value) }
        guard let seedURL = URL(string: "https://fc.yahoo.com") else { return nil }
        var seed = URLRequest(url: seedURL)
        seed.setValue(Self.userAgent, forHTTPHeaderField: "User-Agent")
        guard (try? await session.data(for: seed)) != nil,
              let crumbURL = URL(string: "https://query1.finance.yahoo.com/v1/test/getcrumb")
        else { return nil }
        let cookie = session.configuration.httpCookieStorage?.cookies?
            .map { "\($0.name)=\($0.value)" }
            .joined(separator: "; ") ?? ""
        guard !cookie.isEmpty else { return nil }
        var crumbRequest = URLRequest(url: crumbURL)
        crumbRequest.setValue(Self.userAgent, forHTTPHeaderField: "User-Agent")
        crumbRequest.setValue(cookie, forHTTPHeaderField: "Cookie")
        guard let (data, response) = try? await session.data(for: crumbRequest),
              let status = (response as? HTTPURLResponse)?.statusCode
        else { return nil }
        if status == 429 {
            noteBackoff()
            return nil
        }
        let text = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard (200..<300).contains(status), !text.isEmpty, !text.contains("<"), !text.contains(" ") else { return nil }
        crumb = (cookie, text, Date())
        return (cookie, text)
    }

    private func json(_ url: URL) async throws -> Any {
        var request = URLRequest(url: url)
        request.setValue(Self.userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.cachePolicy = .reloadIgnoringLocalCacheData
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch is CancellationError {
            throw CancellationError()
        } catch let error as URLError where error.code == .cancelled {
            throw CancellationError()
        } catch let error as URLError where error.code == .timedOut {
            noteBackoff()
            throw MarketError.timeout
        }
        try Task.checkCancellation()
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        if status == 401 || status == 429 {
            noteBackoff()
            throw MarketError.throttled(status)
        }
        guard (200..<300).contains(status) else { throw MarketError.badStatus(status) }
        return try JSONSerialization.jsonObject(with: data)
    }

    private func sparkURL(_ symbols: [String]) -> URL {
        var components = URLComponents(string: "https://query1.finance.yahoo.com/v7/finance/spark")!
        components.queryItems = [
            URLQueryItem(name: "symbols", value: symbols.joined(separator: ",")),
            URLQueryItem(name: "range", value: "1d"),
            URLQueryItem(name: "interval", value: "5m"),
        ]
        return components.url!
    }

    private func sparkDailyURL(_ symbols: [String]) -> URL {
        var components = URLComponents(string: "https://query1.finance.yahoo.com/v7/finance/spark")!
        components.queryItems = [
            URLQueryItem(name: "symbols", value: symbols.joined(separator: ",")),
            URLQueryItem(name: "range", value: "1mo"),
            URLQueryItem(name: "interval", value: "1d"),
        ]
        return components.url!
    }

    private static let userAgent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Safari/605.1.15"

    private static func encode(_ symbol: String) -> String {
        var allowed = CharacterSet.alphanumerics
        allowed.insert(charactersIn: ".-=")
        return symbol.addingPercentEncoding(withAllowedCharacters: allowed) ?? symbol
    }

    private static func raw(_ value: Any?) -> Double? {
        if let number = value as? NSNumber { return number.doubleValue.isFinite ? number.doubleValue : nil }
        if let dict = value as? [String: Any] { return raw(dict["raw"]) }
        return nil
    }

    static func number(_ value: Any?) -> Double? {
        guard let number = value as? NSNumber else { return nil }
        let double = number.doubleValue
        return double.isFinite ? double : nil
    }

    static func parseSpark(_ payload: Any, receivedAt: Date) -> [Quote] {
        guard let root = payload as? [String: Any],
              let spark = root["spark"] as? [String: Any],
              let results = spark["result"] as? [Any]
        else { return [] }
        var quotes: [Quote] = []
        for item in results {
            guard let item = item as? [String: Any],
                  let response = (item["response"] as? [Any])?.first as? [String: Any],
                  let meta = response["meta"] as? [String: Any]
            else { continue }
            let closes = ((response["indicators"] as? [String: Any])?["quote"] as? [Any])?.first as? [String: Any]
            let points = closePoints(times: response["timestamp"], closes: closes?["close"])
            if let quote = quote(from: meta, points: points, receivedAt: receivedAt) { quotes.append(quote) }
        }
        return quotes
    }

    private static func parseChart(_ payload: Any, symbol: String, range: RangeKey) -> ChartSeries? {
        guard let root = payload as? [String: Any],
              let chart = root["chart"] as? [String: Any],
              let result = (chart["result"] as? [Any])?.first as? [String: Any],
              let meta = result["meta"] as? [String: Any]
        else { return nil }
        let quote = ((result["indicators"] as? [String: Any])?["quote"] as? [Any])?.first as? [String: Any]
        let points = downsample(closePoints(times: result["timestamp"], closes: quote?["close"]), max: 420)
        let candles = downsample(candles(from: result), max: 320)
        return ChartSeries(
            symbol: symbol,
            range: range,
            currency: meta["currency"] as? String ?? "USD",
            instrument: instrument(meta["instrumentType"]),
            previousClose: number(meta["previousClose"]) ?? number(meta["chartPreviousClose"]),
            open: nil,
            averageVolume: nil,
            marketCap: nil,
            pe: nil,
            eps: nil,
            beta: nil,
            dividendYield: nil,
            points: points,
            candles: candles
        )
    }

    private static func parseSearch(_ payload: Any) -> [SearchHit] {
        guard let root = payload as? [String: Any], let quotes = root["quotes"] as? [Any] else { return [] }
        var hits: [SearchHit] = []
        for item in quotes {
            guard let item = item as? [String: Any], let symbol = (item["symbol"] as? String)?.uppercased(), Symbols.isValid(symbol) else { continue }
            let kind = item["quoteType"] as? String
            guard kind == "EQUITY" || kind == "INDEX" || kind == "ETF" else { continue }
            let name = (item["shortname"] as? String) ?? (item["longname"] as? String) ?? symbol
            let exchange = item["exchDisp"] as? String ?? ""
            hits.append(SearchHit(symbol: symbol, name: name, exchange: exchange, kind: kind ?? ""))
            if hits.count == 8 { break }
        }
        return hits
    }

    private static func closePoints(times: Any?, closes: Any?) -> [QuotePoint] {
        guard let times = times as? [Any], let closes = closes as? [Any] else { return [] }
        var points: [QuotePoint] = []
        for index in 0..<min(times.count, closes.count) {
            guard let time = number(times[index]), let close = number(closes[index]) else { continue }
            points.append(QuotePoint(time: time, close: close))
        }
        return points
    }

    private static func candles(from result: [String: Any]) -> [Candle] {
        guard let times = result["timestamp"] as? [Any],
              let quote = ((result["indicators"] as? [String: Any])?["quote"] as? [Any])?.first as? [String: Any],
              let opens = quote["open"] as? [Any],
              let highs = quote["high"] as? [Any],
              let lows = quote["low"] as? [Any],
              let closes = quote["close"] as? [Any]
        else { return [] }
        let volumes = quote["volume"] as? [Any] ?? []
        var candles: [Candle] = []
        for index in 0..<times.count {
            guard let time = number(times[index]),
                  index < opens.count, let open = number(opens[index]),
                  index < highs.count, let high = number(highs[index]),
                  index < lows.count, let low = number(lows[index]),
                  index < closes.count, let close = number(closes[index])
            else { continue }
            candles.append(Candle(time: time, open: open, high: high, low: low, close: close, volume: index < volumes.count ? number(volumes[index]) : nil))
        }
        return candles
    }

    private static func quote(from meta: [String: Any], points: [QuotePoint], receivedAt: Date) -> Quote? {
        guard let symbol = meta["symbol"] as? String else { return nil }
        let price = number(meta["regularMarketPrice"]) ?? points.last?.close
        guard let price else { return nil }
        let previous = number(meta["previousClose"]) ?? number(meta["chartPreviousClose"]) ?? price
        let change = price - previous
        let trimmed = downsample(points, max: 80)
        let hint = number(meta["priceHint"]).map { Int($0) }
        return Quote(
            symbol: symbol,
            name: (meta["shortName"] as? String).flatMap { $0.isEmpty ? nil : $0 }
                ?? (meta["longName"] as? String).flatMap { $0.isEmpty ? nil : $0 }
                ?? symbol,
            exchange: (meta["fullExchangeName"] as? String).flatMap { $0.isEmpty ? nil : $0 }
                ?? (meta["exchangeName"] as? String) ?? "",
            currency: meta["currency"] as? String ?? "USD",
            instrument: instrument(meta["instrumentType"]),
            price: price,
            previousClose: previous,
            change: change,
            changePercent: previous == 0 ? 0 : (change / previous) * 100,
            dayHigh: number(meta["regularMarketDayHigh"]),
            dayLow: number(meta["regularMarketDayLow"]),
            volume: number(meta["regularMarketVolume"]),
            fiftyTwoWeekHigh: number(meta["fiftyTwoWeekHigh"]),
            fiftyTwoWeekLow: number(meta["fiftyTwoWeekLow"]),
            decimals: decimals(price, hint: hint),
            sparkline: trimmed.map(\.close),
            sparkTimes: trimmed.map(\.time),
            receivedAt: receivedAt
        )
    }

    private static func instrument(_ value: Any?) -> Instrument {
        switch value as? String {
        case "EQUITY": return .equity
        case "INDEX": return .index
        case "ETF": return .etf
        default: return .other
        }
    }

    private static func decimals(_ price: Double, hint: Int?) -> Int {
        if let hint, (0...6).contains(hint) { return hint }
        return abs(price) < 1 ? 4 : 2
    }

    private static func sessionOpen(_ candles: [Candle], range: RangeKey) -> Double? {
        guard let candle = range.intraday ? candles.first : candles.last else { return nil }
        return candle.open
    }

    private static func meanVolume(_ candles: [Candle], range: RangeKey) -> Double? {
        guard !range.intraday else { return nil }
        let volumes = candles.compactMap(\.volume).filter { $0 > 0 }
        guard !volumes.isEmpty else { return nil }
        return volumes.reduce(0, +) / Double(volumes.count)
    }

    private static func downsample<T>(_ items: [T], max count: Int) -> [T] {
        guard items.count > count, count > 1 else { return items }
        let step = Double(items.count - 1) / Double(count - 1)
        return (0..<count).compactMap { index in
            let itemIndex = Int((Double(index) * step).rounded())
            return items.indices.contains(itemIndex) ? items[itemIndex] : nil
        }
    }
}

private struct CachedQuote {
    var quote: Quote
    var at: Date
}

private struct Fundamentals: Sendable {
    var open: Double?
    var marketCap: Double?
    var pe: Double?
    var eps: Double?
    var beta: Double?
    var dividendYield: Double?
    var averageVolume: Double?
    static let empty = Fundamentals(open: nil, marketCap: nil, pe: nil, eps: nil, beta: nil, dividendYield: nil, averageVolume: nil)
}

extension MarketClient: CloseSource {}
extension MarketClient: ConstellationSource {}
extension MarketClient: MatchSource {}
