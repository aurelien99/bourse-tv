import SwiftUI

enum Palette {
    /// Vert et rouge vifs : texte ou trait sur fond noir (contraste > 6:1).
    private static let green = Color(red: 48 / 255, green: 209 / 255, blue: 88 / 255)
    private static let red = Color(red: 1, green: 69 / 255, blue: 58 / 255)
    /// Fonds de pastille : blanc dessus, contraste mesuré > 5,7:1 et > 6,8:1.
    private static let greenFill = Color(red: 16 / 255, green: 118 / 255, blue: 52 / 255)
    private static let redFill = Color(red: 176 / 255, green: 32 / 255, blue: 32 / 255)

    /// Couleurs de hausse et de baisse : inversées en zh-Hans (`ColorConvention`), jamais remplacées par une autre teinte.
    static let up = ColorConvention.current ? red : green
    static let down = ColorConvention.current ? green : red
    static let upFill = ColorConvention.current ? redFill : greenFill
    static let downFill = ColorConvention.current ? greenFill : redFill
    /// Repère hors variation (« Dernier spectacle », « déjà ajouté ») : vert de l’accent, gris en zh-Hans où le vert dit une baisse.
    static let mark = ColorConvention.current ? help : green
    static let flatFill = Color(red: 84 / 255, green: 84 / 255, blue: 88 / 255)
    static let scrub = Color(red: 100 / 255, green: 210 / 255, blue: 1)
    static let focus = Color(red: 10 / 255, green: 132 / 255, blue: 1)
    /// Texte d'aide sur noir : blanc à 80 %, contraste d'environ 12:1.
    static let help = Color(white: 0.80)
}

struct PercentPill: View {
    var value: Double
    var textSize: CGFloat = 24

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: value > 0 ? "arrow.up" : (value < 0 ? "arrow.down" : "equal"))
                .accessibilityHidden(true)
            Text(MarketFormat.percent(value))
                .monospacedDigit()
        }
        .tvFont(textSize, weight: .semibold)
        .foregroundStyle(.white)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(value > 0 ? Palette.upFill : value < 0 ? Palette.downFill : Palette.flatFill, in: RoundedRectangle(cornerRadius: 8))
        .accessibilityLabel(MarketFormat.percent(value))
    }
}

struct TVActionLabel: View {
    var title: LocalizedStringKey
    var systemImage: String? = nil

    var body: some View {
        HStack(spacing: 12) {
            if let systemImage {
                Image(systemName: systemImage)
                    .accessibilityHidden(true)
            }
            Text(title)
        }
        .tvFont(28, weight: .semibold)
    }
}

struct Sparkline: View {
    var values: [Double]
    var positive: Bool
    var baseline: Double? = nil
    var baselineLabel: String? = nil

    var body: some View {
        GeometryReader { geo in
            let extra = baseline.map { [$0] } ?? []
            ZStack(alignment: .topLeading) {
                Canvas { context, size in
                    let path = linePath(values: values, in: size, including: extra)
                    context.stroke(path, with: .color(positive ? Palette.up : Palette.down), style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                    if let baseline {
                        let y = yPosition(baseline, values: values, including: extra, in: size)
                        let endX = size.height >= 88 && baselineLabel != nil ? size.width - 150 : size.width - 4
                        var dash = Path()
                        dash.move(to: CGPoint(x: 4, y: y))
                        dash.addLine(to: CGPoint(x: max(8, endX), y: y))
                        context.stroke(dash, with: .color(.white.opacity(0.85)), style: StrokeStyle(lineWidth: 2.5, dash: [10, 8]))
                    }
                }
                if geo.size.height >= 88, let baseline, let baselineLabel {
                    let y = yPosition(baseline, values: values, including: extra, in: geo.size)
                    Text(baselineLabel)
                        .tvFont(23)
                        .foregroundStyle(Color(white: 0.92))
                        .position(x: max(72, geo.size.width - 78), y: min(max(y - 16, 14), geo.size.height - 14))
                }
            }
        }
        .accessibilityHidden(true)
    }
}

struct FocusPlate: ViewModifier {
    @Environment(\.isFocused) private var focused

