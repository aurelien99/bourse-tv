import Foundation

/// Cours absent. Le mot affiché est la seule clé « Indisponible » du catalogue,
/// déjà traduite dans les 8 langues. Pour changer la forme, on édite cette clé.
enum MissingQuote {
    static var text: String { L10n.text("Indisponible") }
}

/// Séparateurs choisis dans Réglages. Automatique suit la langue de l’appareil.
enum NumberStyle: String, CaseIterable, Identifiable, Sendable {
    case automatic
    case spaceComma
    case commaPeriod
    case periodComma
    case spacePeriod

    var id: String { rawValue }

    /// Ordre de l’écran Réglages : automatique, puis les quatre paires de la maquette.
    static let offered: [NumberStyle] = [
        .automatic, .spaceComma, .commaPeriod, .periodComma, .spacePeriod,
    ]
}

/// Motif de date choisi dans Réglages. L’heure explicite est toujours HH:mm.
enum DateStyle: String, CaseIterable, Identifiable, Sendable {
    case automatic
    case dayMonthYear
    case dayMonthShort
    case monthDayShort
    case monthDayYear
    case dotted
    case dashed
    case yearSlash
    case yearDot
    case iso

    var id: String { rawValue }

    var pattern: String? {
        switch self {
        case .automatic: return nil
        case .dayMonthYear: return "dd/MM/yyyy"
        case .dayMonthShort: return "d/M/yy"
        case .monthDayShort: return "M/d/yy"
        case .monthDayYear: return "M/d/yyyy"
        case .dotted: return "dd.MM.yyyy"
        case .dashed: return "dd-MM-yyyy"
        case .yearSlash: return "yyyy/M/d"
        case .yearDot: return "yyyy.MM.dd"
        case .iso: return "yyyy-MM-dd"
        }
    }
}

enum FormatStore {
    static let numberKey = "bourse-tv-number-format"
    static let dateKey = "bourse-tv-date-format"
    static var defaults: UserDefaults = .standard
    static let sampleNumber = 1_234_567.89

    static var number: NumberStyle {
        get { NumberStyle(rawValue: defaults.string(forKey: numberKey) ?? "") ?? .automatic }
        set { defaults.set(newValue.rawValue, forKey: numberKey) }
    }

    static var date: DateStyle {
        get { DateStyle(rawValue: defaults.string(forKey: dateKey) ?? "") ?? .automatic }
        set { defaults.set(newValue.rawValue, forKey: dateKey) }
    }

    static var sampleDate: Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Paris") ?? .gmt
        return calendar.date(from: DateComponents(year: 2026, month: 8, day: 19, hour: 15, minute: 30))
            ?? Date(timeIntervalSince1970: 0)
    }
}

enum Numerals {
    static func separators(style: NumberStyle, locale: Locale) -> (group: String, decimal: String) {
        switch style {
        case .spaceComma:
            return ("\u{00A0}", ",")
        case .commaPeriod:
            return (",", ".")
        case .periodComma:
            return (".", ",")
        case .spacePeriod:
            return ("\u{00A0}", ".")
        case .automatic:
            return automaticSeparators(locale)
        }
    }

    static func number(
        _ value: Double,
        minimumFractionDigits: Int,
        maximumFractionDigits: Int,
        style: NumberStyle,
        locale: Locale
    ) -> String {
        guard value.isFinite else { return MissingQuote.text }
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.numberStyle = .decimal
        formatter.usesGroupingSeparator = false
        formatter.minimumFractionDigits = maximumFractionDigits
        formatter.maximumFractionDigits = maximumFractionDigits
        formatter.roundingMode = .halfUp
        formatter.positivePrefix = ""
        formatter.negativePrefix = ""
        let raw = formatter.string(from: NSNumber(value: abs(value))) ?? "0"
        let pieces = raw.split(separator: ".", omittingEmptySubsequences: false)
        let whole = String(pieces.first ?? "0")
        var fraction = pieces.count > 1 ? String(pieces[1]) : ""
        while fraction.count > minimumFractionDigits && fraction.hasSuffix("0") {
            fraction.removeLast()
        }
        let marks = separators(style: style, locale: locale)
        let grouped = group(whole, separator: marks.group)
        let sign = value < 0 ? "-" : ""
        if fraction.isEmpty { return sign + grouped }
        return sign + grouped + marks.decimal + fraction
    }

    static func percent(_ value: Double, style: NumberStyle, locale: Locale) -> String {
        let finite = value.isFinite ? value : 0
        let body = number(
            finite,
            minimumFractionDigits: 2,
            maximumFractionDigits: 2,
            style: style,
            locale: locale
        )
        let shown = finite > 0 ? "+" + body : body
        let decimal = separators(style: style, locale: locale).decimal
        let gap = decimal == "," ? "\u{00A0}" : ""
        return shown + gap + "%"
    }

    static func price(
        _ value: Double,
        currency: String,
        instrument: Instrument,
        decimals: Int,
        style: NumberStyle,
        locale: Locale
    ) -> String {
        guard value.isFinite else { return MissingQuote.text }
        let minimum = min(2, max(0, decimals))
        let maximum = max(minimum, decimals)
        let body = number(
            value,
            minimumFractionDigits: minimum,
            maximumFractionDigits: maximum,
            style: style,
            locale: locale
        )
        guard instrument != .index, currency.count == 3 else { return body }
        return attachCurrency(body, code: currency, style: style, locale: locale)
    }

