import SwiftUI

struct SettingsView: View {
    var onClose: () -> Void
    var onActivity: () -> Void

    @State private var number = FormatStore.number
    @State private var date = FormatStore.date

    private var zone: TimeZone { TimeZone(identifier: "Europe/Paris") ?? .current }

    var body: some View {
        VStack(alignment: .leading, spacing: 28) {
            Button {
                onActivity()
                onClose()
            } label: {
                TVActionLabel(title: "Accueil", systemImage: "house.fill")
            }
            .buttonStyle(.bordered)
            .accessibilityLabel(Text("Accueil"))
            Text("Réglages")
                .tvFont(54, weight: .semibold)
            HStack(alignment: .top, spacing: 48) {
                numberMenu
                    .frame(maxWidth: 680)
                dateMenu
                    .frame(maxWidth: 680)
            }
            Spacer(minLength: 0)
        }
        .onExitCommand {
            onActivity()
            onClose()
        }
    }

    private var numberMenu: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Format des nombres")
                .tvFont(28, weight: .semibold)
                .foregroundStyle(Palette.help)
            ForEach(NumberStyle.offered) { style in
                option(selected: number == style) {
                    onActivity()
                    number = style
                    FormatStore.number = style
                } label: {
                    if style == .automatic {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Automatique (langue de l’appareil)")
                                .tvFont(28, weight: .semibold)
                                .lineLimit(1)
                            Text(Numerals.preview(.automatic))
                                .tvFont(23)
                                .foregroundStyle(.white.opacity(0.8))
                                .lineLimit(1)
                        }
                    } else {
                        Text(Numerals.preview(style))
                            .tvFont(28, weight: .semibold)
                            .lineLimit(1)
                    }
                }
            }
        }
    }

    private var dateMenu: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Format des dates et heures")
                    .tvFont(28, weight: .semibold)
                    .foregroundStyle(Palette.help)
                ForEach(DateStyle.allCases) { style in
                    option(selected: date == style) {
                        onActivity()
                        date = style
                        FormatStore.date = style
                    } label: {
                        if style == .automatic {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Automatique")
                                    .tvFont(28, weight: .semibold)
                                    .lineLimit(1)
                                Text(DateText.preview(.automatic, timeZone: zone))
                                    .tvFont(23)
                                    .foregroundStyle(.white.opacity(0.8))
                                    .lineLimit(1)
                            }
                        } else {
                            Text(DateText.preview(style, timeZone: zone))
                                .tvFont(28, weight: .semibold)
                                .lineLimit(1)
                        }
                    }
                }
            }
            .padding(.bottom, 24)
        }
    }

    private func option<Label: View>(
        selected: Bool,
        action: @escaping () -> Void,
        @ViewBuilder label: () -> Label
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 16) {
                Image(systemName: "checkmark")
                    .font(.system(size: 24, weight: .semibold))
                    .opacity(selected ? 1 : 0)
                    .accessibilityHidden(true)
                label()
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
        }
        .emphasisStyle(selected)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
