import Foundation

enum L10n {
    static func text(_ key: String) -> String {
        #if os(Linux)
        key
        #else
        Bundle.main.localizedString(forKey: key, value: key, table: nil)
        #endif
    }
}

enum Instrument: String, Sendable {
    case equity = "EQUITY"
    case index = "INDEX"
    case etf = "ETF"
    case other = "OTHER"
}

enum AxisMode: Sendable {
    case intraday
    case day
    case month
    case year
}

enum RangeKey: String, CaseIterable, Identifiable, Hashable, Sendable {
    case d1 = "1d"
    case d5 = "5d"
    case mo1 = "1mo"
    case mo3 = "3mo"
    case mo6 = "6mo"
    case ytd
    case y1 = "1y"
    case y2 = "2y"
    case y5 = "5y"
    case y10 = "10y"
    case max

    var id: String { rawValue }

    /// Périodes proposées sur la fiche. Les autres cas restent pour d’anciens tracés.
    static let offered: [RangeKey] = [.d1, .d5, .mo1, .mo3, .mo6, .y1]

    var short: String {
        switch self {
        case .d1: return L10n.text("1 J")
        case .d5: return L10n.text("1 S")
        case .mo1: return L10n.text("1 M")
        case .mo3: return L10n.text("3 M")
        case .mo6: return L10n.text("6 M")
        case .ytd: return L10n.text("AAJ")
        case .y1: return L10n.text("52 S")
        case .y2: return L10n.text("2A")
        case .y5: return L10n.text("5A")
        case .y10: return L10n.text("10A")
        case .max: return L10n.text("TOUT")
        }
    }

    var phrase: String {
        switch self {
        case .d1: return L10n.text("1 jour")
        case .d5: return L10n.text("1 semaine")
        case .mo1: return L10n.text("1 mois")
        case .mo3: return L10n.text("3 mois")
        case .mo6: return L10n.text("6 mois")
        case .ytd: return L10n.text("Année à ce jour")
        case .y1: return L10n.text("52 semaines")
        case .y2: return L10n.text("2 dernières années")
        case .y5: return L10n.text("5 dernières années")
        case .y10: return L10n.text("10 dernières années")
        case .max: return L10n.text("Depuis l’origine")
        }
    }

    var interval: String {
        switch self {
        case .d1: return "5m"
        case .d5: return "15m"
        case .mo1, .mo3, .mo6, .ytd: return "1d"
        case .y1, .y2, .y5, .y10: return "1wk"
        case .max: return "1mo"
        }
    }

    var axis: AxisMode {
        switch self {
        case .d1: return .intraday
        case .d5, .mo1, .mo3: return .day
        case .mo6, .ytd, .y1: return .month
        case .y2, .y5, .y10, .max: return .year
        }
    }

    var intraday: Bool { self == .d1 || self == .d5 }
}

struct Quote: Identifiable, Equatable, Sendable {
    var id: String { symbol }
    var symbol: String
    var name: String
    var exchange: String
    var currency: String
    var instrument: Instrument
    var price: Double
    var previousClose: Double
    var change: Double
    var changePercent: Double
    var dayHigh: Double?
    var dayLow: Double?
    var volume: Double?
    var fiftyTwoWeekHigh: Double?
    var fiftyTwoWeekLow: Double?
    var decimals: Int
    var sparkline: [Double]
    var sparkTimes: [TimeInterval]
    /// Moment où ce cours a vraiment été reçu. Jamais inventé.
    var receivedAt: Date
}

struct Candle: Sendable, Equatable {
    var time: TimeInterval
    var open: Double
    var high: Double
    var low: Double
    var close: Double
    var volume: Double?
}

struct ChartSeries: Sendable, Equatable {
    var symbol: String
    var range: RangeKey
    var currency: String
    var instrument: Instrument
    var previousClose: Double?
    var open: Double?
    var averageVolume: Double?
    var marketCap: Double?
    var pe: Double?
    var eps: Double?
    var beta: Double?
    var dividendYield: Double?
    var points: [QuotePoint]
    var candles: [Candle]
}