    static func preview(_ style: NumberStyle, locale: Locale = .autoupdatingCurrent) -> String {
        number(
            FormatStore.sampleNumber,
            minimumFractionDigits: 2,
            maximumFractionDigits: 2,
            style: style,
            locale: locale
        )
    }

    private static func automaticSeparators(_ locale: Locale) -> (group: String, decimal: String) {
        let identifier = locale.identifier.replacingOccurrences(of: "-", with: "_")
        let parts = identifier.split(separator: "_").map(String.init)
        let language = parts.first ?? identifier
        let region = parts.dropFirst().first ?? ""
        if region == "CH" {
            return ("\u{2019}", language == "de" ? "." : ",")
        }
        if language == "pt", region == "BR" {
            return (".", ",")
        }
        switch language {
        case "fr":
            return ("\u{00A0}", ",")
        case "de", "es", "it":
            return (".", ",")
        case "pt":
            return ("\u{00A0}", ",")
        case "en", "zh", "ja":
            return (",", ".")
        default:
            return measured(locale)
        }
    }

    private static func measured(_ locale: Locale) -> (group: String, decimal: String) {
        let formatter = NumberFormatter()
        formatter.locale = locale
        formatter.numberStyle = .decimal
        let decimal = formatter.decimalSeparator ?? ","
        return (normalizeGroup(formatter.groupingSeparator ?? "\u{00A0}"), decimal)
    }

    /// L’espace fine U+202F du formateur français devient une insécable U+00A0.
    private static func normalizeGroup(_ raw: String) -> String {
        let spaces: Set<UInt32> = [0x20, 0xA0, 0x202F, 0x2009]
        if raw.unicodeScalars.contains(where: { spaces.contains($0.value) }) {
            return "\u{00A0}"
        }
        return raw
    }

    /// Groupe aussi les nombres à 4 chiffres : 8150 devient 8 150.
    private static func group(_ whole: String, separator: String) -> String {
        let digits = whole.isEmpty ? "0" : whole
        var parts: [String] = []
        var rest = digits
        while rest.count > 3 {
            let index = rest.index(rest.endIndex, offsetBy: -3)
            parts.append(String(rest[index...]))
            rest = String(rest[..<index])
        }
        parts.append(rest)
        return parts.reversed().joined(separator: separator)
    }

    private static func attachCurrency(_ body: String, code: String, style: NumberStyle, locale: Locale) -> String {
        let symbolLocale = currencyLocale(style: style, locale: locale)
        let symbol = currencySymbol(code, locale: symbolLocale)
        if symbolIsSuffix(code, locale: symbolLocale) {
            return body + "\u{00A0}" + symbol
        }
        return symbol + body
    }

    private static func currencyLocale(style: NumberStyle, locale: Locale) -> Locale {
        switch style {
        case .automatic:
            return locale
        case .spaceComma, .periodComma:
            return Locale(identifier: "fr_FR")
        case .commaPeriod, .spacePeriod:
            return Locale(identifier: "en_US")
        }
    }

    private static func currencySymbol(_ code: String, locale: Locale) -> String {
        let formatter = NumberFormatter()
        formatter.locale = locale
        formatter.numberStyle = .currency
        formatter.currencyCode = code
        return formatter.currencySymbol ?? code
    }

    private static func symbolIsSuffix(_ code: String, locale: Locale) -> Bool {
        let formatter = NumberFormatter()
        formatter.locale = locale
        formatter.numberStyle = .currency
        formatter.currencyCode = code
        formatter.minimumFractionDigits = 0
        formatter.maximumFractionDigits = 0
        let sample = formatter.string(from: 1) ?? ""
        return sample.first?.isNumber == true
    }
}

enum DateText {
    static func date(_ date: Date, style: DateStyle, timeZone: TimeZone) -> String {
        let formatter = DateFormatter()
        formatter.timeZone = timeZone
        if let pattern = style.pattern {
            formatter.locale = Locale(identifier: "en_US_POSIX")
            formatter.dateFormat = pattern
            return formatter.string(from: date)
        }
        formatter.locale = .autoupdatingCurrent
        formatter.setLocalizedDateFormatFromTemplate("d MMM yyyy")
        return formatter.string(from: date)
    }

    static func time(_ date: Date, style: DateStyle, timeZone: TimeZone) -> String {
        let formatter = DateFormatter()
        formatter.timeZone = timeZone
        if style.pattern != nil {
            formatter.locale = Locale(identifier: "en_US_POSIX")
            formatter.dateFormat = "HH:mm"
            return formatter.string(from: date)
        }
        formatter.locale = .autoupdatingCurrent
        formatter.setLocalizedDateFormatFromTemplate("Hm")
        return formatter.string(from: date)
    }

    static func preview(_ style: DateStyle, timeZone: TimeZone) -> String {
        date(FormatStore.sampleDate, style: style, timeZone: timeZone)
    }
}
