import Foundation

/// Séries à 5 minutes d’un symbole sur 5 jours, telles que reçues. Jamais complétées.
struct IntradayCloses: Equatable, Sendable {
    var symbol: String
    var points: [QuotePoint]
    var receivedAt: Date
}

/// Source du Match : clôtures quotidiennes et séries à 5 minutes. Injectée pour les tests.
protocol MatchSource: CloseSource {
    func intraday(symbol: String) async throws -> IntradayCloses
}

struct Duel: Hashable, Sendable {
    var left: String
    var right: String
}

/// Table des duels : chaque favori contre l’indice de sa place, puis CAC 40 contre S&P 500.
enum MatchDuels {
    static let parisIndex = "^FCHI"
    static let newYorkIndex = "^GSPC"
    static let indices = Duel(left: parisIndex, right: newYorkIndex)

    /// `.PA` contre le CAC 40, valeur américaine (lettres et chiffres, sans suffixe) contre le S&P 500.
    /// Autres places, indices, cryptos et paires de devises : pas de duel, sans erreur.
    static func index(for symbol: String) -> String? {
        if symbol.hasSuffix(".PA"), symbol.count > 3 { return parisIndex }
        let plain = !symbol.isEmpty && symbol.unicodeScalars.allSatisfy { CharacterSet.alphanumerics.contains($0) && $0.isASCII }
        return plain ? newYorkIndex : nil
    }

    static func duels(favorites: [String]) -> [Duel] {
        var result: [Duel] = []
        for symbol in favorites {
            guard let index = index(for: symbol) else { continue }
            let duel = Duel(left: symbol, right: index)
            if !result.contains(duel) { result.append(duel) }
        }
        result.append(indices)
        return result
    }
}

enum CampClock: Equatable, Sendable {
    /// Dernière séance close, jour de la séance.
    case close(day: Date)
    /// Séance de New York en cours : heure du dernier cours reçu.
    case live(at: Date)
}

struct TracePoint: Equatable, Sendable {
    var time: TimeInterval
    /// Variation depuis la clôture précédente, en %.
    var change: Double
}

struct MatchCamp: Equatable, Sendable {
    var symbol: String
    var name: String
    var clock: CampClock
    var price: Double
    var previousClose: Double
    var change: Double
    /// Points à 5 minutes de la séance montrée, rien d’autre.
    var trace: [TracePoint]
    var receivedAt: Date

    var tone: ChangeTone { ChangeTone(change) }
}

enum MatchSide: Equatable, Sendable {
    case left
    case right
}

struct TimeWindow: Equatable, Sendable {
    var start: TimeInterval
    var end: TimeInterval
}

struct DuelState: Equatable, Sendable {
    var duel: Duel
    var left: MatchCamp?
    var right: MatchCamp?
    /// `nil` : égalité, ou un camp indisponible.
    var leader: MatchSide?
    /// Écart arrondi à 2 décimales, en points de pourcentage, toujours positif.
    var gap: Double?
    var window: TimeWindow?
    var leftTrace: [TracePoint]
    var rightTrace: [TracePoint]
    /// Instants des changements de tête, dans la fenêtre commune seulement.
    var leadChanges: [TimeInterval]
    var differentHours: Bool

    var isUnavailable: Bool { left == nil && right == nil }
    var isTie: Bool { left != nil && right != nil && leader == nil }
    var receivedAt: Date? { [left?.receivedAt, right?.receivedAt].compactMap { $0 }.min() }
}

enum MatchModel {
    static func market(for symbol: String) -> CloseMarket {
        symbol.hasSuffix(".PA") || symbol == MatchDuels.parisIndex ? .paris : .newYork
    }

    /// Ticker, ou nom court de l’indice (« S&P 500 », « CAC 40 »).
    static func name(for symbol: String) -> String {
        if let preferred = DisplayName.preferred[symbol] { return preferred }
        return symbol.hasSuffix(".PA") ? String(symbol.dropLast(3)) : symbol
    }

    static func refresh(for duel: Duel, now: Date) -> Duration {
        Sessions.refreshInterval(symbols: [duel.left, duel.right], now: now)
    }