struct QuotePoint: Sendable, Equatable {
    var time: TimeInterval
    var close: Double
}

struct SearchHit: Identifiable, Hashable, Sendable {
    var id: String { symbol }
    var symbol: String
    var name: String
    var exchange: String
    var kind: String
}

enum SleepMode: String, CaseIterable, Identifiable, Hashable, Sendable {
    case constellation
    case match
    case horizon
    case projector
    case slideshow
    case mosaic
    case ribbon
    case candles
    case orbit
    case balance
    case shuffle

    var id: String { rawValue }

    var title: String {
        switch self {
        case .constellation: return L10n.text("La Constellation")
        case .match: return L10n.text("Le Match")
        case .horizon: return L10n.text("Horizon")
        case .projector: return L10n.text("Projecteur")
        case .slideshow: return L10n.text("Diaporama")
        case .mosaic: return L10n.text("Mosaïque")
        case .ribbon: return L10n.text("Ruban")
        case .candles: return L10n.text("Bougies")
        case .orbit: return L10n.text("Orbite")
        case .balance: return L10n.text("Balance")
        case .shuffle: return L10n.text("Aléatoire")
        }
    }

    var blurb: String {
        switch self {
        case .constellation: return L10n.text("Une étoile par valeur de l’indice\u{00A0}: la taille suit la capitalisation, la forme dit le sens de la variation.")
        case .match: return L10n.text("Un favori contre l’indice de sa place\u{00A0}: qui mène, de combien, et combien de fois la tête a changé.")
        case .horizon: return L10n.text("Une valeur à la fois : nom, cours et courbe du jour, puis fondu vers la suivante.")
        case .projector: return L10n.text("Le symbole et le cours au centre, en très gros, puis la valeur suivante.")
        case .slideshow: return L10n.text("Nom, cours, variation et courbe du jour, puis le favori suivant.")
        case .mosaic: return L10n.text("Tous les favoris en grille, avec le cours, la variation et la courbe.")
        case .ribbon: return L10n.text("Un bandeau qui défile : symbole, cours, variation et courbe du jour.")
        case .candles: return L10n.text("Les chandeliers de six mois d’une valeur, avec la clôture précédente en pointillés.")
        case .orbit: return L10n.text("Les symboles tournent en ellipse, avec leur variation.")
        case .balance: return L10n.text("Baisses à gauche, de la plus légère en haut à la plus forte en bas. Hausses à droite, de la plus forte en haut à la plus faible en bas.")
        case .shuffle: return L10n.text("Les modes se succèdent, l’un après l’autre.")
        }
    }

    /// Les 8 spectacles joués par `SleepView`. La Constellation et Le Match ont leur vue ; Aléatoire enchaîne les autres.
    var concrete: ConcreteMode? {
        switch self {
        case .constellation, .match: return nil
        case .horizon: return .horizon
        case .projector: return .projector
        case .slideshow: return .slideshow
        case .mosaic: return .mosaic
        case .ribbon: return .ribbon
        case .candles: return .candles
        case .orbit: return .orbit
        case .balance: return .balance
        case .shuffle: return nil
        }
    }
}

enum ConcreteMode: String, CaseIterable, Hashable, Sendable {
    case horizon, projector, slideshow, mosaic, ribbon, candles, orbit, balance

    var next: ConcreteMode {
        let all = Self.allCases
        let index = all.firstIndex(of: self) ?? 0
        return all[(index + 1) % all.count]
    }

    /// Dernier des 8 spectacles d’un tour d’Aléatoire.
    var endsCycle: Bool { self == Self.allCases.last }
}

/// Ordre de la galerie : La Constellation, Le Match, les 8 spectacles de `SleepView`, Aléatoire en dernier.
enum GalleryEntry {
    static let order: [SleepMode] = [
        .constellation, .match,
        .horizon, .projector, .slideshow, .mosaic, .ribbon, .candles, .orbit, .balance,
        .shuffle,
    ]
}

/// Étape d’Aléatoire : le tour des 8 spectacles de `SleepView`, La Constellation ou Le Match.
enum ShuffleStage: String, Hashable, Sendable {
    case shows
    case constellation
    case match
}

