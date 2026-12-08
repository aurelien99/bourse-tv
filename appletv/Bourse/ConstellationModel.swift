import Foundation

/// Source des 40 valeurs : clôtures quotidiennes par lots et capitalisations. Injectée pour les tests.
protocol ConstellationSource: Sendable {
    func dailyCloses(symbols: [String]) async throws -> [DailyCloses]
    func marketCaps(symbols: [String]) async -> [String: Double]
}

/// Secteurs de La Constellation. Table fixe.
enum StarSector: String, CaseIterable, Sendable {
    case industrials
    case consumerCyclical
    case financialServices
    case consumerDefensive
    case healthcare
    case technology
    case basicMaterials
    case communicationServices
    case utilities
    case energy
    case realEstate
    case consumerServices
    case others

    var title: String {
        switch self {
        case .industrials: return L10n.text("Industrie")
        case .consumerCyclical: return L10n.text("Consommation cyclique")
        case .financialServices: return L10n.text("Services financiers")
        case .consumerDefensive: return L10n.text("Consommation de base")
        case .healthcare: return L10n.text("Santé")
        case .technology: return L10n.text("Technologie")
        case .basicMaterials: return L10n.text("Matériaux de base")
        case .communicationServices: return L10n.text("Communication")
        case .utilities: return L10n.text("Services aux collectivités")
        case .energy: return L10n.text("Énergie")
        case .realEstate: return L10n.text("Immobilier")
        case .consumerServices: return L10n.text("Services aux consommateurs")
        case .others: return L10n.text("Autres")
        }
    }

    /// Colonne « Sector » du tableau Composition de la page Wikipédia anglaise « CAC 40 »
    /// (dernière modification le 30 octobre 2026), lue le 2 décembre 2026. Une valeur absente va dans `.others`.
    static let table: [String: StarSector] = [
        "AC.PA": .consumerServices,
        "AI.PA": .basicMaterials,
        "AIR.PA": .industrials,
        "MT.AS": .basicMaterials,
        "CS.PA": .financialServices,
        "BNP.PA": .financialServices,
        "EN.PA": .industrials,
        "BVI.PA": .industrials,
        "CAP.PA": .technology,
        "CA.PA": .consumerDefensive,
        "ACA.PA": .financialServices,
        "BN.PA": .consumerDefensive,
        "DSY.PA": .technology,
        "FGR.PA": .industrials,
        "ENGI.PA": .utilities,
        "EL.PA": .healthcare,
        "ERF.PA": .healthcare,
        "ENX.PA": .financialServices,
        "RMS.PA": .consumerCyclical,
        "KER.PA": .consumerCyclical,
        "OR.PA": .consumerDefensive,
        "LR.PA": .industrials,
        "MC.PA": .consumerCyclical,
        "ML.PA": .industrials,
        "ORA.PA": .communicationServices,
        "RI.PA": .consumerDefensive,
        "PUB.PA": .communicationServices,
        "RNO.PA": .consumerCyclical,
        "SAF.PA": .industrials,
        "SGO.PA": .industrials,
        "SAN.PA": .healthcare,
        "SU.PA": .industrials,
        "GLE.PA": .financialServices,
        "STLAP.PA": .consumerCyclical,
        "STMPA.PA": .technology,
        "HO.PA": .industrials,
        "TTE.PA": .energy,
        "URW.PA": .realEstate,
        "VIE.PA": .industrials,
        "DG.PA": .industrials,
    ]

    static func of(_ symbol: String) -> StarSector {
        table[symbol] ?? .others
    }
}

/// Disque plein en hausse, anneau en baisse, point cerclé gris à 0,00 %, point gris sans valeur si la variation manque.
enum StarShape: Equatable, Sendable {
    case disc
    case ring
    case dot
    case missing

    init(change: Double?) {
        guard let change else {
            self = .missing
            return
        }
        switch ChangeTone(change) {
        case .rise: self = .disc
        case .fall: self = .ring
        case .flat: self = .dot
        }
    }
}

struct Star: Equatable, Sendable, Identifiable {
    var symbol: String
    var name: String
    var sector: StarSector
    var marketCap: Double?
    var close: Double?
    var changePercent: Double?

