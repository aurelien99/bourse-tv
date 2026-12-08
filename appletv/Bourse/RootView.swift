import Observation
import SwiftUI
import UIKit

@MainActor
@Observable
final class Session {
    var screen = Screen.home
    var known: [String: Quote] = [:]
    var loading = true
    var offline = false
    var homeSymbol: String?
    /// Accueil, fiche ou galerie : Menu y revient en quittant un spectacle.
    private(set) var showOrigin: Screen = .gallery
    /// Panneau « Valeurs exactes » d’un spectacle : le premier Menu le ferme, le suivant quitte.
    private(set) var showPanel = false
    /// Étape en cours d’Aléatoire.
    private(set) var shuffleStage = ShuffleStage.shows
    private var menu = MenuGate()

    /// `from` est l’écran qu’on quitte : Menu y reviendra. `favorites` choisit la première étape d’Aléatoire.
    func play(_ mode: SleepMode, from origin: Screen, favorites: [String] = []) {
        menu.arm()
        showPanel = false
        showOrigin = ShowOrigin.keeping(origin)
        shuffleStage = ShuffleRotation.stages(favorites: favorites).first ?? .shows
        screen = .sleep(mode)
    }

    /// Étape suivante d’Aléatoire. Sans effet hors d’Aléatoire.
    func advanceShuffle(favorites: [String]) {
        guard screen == .sleep(.shuffle) else { return }
        showPanel = false
        shuffleStage = ShuffleRotation.next(after: shuffleStage, in: ShuffleRotation.stages(favorites: favorites)) ?? .shows
    }

    func openPanel() {
        guard case .sleep = screen else { return }
        showPanel = true
    }

    /// Menu ou repli d’un spectacle : ferme le panneau s’il est ouvert, sinon quitte.
    /// Un second appel du même appui ne fait rien de plus.
    @discardableResult
    func leaveShowOnce(at now: ContinuousClock.Instant = .now) -> Bool {
        guard menu.take(at: now) else { return false }
        if showPanel {
            showPanel = false
        } else {
            screen = showOrigin
        }
        return true
    }

    /// Bouton Accueil : part même juste après un Menu.
    func leaveToHome() {
        showPanel = false
        screen = .home
    }

    /// Menu vers l’accueil. Ignoré si cet appui a déjà quitté un spectacle.
    @discardableResult
    func leaveToHomeOnce(at now: ContinuousClock.Instant = .now) -> Bool {
        guard menu.take(at: now) else { return false }
        leaveToHome()
        return true
    }

    func absorb(symbols: [String], refresh: QuoteRefresh) {
        loading = false
        if !refresh.skipped || !refresh.quotes.isEmpty {
            offline = false
        }
        known = QuoteBoard.merge(symbols: symbols, previous: known, refresh: refresh)
    }

    func noteFailure() {
        loading = false
        offline = true
    }
}

enum Screen: Equatable {
    case home
    case detail(String)
    case search
    case gallery
    case sleep(SleepMode)
    case about
    case settings
}

/// Origine d’un spectacle. Recherche, réglages et un spectacle déjà ouvert retombent sur la galerie.
enum ShowOrigin {
    static func keeping(_ origin: Screen) -> Screen {
        switch origin {
        case .home, .detail, .gallery:
            return origin
        case .search, .sleep, .about, .settings:
            return .gallery
        }
    }
}

/// Un appui Menu ne doit déclencher la sortie qu’une fois, même si la vue et le repli reçoivent tous les deux l’événement.
struct MenuGate {
    static let window: Duration = .milliseconds(350)
    private var claimedAt: ContinuousClock.Instant?

    mutating func take(at now: ContinuousClock.Instant = .now) -> Bool {
        if let claimedAt, claimedAt.duration(to: now) < Self.window {
            return false
        }
        claimedAt = now
        return true
    }

    mutating func arm() {
        claimedAt = nil
    }
}