/// Aléatoire, choix manuel. Avec favoris : les 8 spectacles, La Constellation 16 s, Le Match 16 s.
/// Sans favori : La Constellation et Le Match en alternance. Le Match sans duel saute son tour.
enum ShuffleRotation {
    static let showDuration: Duration = .seconds(16)
    static let withFavorites: [ShuffleStage] = [.shows, .constellation, .match]
    static let withoutFavorites: [ShuffleStage] = [.constellation, .match]

    static func stages(hasFavorites: Bool, hasDuel: Bool) -> [ShuffleStage] {
        (hasFavorites ? withFavorites : withoutFavorites).filter { hasDuel || $0 != .match }
    }

    static func stages(favorites: [String]) -> [ShuffleStage] {
        stages(hasFavorites: !favorites.isEmpty, hasDuel: !MatchDuels.duels(favorites: favorites).isEmpty)
    }

    static func next(after stage: ShuffleStage, in stages: [ShuffleStage]) -> ShuffleStage? {
        guard let first = stages.first else { return nil }
        guard let index = stages.firstIndex(of: stage) else { return first }
        return stages[(index + 1) % stages.count]
    }
}

/// Convention de couleur des variations selon la langue de l’app.
enum ColorConvention {
    /// En chinois simplifié, la hausse est rouge et la baisse verte. Les 7 autres langues gardent vert pour la hausse.
    static func risesInRed(language: String?) -> Bool {
        guard let language else { return false }
        return language == "zh-Hans" || language.hasPrefix("zh-Hans-")
    }

    static let current = risesInRed(language: Bundle.main.preferredLocalizations.first)
}

enum RibbonTrack {
    static func period(unitWidth: Double, spacing: Double) -> Double {
        guard unitWidth > 1 else { return 0 }
        return unitWidth + spacing
    }

    static func copies(viewport: Double, period: Double) -> Int {
        guard period > 1, viewport > 0 else { return 2 }
        return max(2, Int((viewport / period).rounded(.up)) + 1)
    }

    static func offset(elapsed: Double, speed: Double, period: Double) -> Double {
        guard period > 1, elapsed.isFinite, speed > 0 else { return 0 }
        let wrapped = (elapsed * speed).truncatingRemainder(dividingBy: period)
        return wrapped < 0 ? wrapped + period : wrapped
    }
}

enum BalanceScale {
    /// Demi-échelle en points de pourcentage. Au moins 1, pour qu’une séance calme ne colle pas les noms sur l’axe, et au moins la plus grande variation, pour que celle-ci atteigne le bord.
    static func span(_ percents: [Double]) -> Double {
        let maxAbs = percents.map { abs($0) }.max() ?? 0
        return max(maxAbs, 1)
    }

    /// De −1 (bord gauche) à 1 (bord droit).
    static func fraction(percent: Double, span: Double) -> Double {
        guard span > 0, percent.isFinite else { return 0 }
        return min(1, max(-1, percent / span))
    }

    /// Une colonne tant que chaque ligne reste lisible, deux colonnes ensuite. Le corps ne descend pas sous 23 pt.
    static func plan(count: Int, height: CGFloat, floor: CGFloat = 23, preferred: CGFloat = 32, padding: CGFloat = 8) -> (columns: Int, font: CGFloat) {
        guard count > 0, height.isFinite, height > 0 else { return (1, preferred) }
        let single = height / CGFloat(count)
        if single >= floor + padding {
            return (1, min(preferred, single - padding))
        }
        let rows = Int(ceil(Double(count) / 2))
        let row = height / CGFloat(max(rows, 1))
        return (2, min(preferred, max(floor, row - padding)))
    }

    static func isFlat(_ percent: Double) -> Bool {
        !percent.isFinite || abs(percent) < 0.005
    }

    /// Replis : du plus léger en haut au plus fort en bas.
    static func declines(_ quotes: [Quote]) -> [Quote] {
        quotes.filter { $0.dayChangePercent < 0 && !isFlat($0.dayChangePercent) }
            .sorted(by: higherPercentFirst)
    }