    var id: String { symbol }
    var shape: StarShape { StarShape(change: changePercent) }
    var tone: ChangeTone? { changePercent.map(ChangeTone.init) }
}

struct ConstellationSnapshot: Equatable, Sendable {
    /// Séance close commune à toutes les étoiles, `nil` si aucune variation n’est connue.
    var day: Date?
    var stars: [Star]
    /// Réception la plus ancienne des clôtures utilisées.
    var receivedAt: Date?

    var isUnavailable: Bool { stars.allSatisfy { $0.changePercent == nil } }
}

struct StarCensus: Equatable, Sendable {
    var rise = 0
    var fall = 0
    var flat = 0
    var missing = 0
}

struct ConstellationTextSizes: Equatable, Sendable {
    var star: Double
    var sector: Double

    static func make(factor: Double) -> ConstellationTextSizes {
        ConstellationTextSizes(
            star: TVTypeScale.points(ConstellationLayout.starLabelSize, factor: factor),
            sector: TVTypeScale.points(ConstellationLayout.sectorLabelSize, factor: factor)
        )
    }
}

struct Box: Equatable, Sendable {
    var x: Double
    var y: Double
    var width: Double
    var height: Double

    var maxX: Double { x + width }
    var maxY: Double { y + height }
    var midX: Double { x + width / 2 }
    var midY: Double { y + height / 2 }

    func intersects(_ other: Box) -> Bool {
        x < other.maxX && other.x < maxX && y < other.maxY && other.y < maxY
    }

    func contains(_ other: Box) -> Bool {
        other.x >= x && other.maxX <= maxX && other.y >= y && other.maxY <= maxY
    }

    func intersectsCircle(x cx: Double, y cy: Double, r: Double) -> Bool {
        let nx = min(max(cx, x), maxX)
        let ny = min(max(cy, y), maxY)
        return (cx - nx) * (cx - nx) + (cy - ny) * (cy - ny) < r * r
    }
}

struct PlacedStar: Equatable, Sendable {
    var symbol: String
    var sector: StarSector
    var x: Double
    var y: Double
    var radius: Double
}

struct PlacedLabel: Equatable, Sendable {
    var text: String
    var box: Box
    var size: Double
    /// `nil` pour le nom d’un secteur.
    var symbol: String?
    var lines: Int = 1
}

struct SectorCell: Equatable, Sendable {
    var sector: StarSector
    var frame: Box
    var title: PlacedLabel
    var area: Box
}

enum ConstellationLayout {
    static let canvas = Box(x: 0, y: 0, width: 1920, height: 1080)
    /// Zone sûre : 60 pt en haut et en bas, 80 pt sur les côtés.
    static let safe = Box(x: 80, y: 60, width: 1760, height: 960)
    static let starLabelSize = 23.0
    static let sectorLabelSize = 29.0
    static let floorRadius = 7.0
    static let starGap = 12.0
    static let columns = 4
    static let gridStep = 4.0

    /// Hauteur de l’en-tête et du pied, en points, selon le facteur de Dynamic Type.
    static func headerHeight(factor: Double) -> Double {
        let lines = [29.0, 56, 29, 29].map { TVTypeScale.points($0, factor: factor) * 1.25 }
        return lines.reduce(0, +) + 3 * 6
    }

    static func footerHeight(factor: Double) -> Double {
        TVTypeScale.points(23, factor: factor) * 1.25 + TVTypeScale.points(29, factor: factor) * 1.25 + 6
    }

    static func sky(factor: Double) -> Box {
        let top = safe.y + headerHeight(factor: factor) + 16
        let bottom = safe.maxY - footerHeight(factor: factor) - 16
        return Box(x: safe.x, y: top, width: safe.width, height: max(120, bottom - top))
    }

    /// Rayon : surface proportionnelle à la part de capitalisation p (en %), au-dessus d’un plancher de 7 pt.
    static func radius(cap: Double?, total: Double) -> Double {
        guard let cap, cap > 0, total > 0, cap.isFinite, total.isFinite else { return floorRadius }
        let share = cap / total * 100
        return (floorRadius * floorRadius + 72 * share).squareRoot()
    }

