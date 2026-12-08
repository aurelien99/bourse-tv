import Foundation

/// Clôtures quotidiennes d’un symbole, telles que reçues. Jamais complétées.
struct DailyCloses: Equatable, Sendable {
    var symbol: String
    var points: [QuotePoint]
    /// Moment où ces clôtures ont vraiment été reçues.
    var receivedAt: Date
}

protocol CloseSource: Sendable {
    func dailyCloses(symbol: String) async throws -> DailyCloses
}

/// Une séance close, avec sa variation par rapport à la séance close précédente.
struct ClosedSession: Equatable, Sendable {
    var day: Date
    var close: Double
    var changePercent: Double
}

enum CloseMarket: Sendable {
    case paris
    case newYork

    var timeZone: TimeZone {
        switch self {
        case .paris: return TimeZone(identifier: "Europe/Paris") ?? .current
        case .newYork: return TimeZone(identifier: "America/New_York") ?? .current
        }
    }

    /// Minute locale après laquelle la clôture du jour est tenue pour définitive :
    /// fin de séance de `Sessions`, plus 10 minutes pour le fixing de clôture (marge non vérifiée).
    var settledAfter: Int {
        switch self {
        case .paris: return Sessions.parisHours.close + 10
        case .newYork: return Sessions.newYorkHours.close + 10
        }
    }
}

enum MarketClose {
    /// Séances closes, de la plus récente à la plus ancienne. Le point du jour est ignoré
    /// tant que la séance n’est pas finie : la date montrée est toujours celle d’une clôture.
    static func sessions(_ points: [QuotePoint], market: CloseMarket, now: Date) -> [ClosedSession] {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = market.timeZone
        var days: [(key: DateComponents, point: QuotePoint)] = []
        for point in points.sorted(by: { $0.time < $1.time }) where point.close.isFinite && point.close > 0 {
            let key = calendar.dateComponents([.year, .month, .day], from: Date(timeIntervalSince1970: point.time))
            if let last = days.last, last.key == key {
                days[days.count - 1].point = point
            } else {
                days.append((key, point))
            }
        }
        let closed = days.filter { isSettled($0.key, market: market, now: now, calendar: calendar) }
        guard closed.count >= 2 else { return [] }
        var result: [ClosedSession] = []
        for index in stride(from: closed.count - 1, to: 0, by: -1) {
            let previous = closed[index - 1].point.close
            let current = closed[index].point
            result.append(ClosedSession(
                day: Date(timeIntervalSince1970: current.time),
                close: current.close,
                changePercent: (current.close - previous) / previous * 100
            ))
        }
        return result
    }

    /// Lit la réponse `v8/finance/chart` en intervalle 1d. Aucun point n’est complété.
    static func parseDaily(_ payload: Any, symbol: String, receivedAt: Date) -> DailyCloses? {
        guard let root = payload as? [String: Any],
              let chart = root["chart"] as? [String: Any],
              let result = (chart["result"] as? [Any])?.first as? [String: Any]
        else { return nil }
        return daily(result, symbol: symbol, receivedAt: receivedAt)
    }

    /// Lit la réponse `v8/finance/chart` en intervalle 5m. Aucun point n’est complété.
    static func parseIntraday(_ payload: Any, symbol: String, receivedAt: Date) -> IntradayCloses? {
        parseDaily(payload, symbol: symbol, receivedAt: receivedAt).map {
            IntradayCloses(symbol: $0.symbol, points: $0.points, receivedAt: $0.receivedAt)
        }
    }

    /// Lit la réponse `v7/finance/spark` en intervalle 1d, plusieurs symboles à la fois.
    static func parseSparkDaily(_ payload: Any, receivedAt: Date) -> [DailyCloses] {
        guard let root = payload as? [String: Any],
              let spark = root["spark"] as? [String: Any],
              let results = spark["result"] as? [Any]
        else { return [] }
        return results.compactMap { item in
            guard let item = item as? [String: Any],
                  let symbol = item["symbol"] as? String,
                  let response = (item["response"] as? [Any])?.first as? [String: Any]
            else { return nil }
            return daily(response, symbol: symbol, receivedAt: receivedAt)
        }
    }

    private static func daily(_ result: [String: Any], symbol: String, receivedAt: Date) -> DailyCloses? {
        guard let times = result["timestamp"] as? [Any],
              let quote = ((result["indicators"] as? [String: Any])?["quote"] as? [Any])?.first as? [String: Any],
              let closes = quote["close"] as? [Any]
        else { return nil }
        var points: [QuotePoint] = []
        for index in 0..<min(times.count, closes.count) {
            guard let time = (times[index] as? NSNumber)?.doubleValue,
                  let close = (closes[index] as? NSNumber)?.doubleValue,
                  time.isFinite, close.isFinite, close > 0
            else { continue }
            points.append(QuotePoint(time: time, close: close))
        }
        guard points.count >= 2 else { return nil }
        return DailyCloses(symbol: symbol, points: points, receivedAt: receivedAt)
    }

    static func isSettled(_ key: DateComponents, market: CloseMarket, now: Date, calendar: Calendar) -> Bool {
        guard let start = calendar.date(from: key),
              let settle = calendar.date(
                bySettingHour: market.settledAfter / 60,
                minute: market.settledAfter % 60,
                second: 0,
                of: start
              )
        else { return false }
        return now >= settle
    }
}

enum ChangeTone: Equatable, Sendable {
    case rise
    case fall
    case flat

    /// Même arrondi que le texte : +0,004 % s’affiche 0,00 % et reste neutre.
    init(_ change: Double) {
        let shown = (change * 100).rounded() / 100
        if !shown.isFinite || shown == 0 {
            self = .flat
        } else {
            self = shown > 0 ? .rise : .fall
        }
    }

    var symbolName: String {
        switch self {
        case .rise: return "arrow.up"
        case .fall: return "arrow.down"
        case .flat: return "equal"
        }
    }
}

enum DataFreshness: Equatable, Sendable {
    case current
    case late(since: Date)

    static let missedIntervals = 3.0

    static func make(receivedAt: Date, now: Date, interval: Duration) -> DataFreshness {
        let parts = interval.components
        let seconds = Double(parts.seconds) + Double(parts.attoseconds) / 1e18
        return now.timeIntervalSince(receivedAt) >= seconds * missedIntervals ? .late(since: receivedAt) : .current
    }

    static func lateText(_ freshness: DataFreshness, now: Date) -> String? {
        switch freshness {
        case .current:
            return nil
        case .late(let since):
            let clock = MarketFormat.clock(since)
            let sameDay = clock.day == MarketFormat.clock(now).day
            return String(format: L10n.text("Données en retard · dernière mise à jour à\u{00A0}%@"), sameDay ? clock.time : "\(clock.day) \(clock.time)")
        }
    }
}