    /// Progressions : de la plus forte en haut à la plus faible en bas.
    static func advances(_ quotes: [Quote]) -> [Quote] {
        quotes.filter { $0.dayChangePercent > 0 && !isFlat($0.dayChangePercent) }
            .sorted(by: higherPercentFirst)
    }

    /// Ni hausse ni baisse, pour la ligne neutre du bas.
    static func flats(_ quotes: [Quote]) -> [Quote] {
        quotes.filter { isFlat($0.dayChangePercent) }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    /// Découpe une liste déjà triée en sous-colonnes, sans changer l’ordre.
    static func columns(_ quotes: [Quote], count: Int) -> [[Quote]] {
        guard count > 1, quotes.count > 1 else { return quotes.isEmpty ? [] : [quotes] }
        let size = Int(ceil(Double(quotes.count) / Double(count)))
        var lanes: [[Quote]] = []
        var index = quotes.startIndex
        while index < quotes.endIndex {
            let end = quotes.index(index, offsetBy: size, limitedBy: quotes.endIndex) ?? quotes.endIndex
            lanes.append(Array(quotes[index..<end]))
            index = end
        }
        return lanes
    }

    private static func higherPercentFirst(_ lhs: Quote, _ rhs: Quote) -> Bool {
        if lhs.dayChangePercent != rhs.dayChangePercent {
            return lhs.dayChangePercent > rhs.dayChangePercent
        }
        return lhs.name.localizedStandardCompare(rhs.name) == .orderedAscending
    }
}

enum BalanceField: Equatable {
    case name
    case price
    case percent
}

enum BalanceRowOrder {
    /// Hausses : le pourcentage est contre l’axe. Baisses : il est en bout de ligne, donc aussi contre l’axe.
    static func fields(percentTowardAxis: Bool) -> [BalanceField] {
        percentTowardAxis ? [.percent, .price, .name] : [.name, .price, .percent]
    }

    static func priceText(_ quote: Quote) -> String {
        guard quote.price.isFinite else { return MissingQuote.text }
        return MarketFormat.price(
            quote.price,
            currency: quote.currency,
            instrument: quote.instrument,
            decimals: quote.decimals
        )
    }
}

extension Quote {
    /// Variation du jour recalculée à partir du cours et de la clôture précédente.
    var dayChangePercent: Double {
        if price.isFinite, previousClose.isFinite, previousClose != 0 {
            return (price - previousClose) / previousClose * 100
        }
        return changePercent.isFinite ? changePercent : 0
    }
}

enum MarketFormat {
    private static let paris = TimeZone(identifier: "Europe/Paris") ?? .current

    static func price(_ value: Double, currency: String, instrument: Instrument, decimals: Int) -> String {
        Numerals.price(
            value,
            currency: currency,
            instrument: instrument,
            decimals: decimals,
            style: FormatStore.number,
            locale: .autoupdatingCurrent
        )
    }

    static func percent(_ value: Double) -> String {
        Numerals.percent(value, style: FormatStore.number, locale: .autoupdatingCurrent)
    }

    static func signed(_ value: Double, decimals: Int) -> String {
        guard value.isFinite else { return MissingQuote.text }
        let body = numerals(value, minimum: min(2, max(0, decimals)), maximum: max(0, decimals))
        return value > 0 ? "+" + body : body
    }

    /// Graduation arrondie, sans zéros inutiles.
    static func tick(_ value: Double) -> String {
        guard value.isFinite else { return MissingQuote.text }
        let maximum = abs(value) >= 100 ? 1 : (abs(value) >= 1 ? 2 : 4)
        return numerals(value, minimum: 0, maximum: maximum)
    }

    /// Valeur réelle, jusqu'à 4 décimales, pour la clôture de la veille.
    static func precise(_ value: Double) -> String {
        guard value.isFinite else { return MissingQuote.text }
        return numerals(value, minimum: 0, maximum: 4)
    }

    static func plain(_ value: Double) -> String {
        guard value.isFinite else { return MissingQuote.text }
        let digits = abs(value) >= 100 ? 0 : 2
        return numerals(value, minimum: digits, maximum: digits)
    }