    static func radii(_ stars: [Star]) -> [String: Double] {
        let total = stars.compactMap(\.marketCap).filter { $0 > 0 && $0.isFinite }.reduce(0, +)
        return Dictionary(uniqueKeysWithValues: stars.map { ($0.symbol, radius(cap: $0.marketCap, total: total)) })
    }

    /// Largeur estimée d’une ligne : SF Pro n’est pas mesurable hors de l’appareil, l’estimation est volontairement large.
    static func textWidth(_ text: String, size: Double) -> Double {
        var units = 0.0
        for scalar in text.unicodeScalars {
            if scalar.value >= 0x2E80 {
                units += 1.0
            } else if scalar == " " {
                units += 0.32
            } else if CharacterSet.uppercaseLetters.contains(scalar) || CharacterSet.decimalDigits.contains(scalar) {
                units += 0.72
            } else {
                units += 0.6
            }
        }
        return (units * size).rounded(.up) + 8
    }

    static func lineHeight(_ size: Double) -> Double { (size * 1.25).rounded(.up) }

    /// Coupe un titre en au plus deux lignes qui tiennent dans `width`.
    static func wrap(_ text: String, size: Double, width: Double) -> [String] {
        if textWidth(text, size: size) <= width { return [text] }
        let words = text.split(separator: " ").map(String.init)
        guard words.count > 1 else { return [text] }
        var best = [text]
        var bestWidth = Double.infinity
        for cut in 1..<words.count {
            let first = words[..<cut].joined(separator: " ")
            let second = words[cut...].joined(separator: " ")
            let widest = max(textWidth(first, size: size), textWidth(second, size: size))
            if widest < bestWidth {
                best = [first, second]
                bestWidth = widest
            }
        }
        return best
    }

    /// Cellules fixes des secteurs présents, dans l’ordre de `StarSector`, 4 par rangée.
    static func cells(sectors: [StarSector], factor: Double) -> [SectorCell] {
        let sky = sky(factor: factor)
        let sizes = ConstellationTextSizes.make(factor: factor)
        let rows = max(1, Int((Double(sectors.count) / Double(columns)).rounded(.up)))
        let width = sky.width / Double(columns)
        let height = sky.height / Double(rows)
        return sectors.enumerated().map { index, sector in
            let frame = Box(
                x: sky.x + Double(index % columns) * width,
                y: sky.y + Double(index / columns) * height,
                width: width,
                height: height
            )
            let lines = wrap(sector.title, size: sizes.sector, width: width - 24)
            let titleWidth = min(width - 24, lines.map { textWidth($0, size: sizes.sector) }.max() ?? 0)
            let titleHeight = Double(lines.count) * lineHeight(sizes.sector)
            let title = PlacedLabel(
                text: lines.joined(separator: "\n"),
                box: Box(x: frame.midX - titleWidth / 2, y: frame.y + 4, width: titleWidth, height: titleHeight),
                size: sizes.sector,
                symbol: nil,
                lines: lines.count
            )
            let area = Box(x: frame.x + 8, y: title.box.maxY + 8, width: width - 16, height: max(24, frame.maxY - title.box.maxY - 12))
            return SectorCell(sector: sector, frame: frame, title: title, area: area)
        }
    }

    /// Ordre de placement : capitalisation décroissante, capitalisations inconnues en dernier, puis symbole.
    static func placementOrder(_ stars: [Star]) -> [Star] {
        stars.sorted { a, b in
            switch (a.marketCap, b.marketCap) {
            case let (x?, y?) where x != y: return x > y
            case (.some, nil): return true
            case (nil, .some): return false
            default: return a.symbol < b.symbol
            }
        }
    }

