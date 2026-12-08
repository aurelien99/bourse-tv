import SwiftUI

/// L’accueil inactif ne demande pas le focus : sinon il le reprend au spectacle, et Menu ne part pas.
enum HomeFocusPolicy {
    static func usesUserInitiatedDefault(_ active: Bool) -> Bool {
        active
    }
}

struct HomeView: View {
    var symbols: [String]
    var known: [String: Quote]
    var loading: Bool
    var offline: Bool
    var preferred: String?
    var active: Bool
    var onOpen: (String) -> Void
    var onAdd: () -> Void
    var onSleep: () -> Void
    var onRemove: (String) -> Void
    var onAbout: () -> Void
    var onSettings: () -> Void
    var onActivity: () -> Void

    @FocusState private var focus: String?
    @FocusState private var veilleFocused: Bool

    private var selectedSymbol: String? {
        if let focus, symbols.contains(focus) { return focus }
        return symbols.first
    }

    private var selectedQuote: Quote? {
        guard let selectedSymbol else { return nil }
        return known[selectedSymbol]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            headerBlock
            HStack(alignment: .top, spacing: 48) {
                favoritesBlock
                    .frame(width: 760)
                previewBlock
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            helpLine
        }
        .onChange(of: focus) { _, _ in onActivity() }
        .onChange(of: symbols) { _, symbols in
            guard active else {
                focus = nil
                veilleFocused = false
                return
            }
            if symbols.isEmpty {
                focus = nil
                veilleFocused = true
                return
            }
            if let focus, symbols.contains(focus) { return }
            focus = preferred.flatMap { symbols.contains($0) ? $0 : nil } ?? symbols.first
        }
        .onChange(of: active) { _, isActive in
            guard isActive else {
                focus = nil
                veilleFocused = false
                return
            }
            if symbols.isEmpty {
                veilleFocused = true
                return
            }
            if let preferred, symbols.contains(preferred) {
                focus = preferred
            } else if focus == nil {
                focus = symbols.first
            }
        }
        .onAppear {
            guard active else {
                focus = nil
                veilleFocused = false
                return
            }
            if symbols.isEmpty {
                veilleFocused = true
            } else if focus == nil {
                focus = preferred ?? symbols.first
            }
        }
        .homeDefaultFocus(
            active: active,
            symbolsEmpty: symbols.isEmpty,
            preferred: preferred ?? symbols.first,
            veille: $veilleFocused,
            row: $focus
        )
        .onPlayPauseCommand {
            guard active, let symbol = focus ?? symbols.first else { return }
            onActivity()
            onOpen(symbol)
        }
    }