    static func ratio(_ value: Double?, digits: Int = 2) -> String {
        guard let value, value.isFinite else { return MissingQuote.text }
        return numerals(value, minimum: digits, maximum: digits)
    }

    static func yield(_ value: Double?) -> String {
        guard let value, value.isFinite else { return MissingQuote.text }
        let percent = abs(value) <= 1 ? value * 100 : value
        let body = numerals(percent, minimum: 2, maximum: 2)
        return "\(body)\u{00A0}%"
    }

    static func volume(_ value: Double?) -> String {
        guard let value, value > 0 else { return MissingQuote.text }
        return compact(value, billion: "Md", million: "M", thousand: "k")
    }

    static func cap(_ value: Double?) -> String {
        guard let value, value > 0 else { return MissingQuote.text }
        if value >= 1_000_000_000_000 {
            return "\(fixed(value / 1_000_000_000_000, digits: 2)) Bn"
        }
        if value >= 1_000_000_000 {
            return "\(fixed(value / 1_000_000_000, digits: 2)) Md"
        }
        return volume(value)
    }

    static func axis(_ time: TimeInterval, mode: AxisMode) -> String {
        let date = Date(timeIntervalSince1970: time)
        let style = FormatStore.date
        if style != .automatic {
            switch mode {
            case .intraday:
                return DateText.time(date, style: style, timeZone: paris)
            case .day, .month, .year:
                return DateText.date(date, style: style, timeZone: paris)
            }
        }
        let formatter = DateFormatter()
        formatter.locale = .autoupdatingCurrent
        formatter.timeZone = paris
        switch mode {
        case .intraday:
            formatter.setLocalizedDateFormatFromTemplate("Hm")
        case .day:
            formatter.setLocalizedDateFormatFromTemplate("d MMM")
        case .month:
            formatter.setLocalizedDateFormatFromTemplate("MMM")
        case .year:
            formatter.setLocalizedDateFormatFromTemplate("yyyy")
        }
        return formatter.string(from: date)
    }

    static func scrub(_ time: TimeInterval, mode: AxisMode) -> String {
        if mode == .intraday { return axis(time, mode: .intraday) }
        let date = Date(timeIntervalSince1970: time)
        let style = FormatStore.date
        if style != .automatic {
            return DateText.date(date, style: style, timeZone: paris)
        }
        let formatter = DateFormatter()
        formatter.locale = .autoupdatingCurrent
        formatter.timeZone = paris
        formatter.setLocalizedDateFormatFromTemplate("d MMM yyyy")
        return formatter.string(from: date)
    }

    static func clock(_ date: Date, locale: Locale = .autoupdatingCurrent) -> (time: String, day: String) {
        let style = FormatStore.date
        if style != .automatic {
            return (
                DateText.time(date, style: style, timeZone: paris),
                DateText.date(date, style: style, timeZone: paris)
            )
        }
        let time = DateFormatter()
        time.locale = locale
        time.timeZone = paris
        time.setLocalizedDateFormatFromTemplate("Hm")
        let day = DateFormatter()
        day.locale = locale
        day.timeZone = paris
        day.setLocalizedDateFormatFromTemplate("EEE d MMM")
        return (time.string(from: date), day.string(from: date))
    }

    /// Jour d’une séance, court : 30/11 en français, 11/30 en anglais.
    static func sessionDay(_ date: Date, locale: Locale = .autoupdatingCurrent) -> String {
        let style = FormatStore.date
        if style != .automatic {
            return DateText.date(date, style: style, timeZone: paris)
        }
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.timeZone = paris
        formatter.setLocalizedDateFormatFromTemplate("dM")
        return formatter.string(from: date)
    }

    /// Jour d’une séance pour VoiceOver, en toutes lettres.
    static func spokenDay(_ date: Date, locale: Locale = .autoupdatingCurrent) -> String {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.timeZone = paris
        formatter.setLocalizedDateFormatFromTemplate("dMMMM")
        return formatter.string(from: date)
    }