    /// Points candidats d’une zone, du centre vers le bord, sur des ellipses qui suivent la forme de la zone.
    static func candidates(in area: Box) -> [(x: Double, y: Double)] {
        var points: [(x: Double, y: Double, d: Double, a: Double)] = []
        let cx = area.midX
        let cy = area.midY
        let hx = max(area.width / 2, 1)
        let hy = max(area.height / 2, 1)
        var y = area.y
        while y <= area.maxY {
            var x = area.x
            while x <= area.maxX {
                let dx = (x - cx) / hx
                let dy = (y - cy) / hy
                points.append((x, y, dx * dx + dy * dy, atan2(dy, dx)))
                x += gridStep
            }
            y += gridStep
        }
        points.sort { $0.d != $1.d ? $0.d < $1.d : ($0.a != $1.a ? $0.a < $1.a : ($0.x != $1.x ? $0.x < $1.x : $0.y < $1.y)) }
        return points.map { ($0.x, $0.y) }
    }

    /// Positions fixes : même entrée, mêmes positions. Ne dépend ni du secteur choisi ni de la variation.
    static func place(_ stars: [Star], factor: Double) -> (cells: [SectorCell], stars: [PlacedStar]) {
        let sectors = StarSector.allCases.filter { sector in stars.contains { $0.sector == sector } }
        let cells = cells(sectors: sectors, factor: factor)
        let radii = radii(stars)
        var placed: [PlacedStar] = []
        for cell in cells {
            let members = placementOrder(stars.filter { $0.sector == cell.sector })
            let grid = candidates(in: cell.area)
            var inCell: [PlacedStar] = []
            for star in members {
                let r = min(radii[star.symbol] ?? floorRadius, min(cell.area.width, cell.area.height) / 2)
                let fits = grid.filter { p in
                    p.x - r >= cell.area.x && p.x + r <= cell.area.maxX && p.y - r >= cell.area.y && p.y + r <= cell.area.maxY
                }
                let free = fits.first { p in
                    inCell.allSatisfy { other in
                        let dx = other.x - p.x
                        let dy = other.y - p.y
                        return (dx * dx + dy * dy).squareRoot() >= other.radius + r + starGap
                    }
                }
                let point = free ?? roomiest(fits, among: inCell) ?? (cell.area.midX, cell.area.midY)
                let star = PlacedStar(symbol: star.symbol, sector: star.sector, x: point.x, y: point.y, radius: r)
                inCell.append(star)
            }
            placed += inCell
        }
        return (cells, placed)
    }

    /// Repli quand la zone est pleine : le point le plus éloigné des étoiles déjà posées. La forme n’est jamais retirée.
    private static func roomiest(_ points: [(x: Double, y: Double)], among placed: [PlacedStar]) -> (x: Double, y: Double)? {
        points.max { a, b in clearance(a, placed) < clearance(b, placed) }
    }

    private static func clearance(_ p: (x: Double, y: Double), _ placed: [PlacedStar]) -> Double {
        placed.map { ((p.x - $0.x) * (p.x - $0.x) + (p.y - $0.y) * (p.y - $0.y)).squareRoot() - $0.radius }.min() ?? .infinity
    }

    /// Étoiles nommées : la plus grosse de chaque secteur dans « Tous », toutes celles du secteur choisi sinon.
    static func labelled(_ stars: [Star], filter: StarSector?) -> [Star] {
        if let filter {
            return placementOrder(stars.filter { $0.sector == filter })
        }
        return StarSector.allCases.compactMap { sector in placementOrder(stars.filter { $0.sector == sector }).first }
    }

    /// Étiquettes de 23 pt au moins, sans recouvrement entre elles, ni avec une étoile, ni avec un nom de secteur.
    /// Une étiquette qui ne trouve pas de place est retirée ; l’étoile reste, et le panneau garde la valeur.
    static func labels(stars: [Star], placed: [PlacedStar], cells: [SectorCell], filter: StarSector?, factor: Double) -> [PlacedLabel] {
        let size = ConstellationTextSizes.make(factor: factor).star
        let sky = sky(factor: factor)
        let height = lineHeight(size)
        var taken = cells.map(\.title.box)
        var result: [PlacedLabel] = []
        let positions = Dictionary(uniqueKeysWithValues: placed.map { ($0.symbol, $0) })
        for star in labelled(stars, filter: filter) {
            guard let spot = positions[star.symbol] else { continue }
            let width = textWidth(star.name, size: size)
            let options = [
                Box(x: spot.x - width / 2, y: spot.y + spot.radius + 4, width: width, height: height),
                Box(x: spot.x - width / 2, y: spot.y - spot.radius - 4 - height, width: width, height: height),
                Box(x: spot.x + spot.radius + 8, y: spot.y - height / 2, width: width, height: height),
                Box(x: spot.x - spot.radius - 8 - width, y: spot.y - height / 2, width: width, height: height),
            ]
            let chosen = options.first { box in
                sky.contains(box)
                    && !taken.contains { $0.intersects(box) }
                    && !placed.contains { box.intersectsCircle(x: $0.x, y: $0.y, r: $0.radius + 2) }
            }
            guard let chosen else { continue }
            taken.append(chosen)
            result.append(PlacedLabel(text: star.name, box: chosen, size: size, symbol: star.symbol))
        }
        return result
    }
}