    private var helpLine: some View {
        Text("Clic pour ouvrir  ·  Appui long pour supprimer  ·  Menu quitte l’application")
            .tvFont(23)
            .foregroundStyle(Palette.help)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 8)
    }

    private var headerBlock: some View {
        HomeHeader(
            symbols: symbols,
            offline: offline,
            veilleFocused: $veilleFocused,
            onSleep: { onActivity(); onSleep() },
            onAbout: { onActivity(); onAbout() },
            onSettings: { onActivity(); onSettings() }
        )
    }

    private var favoritesBlock: some View {
        FavoritesColumn(
            symbols: symbols,
            known: known,
            loading: loading,
            offline: offline,
            focus: $focus,
            onOpen: { symbol in
                onActivity()
                onOpen(symbol)
            },
            onAdd: { onActivity(); onAdd() },
            onRemove: { symbol in
                onActivity()
                onRemove(symbol)
            },
            neighbor: neighbor(of:offset:)
        )
    }

    private var previewBlock: some View {
        Group {
            if let selectedSymbol {
                PreviewPane(
                    symbol: selectedSymbol,
                    quote: selectedQuote,
                    loading: loading,
                    offline: offline
                )
            } else if loading {
                placeholder(L10n.text("Chargement des cours…"))
            } else {
                placeholder(L10n.text("Ajoutez une valeur pour remplir l’écran."))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func neighbor(of symbol: String, offset: Int) -> String? {
        guard let index = symbols.firstIndex(of: symbol) else { return symbols.first }
        let target = index + offset
        guard symbols.indices.contains(target) else { return symbol }
        return symbols[target]
    }

    private func placeholder(_ title: String) -> some View {
        VStack(alignment: .leading) {
            Spacer()
            Text(title)
                .tvFont(40, weight: .medium)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}

private extension View {
    /// Actif : même focus par défaut qu’avant. Inactif : plus de `.defaultFocus` utilisateur, et plus dans l’arbre de focus.
    @ViewBuilder
    func homeDefaultFocus(
        active: Bool,
        symbolsEmpty: Bool,
        preferred: String?,
        veille: FocusState<Bool>.Binding,
        row: FocusState<String?>.Binding
    ) -> some View {
        switch HomeFocusPolicy.usesUserInitiatedDefault(active) {
        case true:
            self
                .defaultFocus(veille, symbolsEmpty, priority: .userInitiated)
                .defaultFocus(row, preferred, priority: symbolsEmpty ? .automatic : .userInitiated)
        case false:
            self
                .disabled(true)
                .accessibilityHidden(true)
                .accessibilityElement(children: .ignore)
                .allowsHitTesting(false)
                .hidden()
        }
    }
}

private struct HomeHeader: View {
    var symbols: [String]
    var offline: Bool
    var veilleFocused: FocusState<Bool>.Binding
    var onSleep: () -> Void
    var onAbout: () -> Void
    var onSettings: () -> Void

    var body: some View {
        HStack(alignment: .center, spacing: 24) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Bourse")
                    .tvFont(54, weight: .semibold)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
                Text(Sessions.summary(symbols: symbols))
                    .tvFont(24)
                    .foregroundStyle(.white.opacity(0.5))
                    .lineLimit(1)
                Text(offline ? "Hors ligne · Cours différés" : "Cours différés")
                    .tvFont(23)
                    .foregroundStyle(Palette.help)
                    .lineLimit(1)
            }
            .layoutPriority(1)
            Button(action: onSleep) {
                TVActionLabel(title: "Spectacle", systemImage: "sparkles.tv")
            }
            .buttonStyle(.borderedProminent)
            .focused(veilleFocused)
            .accessibilityLabel(Text("Spectacle"))
            Button(action: onAbout) {
                TVActionLabel(title: "À propos", systemImage: "info.circle")
            }
            .buttonStyle(.bordered)
            Button(action: onSettings) {
                TVActionLabel(title: "Réglages", systemImage: "gearshape")
            }
            .buttonStyle(.bordered)
            .accessibilityLabel(Text("Réglages"))
            Spacer(minLength: 16)
            ParisClock()
        }
    }
}

private struct FavoritesColumn: View {
    var symbols: [String]
    var known: [String: Quote]
    var loading: Bool
    var offline: Bool
    var focus: FocusState<String?>.Binding
    var onOpen: (String) -> Void
    var onAdd: () -> Void
    var onRemove: (String) -> Void
    var neighbor: (String, Int) -> String?

    @State private var pendingDelete: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Favoris")
                .tvFont(24, weight: .medium)
                .foregroundStyle(Palette.help)
            ScrollView {
                VStack(spacing: 16) {
                    ForEach(symbols, id: \.self) { symbol in
                        favoriteButton(symbol)
                    }
                    HStack {
                        Button(action: onAdd) {
                            Label("Ajouter une valeur", systemImage: "plus")
                                .tvFont(30, weight: .semibold)
                        }
                        .buttonStyle(.bordered)
                        .buttonBorderShape(.capsule)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                }
                .scrollTargetLayout()
                .padding(.horizontal, 24)
                .padding(.top, 24)
                .padding(.bottom, 24)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollTargetBehavior(.viewAligned(limitBehavior: .always))
        }
        .confirmationDialog(Text("Supprimer cette valeur ?"), isPresented: deleteShown, titleVisibility: .visible) {
            let symbol = pendingDelete
            Button("Supprimer", role: .destructive) {
                pendingDelete = nil
                if let symbol { removeFavorite(symbol) }
            }
            Button("Annuler", role: .cancel) { pendingDelete = nil }
        } message: {
            Text(deleteMessage)
        }
    }

    private var deleteShown: Binding<Bool> {
        Binding(get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } })
    }

    private var deleteMessage: String {
        guard let pendingDelete else { return "" }
        let name = known[pendingDelete]?.name ?? pendingDelete
        return String(format: L10n.text("%@ quittera les favoris."), name)
    }

    private func removeFavorite(_ symbol: String) {
        if focus.wrappedValue == symbol {
            let next = neighbor(symbol, 1)
            let previous = neighbor(symbol, -1)
            if let next, next != symbol {
                focus.wrappedValue = next
            } else if let previous, previous != symbol {
                focus.wrappedValue = previous
            } else {
                focus.wrappedValue = nil
            }
        }
        onRemove(symbol)
    }

    private func favoriteButton(_ symbol: String) -> some View {
        Button {
            onOpen(symbol)
        } label: {
            QuoteRow(symbol: symbol, quote: known[symbol], loading: loading, offline: offline)
        }
        .buttonStyle(.card)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(QuoteRow.spoken(symbol: symbol, quote: known[symbol], loading: loading, offline: offline))
        .accessibilityAddTraits(.isButton)
        .accessibilityAction(named: Text("Supprimer")) {
            pendingDelete = symbol
        }
        .focused(focus, equals: symbol)
        .contextMenu {
            Button("Supprimer", role: .destructive) {
                removeFavorite(symbol)
            }
            Button("Annuler", role: .cancel) {}
        }
    }
}