    /// Heure de Paris d’une minute de la journée, pour la frise des horaires de séance.
    static func minuteOfDay(_ minutes: Int, locale: Locale = .autoupdatingCurrent) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = paris
        let date = calendar.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: Date()) ?? Date()
        let style = FormatStore.date
        if style != .automatic {
            return DateText.time(date, style: style, timeZone: paris)
        }
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.timeZone = paris
        formatter.setLocalizedDateFormatFromTemplate("Hm")
        return formatter.string(from: date)
    }

    /// Graduation de pourcentage : +2 %, 0 %, -1 %, sans décimales inutiles.
    static func percentTick(_ value: Double, locale: Locale = .autoupdatingCurrent) -> String {
        guard value.isFinite else { return MissingQuote.text }
        let body = Numerals.number(value, minimumFractionDigits: 0, maximumFractionDigits: 1, style: FormatStore.number, locale: locale)
        return (value > 0 ? "+" : "") + body + percentSuffix(locale)
    }

    /// Variation sans signe, pour une phrase qui dit déjà « hausse » ou « baisse ».
    static func magnitude(_ value: Double, locale: Locale = .autoupdatingCurrent) -> String {
        guard value.isFinite else { return MissingQuote.text }
        let body = Numerals.number(abs(value), minimumFractionDigits: 2, maximumFractionDigits: 2, style: FormatStore.number, locale: locale)
        return body + percentSuffix(locale)
    }

    private static func percentSuffix(_ locale: Locale) -> String {
        let decimal = Numerals.separators(style: FormatStore.number, locale: locale).decimal
        return (decimal == "," ? "\u{00A0}" : "") + "%"
    }

    private static func numerals(_ value: Double, minimum: Int, maximum: Int) -> String {
        Numerals.number(
            value,
            minimumFractionDigits: minimum,
            maximumFractionDigits: maximum,
            style: FormatStore.number,
            locale: .autoupdatingCurrent
        )
    }

    private static func fixed(_ value: Double, digits: Int) -> String {
        numerals(value, minimum: digits, maximum: digits)
    }

    private static func compact(_ value: Double, billion: String, million: String, thousand: String) -> String {
        let abs = Swift.abs(value)
        if abs >= 1_000_000_000 { return "\(fixed(value / 1_000_000_000, digits: 1)) \(billion)" }
        if abs >= 1_000_000 { return "\(fixed(value / 1_000_000, digits: 1)) \(million)" }
        if abs >= 1_000 { return "\(fixed(value / 1_000, digits: 1)) \(thousand)" }
        return fixed(value, digits: 0)
    }
}

enum Sessions {
    enum MarketHours: Equatable, Sendable {
        case open
        case closed
        case unknown
    }

    static func label(symbol: String, now: Date = .now) -> String {
        switch hours(symbol: symbol, now: now) {
        case .open: return L10n.text("Ouvert")
        case .closed: return L10n.text("Clôture")
        case .unknown: return L10n.text("Dernier cours")
        }
    }

    static func hours(symbol: String, now: Date = .now) -> MarketHours {
        let place = venue(for: symbol)
        switch place {
        case .other:
            return .unknown
        case .paris, .newYork:
            return isOpen(place, now: now) ? .open : .closed
        }
    }

    /// 30 s tant qu'un marché suivi est ouvert (ou inconnu). 5 min si tous sont fermés.
    static func refreshInterval(symbols: [String], now: Date = .now) -> Duration {
        if symbols.isEmpty { return .seconds(300) }
        for symbol in symbols {
            switch hours(symbol: symbol, now: now) {
            case .open, .unknown:
                return .seconds(30)
            case .closed:
                continue
            }
        }
        return .seconds(300)
    }

    static func minimumAge(symbol: String, now: Date = .now) -> TimeInterval {
        switch hours(symbol: symbol, now: now) {
        case .open, .unknown:
            return 30
        case .closed:
            return 300
        }
    }

    static func summary(symbols: [String], now: Date = .now) -> String {
        let venues = Set(symbols.map(venue(for:)))
        var open: [String] = []
        if venues.contains(.paris), isOpen(.paris, now: now) { open.append(L10n.text("Paris ouvert")) }
        if venues.contains(.newYork), isOpen(.newYork, now: now) { open.append(L10n.text("New York ouvert")) }
        return open.isEmpty ? L10n.text("Marché boursier fermé") : open.joined(separator: " · ")
    }