struct RootView: View {
    @Environment(Library.self) private var library
    @State private var session = Session()

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            HomeView(
                symbols: library.symbols,
                known: session.known,
                loading: session.loading,
                offline: session.offline,
                preferred: session.homeSymbol,
                active: session.screen == .home,
                onOpen: { symbol in
                    session.homeSymbol = symbol
                    session.screen = .detail(symbol)
                },
                onAdd: { session.screen = .search },
                onSleep: { session.screen = .gallery },
                onRemove: { symbol in
                    if session.homeSymbol == symbol {
                        session.homeSymbol = library.symbols.first { $0 != symbol }
                    }
                    library.remove(symbol)
                },
                onAbout: { session.screen = .about },
                onSettings: { session.screen = .settings },
                onActivity: {}
            )
            .opacity(session.screen == .home ? 1 : 0)
            .disabled(session.screen != .home)
            .accessibilityHidden(session.screen != .home)
            .allowsHitTesting(session.screen == .home)
            switch session.screen {
            case .home:
                EmptyView()
            case .detail(let symbol):
                DetailView(
                    symbol: symbol,
                    quote: session.known[symbol],
                    loading: session.loading,
                    offline: session.offline,
                    onHome: { session.screen = .home },
                    onActivity: {}
                )
            case .search:
                SearchView(
                    existing: library.symbols,
                    onAdd: { symbol in library.add(symbol) },
                    onClose: { session.screen = .home },
                    onActivity: {}
                )
            case .gallery:
                GalleryView(
                    current: library.mode,
                    onSelect: { mode in
                        library.select(mode)
                        session.play(mode, from: .gallery, favorites: library.symbols)
                    },
                    onClose: { session.leaveToHome() },
                    onMenu: { _ = session.leaveToHomeOnce() },
                    onActivity: {}
                )
            case .sleep(let mode):
                show(mode)
            case .about:
                AboutView(onClose: { session.screen = .home })
            case .settings:
                SettingsView(
                    onClose: { session.screen = .home },
                    onActivity: {}
                )
            }
        }
        .preferredColorScheme(.dark)
        .onAppear(perform: syncIdleTimer)
        .onChange(of: session.screen) { _, _ in syncIdleTimer() }
        .background {
            switch session.screen {
            case .home, .search:
                EmptyView()
            case .sleep:
                ExitCatcher { _ = session.leaveShowOnce() }
            case .detail, .gallery, .about, .settings:
                ExitCatcher { _ = session.leaveToHomeOnce() }
            }
        }
        .task(id: library.symbols) {
            let symbols = library.symbols
            session.known = session.known.filter { symbols.contains($0.key) }
            if symbols.isEmpty {
                session.loading = false
                session.offline = false
                return
            }
            await reload(symbols)
            while !Task.isCancelled {
                let interval = Sessions.refreshInterval(symbols: symbols)
                do { try await Task.sleep(for: interval) } catch { return }
                await reload(symbols)
            }
        }
    }

    @ViewBuilder
    private func show(_ mode: SleepMode) -> some View {
        switch mode {
        case .constellation:
            constellation
        case .match:
            match
        case .shuffle:
            switch session.shuffleStage {
            case .shows:
                sleepView(.shuffle) { session.advanceShuffle(favorites: library.symbols) }
            case .constellation:
                constellation.task(id: "\(session.shuffleStage.rawValue)|\(session.showPanel)") { await holdShuffleStage() }
            case .match:
                match.task(id: "\(session.shuffleStage.rawValue)|\(session.showPanel)") { await holdShuffleStage() }
            }
        case .horizon, .projector, .slideshow, .mosaic, .ribbon, .candles, .orbit, .balance:
            sleepView(mode, onCycleEnd: nil)
        }
    }

    private func sleepView(_ mode: SleepMode, onCycleEnd: (() -> Void)?) -> some View {
        SleepView(
            mode: mode,
            quotes: orderedQuotes,
            libraryEmpty: library.symbols.isEmpty,
            loading: session.loading,
            offline: session.offline,
            onCycleEnd: onCycleEnd
        ) {
            _ = session.leaveShowOnce()
        }
    }

    private var constellation: some View {
        let feed = ConstellationView.feed()
        return ConstellationView(
            source: feed.source,
            now: feed.now,
            panelOpen: session.showPanel,
            onOpenPanel: { session.openPanel() },
            onMenu: { _ = session.leaveShowOnce() }
        )
    }

    private var match: some View {
        let feed = MatchView.feed(favorites: library.symbols)
        return MatchView(
            favorites: feed.favorites,
            source: feed.source,
            now: feed.now,
            panelOpen: session.showPanel,
            onOpenPanel: { session.openPanel() },
            onMenu: { _ = session.leaveShowOnce() }
        )
    }

    /// La Constellation et Le Match restent 16 s dans Aléatoire. Le panneau ouvert suspend le passage.
    private func holdShuffleStage() async {
        guard !session.showPanel else { return }
        do { try await Task.sleep(for: ShuffleRotation.showDuration) } catch { return }
        session.advanceShuffle(favorites: library.symbols)
    }

    private var orderedQuotes: [Quote] {
        library.symbols.compactMap { session.known[$0] }
    }

    private func syncIdleTimer() {
        let disabled: Bool
        switch session.screen {
        case .sleep:
            disabled = true
        case .home, .detail, .search, .gallery, .about, .settings:
            disabled = false
        }
        UIApplication.shared.isIdleTimerDisabled = disabled
    }

    private func reload(_ symbols: [String]) async {
        do {
            let refresh = try await MarketClient.shared.quotes(for: symbols)
            if Task.isCancelled { return }
            session.absorb(symbols: symbols, refresh: refresh)
        } catch is CancellationError {
            return
        } catch {
            if Task.isCancelled { return }
            session.noteFailure()
        }
    }
}

private struct ExitCatcher: View {
    var onExit: () -> Void

    var body: some View {
        Color.clear
            .frame(width: 0, height: 0)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .onExitCommand(perform: onExit)
    }
}

struct AboutView: View {
    var onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 28) {
            Button(action: onClose) {
                TVActionLabel(title: "Accueil", systemImage: "house.fill")
            }
            .buttonStyle(.bordered)
            .accessibilityLabel(Text("Accueil"))
            Text("À propos")
                .tvFont(64, weight: .semibold)
            Text("Les favoris restent sur cette Apple TV. Aucun compte n’est demandé.")
                .tvFont(32)
            Text("Les cours sont différés. Ils viennent d’un service tiers, pas d’une place de marché officielle.")
                .tvFont(32)
            Text("Politique de confidentialité : l’adresse sera ajoutée avant une mise en ligne.")
                .tvFont(32)
                .foregroundStyle(Palette.help)
            Spacer()
        }
        .onExitCommand(perform: onClose)
    }
}