    /// Un camp de Paris est toujours à sa dernière séance close, même pendant la séance.
    /// Un camp de New York est vivant seulement si la séance du jour a des points et n’est pas close.
    static func camp(symbol: String, daily: DailyCloses?, intraday: IntradayCloses?, now: Date) -> MatchCamp? {
        guard let daily else { return nil }
        let market = market(for: symbol)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = market.timeZone
        let sessions = MarketClose.sessions(daily.points, market: market, now: now)
        let points = (intraday?.points ?? [])
            .filter { $0.close.isFinite && $0.close > 0 }
            .sorted { $0.time < $1.time }
        func key(_ time: TimeInterval) -> DateComponents {
            calendar.dateComponents([.year, .month, .day], from: Date(timeIntervalSince1970: time))
        }
        let received = [daily.receivedAt, intraday?.receivedAt].compactMap { $0 }.min() ?? daily.receivedAt

        let todayKey = key(now.timeIntervalSince1970)
        if market == .newYork,
           let latest = sessions.first,
           key(latest.day.timeIntervalSince1970) != todayKey,
           !MarketClose.isSettled(todayKey, market: market, now: now, calendar: calendar) {
            let today = points.filter { key($0.time) == todayKey && $0.time <= now.timeIntervalSince1970 }
            if let last = today.last {
                let previous = latest.close
                return MatchCamp(
                    symbol: symbol,
                    name: name(for: symbol),
                    clock: .live(at: Date(timeIntervalSince1970: last.time)),
                    price: last.close,
                    previousClose: previous,
                    change: (last.close - previous) / previous * 100,
                    trace: today.map { TracePoint(time: $0.time, change: ($0.close - previous) / previous * 100) },
                    receivedAt: received
                )
            }
        }

        guard let session = sessions.first else { return nil }
        let previous = session.close / (1 + session.changePercent / 100)
        let dayKey = key(session.day.timeIntervalSince1970)
        return MatchCamp(
            symbol: symbol,
            name: name(for: symbol),
            clock: .close(day: session.day),
            price: session.close,
            previousClose: previous,
            change: session.changePercent,
            trace: points.filter { key($0.time) == dayKey }.map { TracePoint(time: $0.time, change: ($0.close - previous) / previous * 100) },
            receivedAt: received
        )
    }

    /// Écart gauche moins droite, arrondi à 2 décimales comme le texte.
    static func gap(_ left: Double, _ right: Double) -> Double {
        let value = ((left - right) * 100).rounded() / 100
        return value == 0 ? 0 : value
    }

    /// Égalité tant que l’écart arrondi à 2 décimales est nul.
    static func leader(_ left: Double, _ right: Double) -> MatchSide? {
        let value = gap(left, right)
        if value == 0 { return nil }
        return value > 0 ? .left : .right
    }

    /// Fenêtre où les deux séances se chevauchent. `nil` si elles ne se croisent pas.
    static func window(_ left: [TracePoint], _ right: [TracePoint]) -> TimeWindow? {
        guard let leftStart = left.first?.time, let leftEnd = left.last?.time,
              let rightStart = right.first?.time, let rightEnd = right.last?.time
        else { return nil }
        let start = max(leftStart, rightStart)
        let end = min(leftEnd, rightEnd)
        return start < end ? TimeWindow(start: start, end: end) : nil
    }

    /// Changements de tête sur les instants communs de la fenêtre. Une égalité ne compte jamais :
    /// on compare chaque nouveau camp en tête au dernier camp qui menait.
    static func leadChanges(_ left: [TracePoint], _ right: [TracePoint], in window: TimeWindow?) -> [TimeInterval] {
        guard let window else { return [] }
        let rightByTime = Dictionary(right.map { ($0.time, $0.change) }, uniquingKeysWith: { _, last in last })
        var changes: [TimeInterval] = []
        var last: MatchSide?
        for point in left where point.time >= window.start && point.time <= window.end {
            guard let other = rightByTime[point.time], let lead = leader(point.change, other) else { continue }
            if let last, last != lead { changes.append(point.time) }
            last = lead
        }
        return changes
    }