    /// Horaires de séance, en minutes depuis minuit, heure locale de la place.
    static let parisHours = (open: 9 * 60, close: 17 * 60 + 30)
    static let newYorkHours = (open: 9 * 60 + 30, close: 16 * 60)

    private enum Venue { case paris, newYork, other }

    private static func venue(for symbol: String) -> Venue {
        if symbol.hasSuffix(".PA") || symbol.hasSuffix(".AS") || symbol.hasSuffix(".DE") || symbol == "^FCHI" {
            return .paris
        }
        let indexes: Set<String> = ["^GSPC", "^DJI", "^IXIC", "^RUT", "^VIX", "^NDX"]
        if indexes.contains(symbol) || (!symbol.contains(".") && !symbol.hasPrefix("^")) {
            return .newYork
        }
        return .other
    }

    private static func isOpen(_ venue: Venue, now: Date) -> Bool {
        switch venue {
        case .paris: return within(now, zone: "Europe/Paris", open: parisHours.open, close: parisHours.close)
        case .newYork: return within(now, zone: "America/New_York", open: newYorkHours.open, close: newYorkHours.close)
        case .other: return false
        }
    }

    private static func within(_ date: Date, zone: String, open: Int, close: Int) -> Bool {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: zone) ?? .current
        let weekday = calendar.component(.weekday, from: date)
        if weekday == 1 || weekday == 7 { return false }
        let minutes = calendar.component(.hour, from: date) * 60 + calendar.component(.minute, from: date)
        return minutes >= open && minutes < close
    }
}

enum DisplayName {
    /// Libellés demandés pour les symboles dont le nom Yahoo est moins lisible à 3 m.
    static let preferred: [String: String] = [
        "BTC-USD": "Bitcoin",
        "^GSPC": "S&P 500",
        "^FCHI": "CAC 40",
    ]

    static func visible(symbol: String, fetched: String?, loading: Bool) -> String {
        if let label = preferred[symbol] { return label }
        if let fetched, !fetched.isEmpty, fetched != symbol { return fetched }
        if loading { return L10n.text("Chargement…") }
        return L10n.text("Indisponible")
    }
}

enum Symbols {
    static let defaults = ["AAPL", "TSLA", "SPCX", "BTC-USD", "^GSPC", "^FCHI"]
    static let maximum = 24

    static func isValid(_ symbol: String) -> Bool {
        guard (1...15).contains(symbol.count) else { return false }
        return symbol.unicodeScalars.allSatisfy { scalar in
            CharacterSet.alphanumerics.contains(scalar) || ".^=-".unicodeScalars.contains(scalar)
        }
    }
}

/// Réglages forcés au lancement, pour les captures et les essais sans réseau. Lus seulement en DEBUG.
/// Arguments : `-bourse-tv-sample 1`, `-bourse-tv-reduce-motion 1`, `-bourse-tv-reduce-transparency 1`,
/// `-bourse-tv-state late` ou `-bourse-tv-state unavailable`.
struct ShowOverrides: Equatable, Sendable {
    enum State: String, Sendable {
        case late
        case unavailable
    }

    var sample = false
    var reduceMotion = false
    var reduceTransparency = false
    var state: State?

    static let sampleKey = "bourse-tv-sample"
    static let reduceMotionKey = "bourse-tv-reduce-motion"
    static let reduceTransparencyKey = "bourse-tv-reduce-transparency"
    static let stateKey = "bourse-tv-state"

    static func read(_ defaults: UserDefaults) -> ShowOverrides {
        ShowOverrides(
            sample: defaults.bool(forKey: sampleKey),
            reduceMotion: defaults.bool(forKey: reduceMotionKey),
            reduceTransparency: defaults.bool(forKey: reduceTransparencyKey),
            state: defaults.string(forKey: stateKey).flatMap(State.init(rawValue:))
        )
    }

    static let current: ShowOverrides = {
        #if DEBUG
        return read(.standard)
        #else
        return ShowOverrides()
        #endif
    }()
}