enum ConstellationModel {
    static let refresh: Duration = .seconds(300)
    static let members: [PresetEntry] = Presets.cac40.entries

    /// Variations de la dernière séance close commune : jamais un cours de séance mêlé à une clôture.
    static func snapshot(members: [PresetEntry], closes: [DailyCloses], caps: [String: Double], now: Date) -> ConstellationSnapshot {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = CloseMarket.paris.timeZone
        let bySymbol = Dictionary(closes.map { ($0.symbol, $0) }, uniquingKeysWith: { first, _ in first })
        var sessions: [String: [ClosedSession]] = [:]
        for entry in members {
            if let daily = bySymbol[entry.symbol] {
                sessions[entry.symbol] = MarketClose.sessions(daily.points, market: .paris, now: now)
            }
        }
        let latest = sessions.values.compactMap { $0.first?.day }.max()
        let key = latest.map { calendar.dateComponents([.year, .month, .day], from: $0) }
        var stars: [Star] = []
        var used: [Date] = []
        for entry in members {
            let session = sessions[entry.symbol]?.first { session in
                key != nil && calendar.dateComponents([.year, .month, .day], from: session.day) == key
            }
            if session != nil, let received = bySymbol[entry.symbol]?.receivedAt { used.append(received) }
            let cap = caps[entry.symbol].flatMap { $0 > 0 && $0.isFinite ? $0 : nil }
            stars.append(Star(
                symbol: entry.symbol,
                name: entry.name,
                sector: StarSector.of(entry.symbol),
                marketCap: cap,
                close: session?.close,
                changePercent: session?.changePercent
            ))
        }
        return ConstellationSnapshot(day: used.isEmpty ? nil : latest, stars: stars, receivedAt: used.min())
    }

    static func census(_ stars: [Star]) -> StarCensus {
        var census = StarCensus()
        for star in stars {
            switch star.tone {
            case .rise?: census.rise += 1
            case .fall?: census.fall += 1
            case .flat?: census.flat += 1
            case nil: census.missing += 1
            }
        }
        return census
    }

    /// « Tous », puis chaque secteur présent, dans l’ordre fixe de `StarSector`.
    static func filters(_ stars: [Star]) -> [StarSector?] {
        [nil] + StarSector.allCases.filter { sector in stars.contains { $0.sector == sector } }.map { Optional($0) }
    }

    /// Gauche et droite : secteur précédent ou suivant, avec retour au début.
    static func move(_ index: Int, by step: Int, count: Int) -> Int {
        guard count > 0 else { return 0 }
        return ((index + step) % count + count) % count
    }

    static func filterTitle(_ filter: StarSector?) -> String {
        filter?.title ?? L10n.text("Tous les secteurs")
    }

    static func count(_ value: Int) -> String {
        Numerals.number(Double(value), minimumFractionDigits: 0, maximumFractionDigits: 0, style: FormatStore.number, locale: .autoupdatingCurrent)
    }

    static func censusParts(_ census: StarCensus) -> [String] {
        var parts = [
            String(format: L10n.text("%@ en hausse"), count(census.rise)),
            String(format: L10n.text("%@ en baisse"), count(census.fall)),
            String(format: L10n.text("%@ sans variation"), count(census.flat)),
        ]
        if census.missing > 0 {
            parts.append(String(format: L10n.text("%@ sans cours"), count(census.missing)))
        }
        return parts
    }