    static func differentHours(_ left: CampClock, _ right: CampClock) -> Bool {
        switch (left, right) {
        case (.live, .live):
            return false
        case (.live, .close), (.close, .live):
            return true
        case let (.close(a), .close(b)):
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = CloseMarket.paris.timeZone
            return !calendar.isDate(a, inSameDayAs: b)
        }
    }

    static func state(duel: Duel, left: MatchCamp?, right: MatchCamp?) -> DuelState {
        guard let left, let right else {
            return DuelState(duel: duel, left: left, right: right, leader: nil, gap: nil, window: nil, leftTrace: [], rightTrace: [], leadChanges: [], differentHours: false)
        }
        let window = window(left.trace, right.trace)
        let inside: ([TracePoint]) -> [TracePoint] = { trace in
            guard let window else { return [] }
            return trace.filter { $0.time >= window.start && $0.time <= window.end }
        }
        return DuelState(
            duel: duel,
            left: left,
            right: right,
            leader: leader(left.change, right.change),
            gap: abs(gap(left.change, right.change)),
            window: window,
            leftTrace: inside(left.trace),
            rightTrace: inside(right.trace),
            leadChanges: leadChanges(left.trace, right.trace, in: window),
            differentHours: differentHours(left.clock, right.clock)
        )
    }

    static func move(_ index: Int, by step: Int, count: Int) -> Int {
        guard count > 0 else { return 0 }
        return ((index + step) % count + count) % count
    }

    // MARK: - Textes

    static func title(_ duel: Duel) -> String {
        String(format: L10n.text("%1$@ contre %2$@"), name(for: duel.left), name(for: duel.right))
    }

    /// « Cours de clôture du … » pour une séance close, « Cours de 20:45 » pour New York en séance.
    static func clockLine(_ camp: MatchCamp) -> String {
        switch camp.clock {
        case .close(let day):
            return String(format: L10n.text("Cours de clôture du\u{00A0}%@"), MarketFormat.sessionDay(day))
        case .live(let at):
            return String(format: L10n.text("Cours de\u{00A0}%@"), MarketFormat.clock(at).time)
        }
    }

    static func bannerPart(_ camp: MatchCamp) -> String {
        switch camp.clock {
        case .close(let day):
            return String(format: L10n.text("%1$@ clôture du\u{00A0}%2$@"), camp.name, MarketFormat.sessionDay(day))
        case .live(let at):
            return String(format: L10n.text("%1$@ cours de\u{00A0}%2$@"), camp.name, MarketFormat.clock(at).time)
        }
    }

    /// Bandeau « Horaires différents » quand les deux camps n’ont pas la même fraîcheur.
    static func banner(_ state: DuelState) -> String? {
        guard state.differentHours, let left = state.left, let right = state.right else { return nil }
        return String(format: L10n.text("Horaires différents\u{00A0}: %1$@, %2$@"), bannerPart(left), bannerPart(right))
    }

    /// Ce que montre le tracé : la fenêtre commune, ou pourquoi il n’y en a pas.
    static func windowLine(_ state: DuelState) -> String? {
        guard let left = state.left, let right = state.right else { return nil }
        if let window = state.window {
            return String(
                format: L10n.text("Tracé commun de\u{00A0}%1$@ à\u{00A0}%2$@"),
                MarketFormat.clock(Date(timeIntervalSince1970: window.start)).time,
                MarketFormat.clock(Date(timeIntervalSince1970: window.end)).time
            )
        }
        if left.trace.isEmpty || right.trace.isEmpty { return L10n.text("Tracé indisponible") }
        return L10n.text("Aucune fenêtre commune\u{00A0}: dernières clôtures")
    }

    static func leadChangesLine(_ state: DuelState) -> String? {
        guard state.window != nil else { return nil }
        let count = Numerals.number(Double(state.leadChanges.count), minimumFractionDigits: 0, maximumFractionDigits: 0, style: FormatStore.number, locale: .autoupdatingCurrent)
        return String(format: L10n.text("Changements de tête\u{00A0}: %@"), count)
    }