    func body(content: Content) -> some View {
        content
            .background(focused ? Color.white.opacity(0.16) : Color.clear, in: RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(focused ? Color.white : .clear, lineWidth: 5))
    }
}

extension View {
    func focusPlate() -> some View { modifier(FocusPlate()) }

    func tvFont(_ size: CGFloat, weight: Font.Weight = .regular) -> some View {
        modifier(TVScaledFont(size: size, weight: weight))
    }
}

private struct TVScaledFont: ViewModifier {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    var size: CGFloat
    var weight: Font.Weight

    func body(content: Content) -> some View {
        content.font(.system(size: CGFloat(TVTypeScale.points(Double(size), factor: TVTypeScale.factor(level: dynamicTypeSize.tvLevel))), weight: weight))
    }
}

extension DynamicTypeSize {
    /// Facteur de taille des spectacles dessinés à la main : le même que `tvFont`.
    var tvFactor: Double { TVTypeScale.factor(level: tvLevel) }

    fileprivate var tvLevel: Int {
        switch self {
        case .xSmall: return 0
        case .small: return 1
        case .medium: return 2
        case .large: return 3
        case .xLarge: return 4
        case .xxLarge: return 5
        case .xxxLarge: return 6
        case .accessibility1, .accessibility2, .accessibility3, .accessibility4, .accessibility5:
            return 6
        @unknown default:
            return 3
        }
    }
}

/// Attribution sous chaque spectacle qui montre un cours : données publiques Yahoo Finance, différées, à titre d’information seulement.
struct DataAttribution: View {
    var body: some View {
        Text(L10n.text("Données publiques Yahoo Finance, différées, à titre d’information seulement"))
            .tvFont(29)
            .foregroundStyle(Palette.help)
    }
}

/// Pied des spectacles : légende, gestes de la télécommande et attribution.
struct ShowFooter: View {
    var legend: String
    var hints: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(verbatim: legend)
                .tvFont(23)
                .foregroundStyle(Palette.help)
                .lineLimit(1)
            HStack(alignment: .firstTextBaseline) {
                Text(verbatim: hints)
                    .tvFont(23)
                    .foregroundStyle(Palette.help)
                    .lineLimit(1)
                Spacer(minLength: 40)
                DataAttribution()
            }
        }
    }
}

struct StatCell: View {
    var label: String
    var value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .tvFont(23)
                .foregroundStyle(Palette.help)
            Text(value)
                .tvFont(30, weight: .medium)
                .monospacedDigit()
                .foregroundStyle(.white)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

func linePath(values: [Double], in size: CGSize, inset: CGFloat = 4, including extra: [Double] = []) -> Path {
    var path = Path()
    guard values.count >= 2 else { return path }
    func point(_ index: Int) -> CGPoint {
        let x = inset + (size.width - inset * 2) * CGFloat(index) / CGFloat(values.count - 1)
        let y = yPosition(values[index], values: values, including: extra, in: size, inset: inset)
        return CGPoint(x: x, y: y)
    }
    path.move(to: point(0))
    for index in 1..<values.count {
        let previous = point(index - 1)
        let current = point(index)
        let mid = CGPoint(x: (previous.x + current.x) / 2, y: (previous.y + current.y) / 2)
        path.addQuadCurve(to: mid, control: previous)
    }
    path.addLine(to: point(values.count - 1))
    return path
}

func yPosition(_ value: Double, values: [Double], including extra: [Double] = [], in size: CGSize, inset: CGFloat = 4) -> CGFloat {
    let samples = values + extra
    let minValue = samples.min() ?? 0
    let maxValue = samples.max() ?? 1
    let span = max(maxValue - minValue, 0.0001)
    return inset + (size.height - inset * 2) * (1 - CGFloat((value - minValue) / span))
}

extension View {
    /// Bouton mis en avant (plein) ou normal (contour), choisi selon une condition.
    @ViewBuilder
    func emphasisStyle(_ prominent: Bool) -> some View {
        if prominent {
            self.buttonStyle(.borderedProminent)
        } else {
            self.buttonStyle(.bordered)
        }
    }
}