    static func dateLine(_ day: Date) -> String {
        String(format: L10n.text("Cours de clôture du\u{00A0}%@"), MarketFormat.sessionDay(day))
    }

    /// Résumé parlé de l’en-tête.
    static func summary(_ snapshot: ConstellationSnapshot, freshness: DataFreshness, now: Date) -> String {
        var parts = [L10n.text("La Constellation"), Presets.cac40.title]
        if snapshot.isUnavailable {
            parts.append(L10n.text("Indisponible"))
        } else {
            parts.append(censusParts(census(snapshot.stars)).joined(separator: ", "))
            if let day = snapshot.day {
                parts.append(String(format: L10n.text("Cours de clôture du\u{00A0}%@"), MarketFormat.spokenDay(day)))
            }
            parts.append(L10n.text("Taille\u{00A0}: capitalisation"))
        }
        if let late = DataFreshness.lateText(freshness, now: now) { parts.append(late) }
        return parts.map { $0.hasSuffix(".") ? $0 : $0 + "." }.joined(separator: " ")
    }

    /// Libellé VoiceOver d’une étoile, pour le rotor.
    static func spoken(_ star: Star, day: Date?) -> String {
        var text: String
        if let change = star.changePercent, let day {
            let spokenDay = MarketFormat.spokenDay(day)
            switch ChangeTone(change) {
            case .rise:
                text = String(format: L10n.text("%1$@, en hausse de\u{00A0}%2$@, cours de clôture du\u{00A0}%3$@."), star.name, MarketFormat.magnitude(change), spokenDay)
            case .fall:
                text = String(format: L10n.text("%1$@, en baisse de\u{00A0}%2$@, cours de clôture du\u{00A0}%3$@."), star.name, MarketFormat.magnitude(change), spokenDay)
            case .flat:
                text = String(format: L10n.text("%1$@, stable, cours de clôture du\u{00A0}%2$@."), star.name, spokenDay)
            }
        } else {
            text = String(format: L10n.text("%@, variation indisponible."), star.name)
        }
        text += " " + star.sector.title + "."
        if star.marketCap == nil { text += " " + L10n.text("Capitalisation indisponible") + "." }
        return text
    }

    /// Lignes du panneau « Valeurs exactes », triées par capitalisation.
    static func rows(_ stars: [Star], filter: StarSector?) -> [Star] {
        ConstellationLayout.placementOrder(stars.filter { filter == nil || $0.sector == filter })
    }

    static func capText(_ star: Star) -> String {
        star.marketCap == nil ? L10n.text("Capitalisation indisponible") : MarketFormat.cap(star.marketCap)
    }
}

/// Réglages d’accessibilité qui changent le dessin, gardés hors de SwiftUI pour être testés.
struct ShowMotion: Equatable, Sendable {
    var reduceMotion: Bool
    var reduceTransparency: Bool

    /// Rayon et opacité du halo : rayon r × (1,5 + 2,4 × e), opacité 0,25 + 0,75 × e, e = min(|variation|, 3) / 3.
    func halo(radius: Double, change: Double?) -> (radius: Double, opacity: Double)? {
        guard !reduceTransparency, let change, ChangeTone(change) != .flat else { return nil }
        let e = min(abs(change), 3) / 3
        return (radius * (1.5 + 2.4 * e), 0.25 + 0.75 * e)
    }

    /// Contour blanc de 2 pt quand la transparence est réduite.
    var outline: Double { reduceTransparency ? 2 : 0 }

    /// Fond du panneau « Valeurs exactes » : plein quand la transparence est réduite.
    var panelOpacity: Double { reduceTransparency ? 1 : 0.92 }

    /// Durée des changements : instantanés quand le mouvement est réduit.
    func duration(_ normal: Double) -> Double { reduceMotion ? 0 : normal }

    /// La spec n’a ni scintillement ni dérive, dans aucun mode.
    var twinkles: Bool { false }
}