    static func gapText(_ gap: Double) -> String {
        Numerals.number(gap, minimumFractionDigits: 2, maximumFractionDigits: 2, style: FormatStore.number, locale: .autoupdatingCurrent)
    }

    static func unavailableText(_ state: DuelState) -> String? {
        switch (state.left, state.right) {
        case (nil, nil):
            return String(format: L10n.text("Indisponible\u{00A0}: aucun cours reçu pour %1$@ ni pour %2$@"), name(for: state.duel.left), name(for: state.duel.right))
        case (nil, .some):
            return String(format: L10n.text("Indisponible\u{00A0}: aucun cours reçu pour %@"), name(for: state.duel.left))
        case (.some, nil):
            return String(format: L10n.text("Indisponible\u{00A0}: aucun cours reçu pour %@"), name(for: state.duel.right))
        case (.some, .some):
            return nil
        }
    }

    static func spokenCamp(_ camp: MatchCamp) -> String {
        let amount = MarketFormat.magnitude(camp.change)
        switch camp.clock {
        case .close(let day):
            let spokenDay = MarketFormat.spokenDay(day)
            switch camp.tone {
            case .rise: return String(format: L10n.text("%1$@, en hausse de\u{00A0}%2$@, cours de clôture du\u{00A0}%3$@."), camp.name, amount, spokenDay)
            case .fall: return String(format: L10n.text("%1$@, en baisse de\u{00A0}%2$@, cours de clôture du\u{00A0}%3$@."), camp.name, amount, spokenDay)
            case .flat: return String(format: L10n.text("%1$@, stable, cours de clôture du\u{00A0}%2$@."), camp.name, spokenDay)
            }
        case .live(let at):
            let time = MarketFormat.clock(at).time
            switch camp.tone {
            case .rise: return String(format: L10n.text("%1$@, en hausse de\u{00A0}%2$@, cours de\u{00A0}%3$@."), camp.name, amount, time)
            case .fall: return String(format: L10n.text("%1$@, en baisse de\u{00A0}%2$@, cours de\u{00A0}%3$@."), camp.name, amount, time)
            case .flat: return String(format: L10n.text("%1$@, stable, cours de\u{00A0}%2$@."), camp.name, time)
            }
        }
    }

    /// Phrase VoiceOver du duel : qui mène, de combien, combien de changements de tête.
    static func spoken(_ state: DuelState, freshness: DataFreshness, now: Date) -> String {
        var parts = [L10n.text("Le Match"), title(state.duel)]
        if let unavailable = unavailableText(state) { parts.append(unavailable) }
        for camp in [state.left, state.right].compactMap({ $0 }) { parts.append(spokenCamp(camp)) }
        if let left = state.left, let right = state.right {
            switch state.leader {
            case .left?: parts.append(String(format: L10n.text("%1$@ en tête. Écart en points de pourcentage\u{00A0}: %2$@."), left.name, gapText(state.gap ?? 0)))
            case .right?: parts.append(String(format: L10n.text("%1$@ en tête. Écart en points de pourcentage\u{00A0}: %2$@."), right.name, gapText(state.gap ?? 0)))
            case nil: parts.append(L10n.text("Égalité"))
            }
        }
        if let line = leadChangesLine(state) { parts.append(line) }
        if let line = windowLine(state) { parts.append(line) }
        if let banner = banner(state) { parts.append(banner) }
        if let late = DataFreshness.lateText(freshness, now: now) { parts.append(late) }
        return parts.map { $0.hasSuffix(".") ? $0 : $0 + "." }.joined(separator: " ")
    }
}

#if DEBUG
/// Données d’exemple : quatre duels fixes, jamais des cours réels.
/// MC contre CAC 40 : changements de tête. Apple contre S&P 500 : égalité.
/// L’Oréal (sans séance du 01/12) contre CAC 40 : aucune fenêtre commune.
/// CAC 40 contre S&P 500 : New York en séance, Paris à sa dernière clôture.
struct MatchSample: MatchSource {
    static let favorites = ["MC.PA", "AAPL", "OR.PA"]