private struct QuoteRow: View {
    var symbol: String
    var quote: Quote?
    var loading: Bool
    var offline: Bool

    static func spoken(symbol: String, quote: Quote?, loading: Bool, offline: Bool) -> String {
        let status = QuoteCaption.line(quote: quote, loading: loading && quote == nil, offline: offline)
        let spokenName = DisplayName.visible(symbol: symbol, fetched: quote?.name, loading: loading && quote == nil)
        guard let quote else { return "\(spokenName), \(symbol). \(status)" }
        let price = MarketFormat.price(quote.price, currency: quote.currency, instrument: quote.instrument, decimals: quote.decimals)
        return "\(spokenName), \(symbol), \(price), \(MarketFormat.percent(quote.changePercent)). \(status)"
    }

    var body: some View {
        HStack(spacing: 18) {
            VStack(alignment: .leading, spacing: 2) {
                Text(symbol)
                    .tvFont(30, weight: .semibold)
                Text(DisplayName.visible(symbol: symbol, fetched: quote?.name, loading: loading && quote == nil))
                    .tvFont(23)
                    .foregroundStyle(.white.opacity(0.5))
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Sparkline(values: quote?.sparkline ?? [], positive: (quote?.change ?? 0) >= 0)
                .frame(width: 150, height: 46)
            VStack(alignment: .trailing, spacing: 6) {
                if let quote {
                    Text(MarketFormat.price(quote.price, currency: quote.currency, instrument: quote.instrument, decimals: quote.decimals))
                        .tvFont(30, weight: .medium)
                        .monospacedDigit()
                        .lineLimit(1)
                        .truncationMode(.tail)
                    PercentPill(value: quote.changePercent, textSize: 23)
                } else {
                    Text(loading ? "…" : "Indisponible")
                        .tvFont(28, weight: .medium)
                }
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
    }
}

private struct PreviewPane: View {
    var symbol: String
    var quote: Quote?
    var loading: Bool
    var offline: Bool

    private var points: [QuotePoint] {
        guard let quote else { return [] }
        return zip(quote.sparkTimes, quote.sparkline).map { QuotePoint(time: $0.0, close: $0.1) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            if let quote {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(quote.symbol)
                            .tvFont(72, weight: .semibold)
                        Text(DisplayName.visible(symbol: quote.symbol, fetched: quote.name, loading: false))
                            .tvFont(32)
                            .foregroundStyle(.white.opacity(0.78))
                            .lineLimit(1)
                        Text(subtitle(quote))
                            .tvFont(24)
                            .foregroundStyle(Palette.help)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 10) {
                        Text(MarketFormat.price(quote.price, currency: quote.currency, instrument: quote.instrument, decimals: quote.decimals))
                            .tvFont(64, weight: .medium)
                            .monospacedDigit()
                            .lineLimit(1)
                            .truncationMode(.tail)
                        HStack(spacing: 12) {
                            PercentPill(value: quote.changePercent)
                            Text("Aujourd’hui")
                                .tvFont(24)
                                .foregroundStyle(.white.opacity(0.5))
                        }
                        Text(QuoteCaption.line(quote: quote, loading: loading, offline: offline))
                            .tvFont(23)
                            .foregroundStyle(Color(white: 0.8))
                    }
                }
                MarketChartView(
                    points: points,
                    volumes: [],
                    positive: quote.change >= 0,
                    scrubbing: false,
                    baseline: quote.previousClose,
                    axis: .intraday,
                    scrub: nil
                )
                .frame(maxHeight: .infinity)
            } else {
                Text(symbol)
                    .tvFont(72, weight: .semibold)
                Text(QuoteCaption.line(quote: nil, loading: loading, offline: offline))
                    .tvFont(40, weight: .medium)
                Spacer()
            }
        }
        .padding(.top, 8)
    }

    private func subtitle(_ quote: Quote) -> String {
        [quote.exchange, quote.currency, Sessions.label(symbol: quote.symbol)].filter { !$0.isEmpty }.joined(separator: " · ")
    }
}

private struct ParisClock: View {
    var body: some View {
        TimelineView(.periodic(from: .now, by: 30)) { context in
            let clock = MarketFormat.clock(context.date)
            VStack(alignment: .trailing, spacing: 2) {
                Text(clock.time)
                    .tvFont(32, weight: .medium)
                    .monospacedDigit()
                Text(clock.day)
                    .tvFont(23)
                    .foregroundStyle(Palette.help)
            }
        }
    }
}