#if DEBUG
/// Données d’exemple : 40 valeurs fixes, jamais des cours réels.
struct ConstellationSample: ConstellationSource {
    /// Mardi 1er décembre 2026, 20:45 à Paris.
    static let reference: Date = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = CloseMarket.paris.timeZone
        return calendar.date(from: DateComponents(year: 2026, month: 12, day: 1, hour: 20, minute: 45))!
    }()

    /// Variations d’exemple en %. Une nulle (Engie), une hausse nette (Kering), une baisse nette (Renault).
    static let changes: [String: Double] = [
        "AC.PA": 0.84, "AI.PA": 1.12, "AIR.PA": 1.45, "MT.AS": -0.62, "CS.PA": 0.71, "BNP.PA": 0.38,
        "EN.PA": -0.27, "BVI.PA": 0.19, "CAP.PA": -1.08, "CA.PA": 0.33, "ACA.PA": 0.52, "BN.PA": 0.46,
        "DSY.PA": -0.91, "FGR.PA": 0.64, "ENGI.PA": 0, "EL.PA": 0.88, "ERF.PA": -0.44, "ENX.PA": 0.29,
        "RMS.PA": 1.31, "KER.PA": 3.42, "OR.PA": 0.95, "LR.PA": 0.57, "MC.PA": 1.86, "ML.PA": -0.35,
        "ORA.PA": 0.12, "RI.PA": -0.58, "PUB.PA": 0.77, "RNO.PA": -2.87, "SAF.PA": 1.02, "SGO.PA": 0.41,
        "SAN.PA": -0.73, "SU.PA": 1.24, "GLE.PA": 0.66, "STLAP.PA": -1.36, "STMPA.PA": 0.93, "HO.PA": 0.48,
        "TTE.PA": -0.81, "URW.PA": 0.22, "VIE.PA": 0.36, "DG.PA": 0.59,
    ]

    /// Capitalisations d’exemple en euros. Trois valeurs sans capitalisation.
    static let caps: [String: Double] = [
        "AC.PA": 11e9, "AI.PA": 92e9, "AIR.PA": 128e9, "MT.AS": 21e9, "CS.PA": 78e9, "BNP.PA": 72e9,
        "EN.PA": 13e9, "CAP.PA": 26e9, "CA.PA": 10e9, "ACA.PA": 45e9, "BN.PA": 48e9,
        "DSY.PA": 40e9, "FGR.PA": 9e9, "ENGI.PA": 40e9, "EL.PA": 112e9, "ERF.PA": 11e9,
        "RMS.PA": 240e9, "KER.PA": 27e9, "OR.PA": 205e9, "LR.PA": 26e9, "MC.PA": 305e9, "ML.PA": 22e9,
        "ORA.PA": 30e9, "RI.PA": 24e9, "PUB.PA": 24e9, "RNO.PA": 12e9, "SAF.PA": 112e9, "SGO.PA": 42e9,
        "SAN.PA": 112e9, "SU.PA": 132e9, "GLE.PA": 30e9, "STMPA.PA": 20e9, "HO.PA": 52e9,
        "TTE.PA": 125e9, "URW.PA": 11e9, "VIE.PA": 21e9, "DG.PA": 70e9,
    ]

    func dailyCloses(symbols: [String]) async throws -> [DailyCloses] {
        Self.closes(symbols: symbols)
    }

    func marketCaps(symbols: [String]) async -> [String: Double] {
        Self.caps.filter { symbols.contains($0.key) }
    }

    /// Deux clôtures par valeur : lundi 30 novembre et mardi 1er décembre 2026, à 17:35 à Paris.
    static func closes(symbols: [String]) -> [DailyCloses] {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = CloseMarket.paris.timeZone
        let monday = calendar.date(from: DateComponents(year: 2026, month: 11, day: 30, hour: 17, minute: 35))!
        let tuesday = calendar.date(from: DateComponents(year: 2026, month: 12, day: 1, hour: 17, minute: 35))!
        return symbols.enumerated().compactMap { index, symbol in
            guard let change = changes[symbol] else { return nil }
            let base = 40 + Double(index) * 9.5
            return DailyCloses(
                symbol: symbol,
                points: [
                    QuotePoint(time: monday.timeIntervalSince1970, close: base),
                    QuotePoint(time: tuesday.timeIntervalSince1970, close: base * (1 + change / 100)),
                ],
                receivedAt: reference
            )
        }
    }
}
#endif