    /// Mardi 1er décembre 2026, 20:45 à Paris (14:45 à New York).
    static let reference: Date = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = CloseMarket.paris.timeZone
        return calendar.date(from: DateComponents(year: 2026, month: 12, day: 1, hour: 20, minute: 45))!
    }()

    /// Prix du vendredi 27/11, puis variations de séance en % à des heures repères (heure locale de la place).
    private struct Script {
        var base: Double
        var sessions: [(day: Int, month: Int, anchors: [(minute: Int, change: Double)])]
    }

    private static let scripts: [String: Script] = [
        "MC.PA": Script(base: 600, sessions: [
            (30, 11, [(540, 0.1), (1045, -0.3)]),
            (1, 12, [(540, 0.2), (660, -0.4), (780, 0.6), (900, -0.1), (1045, 0.86)]),
        ]),
        "^FCHI": Script(base: 8000, sessions: [
            (30, 11, [(540, 0), (1045, 0.25)]),
            (1, 12, [(540, 0.1), (660, 0.1), (780, 0.2), (900, 0.3), (1045, 0.52)]),
        ]),
        "OR.PA": Script(base: 400, sessions: [
            (30, 11, [(540, -0.2), (660, 0.3), (780, -0.5), (1045, 0.95)]),
        ]),
        "^GSPC": Script(base: 6000, sessions: [
            (30, 11, [(570, 0), (955, -0.18)]),
            (1, 12, [(570, 0.05), (660, 0.3), (750, 0.6), (885, 0.41)]),
        ]),
        "AAPL": Script(base: 250, sessions: [
            (30, 11, [(570, 0.2), (955, 0.64)]),
            (1, 12, [(570, 0.4), (660, -0.2), (750, 0.7), (885, 0.413)]),
        ]),
    ]

    private struct Missing: Error {}

    func dailyCloses(symbol: String) async throws -> DailyCloses {
        guard let closes = Self.daily(symbol) else { throw Missing() }
        return closes
    }

    func intraday(symbol: String) async throws -> IntradayCloses {
        guard let series = Self.fiveMinutes(symbol) else { throw Missing() }
        return series
    }

    static func daily(_ symbol: String) -> DailyCloses? {
        guard let script = scripts[symbol] else { return nil }
        let market = MatchModel.market(for: symbol)
        let open = market == .paris ? Sessions.parisHours.open : Sessions.newYorkHours.open
        var points = [QuotePoint(time: date(27, 11, open, market).timeIntervalSince1970, close: script.base)]
        var close = script.base
        for session in script.sessions {
            close *= 1 + (session.anchors.last?.change ?? 0) / 100
            points.append(QuotePoint(time: date(session.day, session.month, open, market).timeIntervalSince1970, close: close))
        }
        return DailyCloses(symbol: symbol, points: points, receivedAt: reference)
    }

    static func fiveMinutes(_ symbol: String) -> IntradayCloses? {
        guard let script = scripts[symbol] else { return nil }
        let market = MatchModel.market(for: symbol)
        var previous = script.base
        var points: [QuotePoint] = []
        for session in script.sessions {
            guard let first = session.anchors.first, let last = session.anchors.last else { continue }
            for minute in stride(from: first.minute, through: last.minute, by: 5) {
                let time = date(session.day, session.month, minute, market)
                guard time <= reference else { break }
                points.append(QuotePoint(time: time.timeIntervalSince1970, close: previous * (1 + interpolate(session.anchors, at: minute) / 100)))
            }
            previous *= 1 + last.change / 100
        }
        return IntradayCloses(symbol: symbol, points: points, receivedAt: reference)
    }

    private static func interpolate(_ anchors: [(minute: Int, change: Double)], at minute: Int) -> Double {
        guard let upper = anchors.firstIndex(where: { $0.minute >= minute }) else { return anchors.last?.change ?? 0 }
        if upper == 0 { return anchors[0].change }
        let a = anchors[upper - 1]
        let b = anchors[upper]
        let t = Double(minute - a.minute) / Double(b.minute - a.minute)
        return a.change + (b.change - a.change) * t
    }

    private static func date(_ day: Int, _ month: Int, _ minute: Int, _ market: CloseMarket) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = market.timeZone
        return calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: minute / 60, minute: minute % 60))!
    }
}
#endif
