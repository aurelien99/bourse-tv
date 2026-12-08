import SwiftUI

struct SearchView: View {
    var existing: [String]
    var onAdd: (String) -> Void
    var onClose: () -> Void
    var onActivity: () -> Void

    @State private var query = ""
    @State private var hits: [SearchHit] = []
    @State private var phase: Phase = .idle

    private enum Phase {
        case idle
        case searching
        case results
        case empty
        case failed
    }

    private var trimmed: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    HStack {
                        Button { onActivity(); onClose() } label: {
                            TVActionLabel(title: "Accueil", systemImage: "house.fill")
                        }
                        .buttonStyle(.bordered)
                        .accessibilityLabel(Text("Accueil"))
                        Spacer()
                        Text(existing.count >= Symbols.maximum
                             ? L10n.text("24 favoris maximum")
                             : String(format: L10n.text("%lld favoris"), existing.count))
                            .tvFont(24)
                            .foregroundStyle(Color(white: 0.8))
                    }
                    Text("Ajouter une valeur")
                        .tvFont(64, weight: .semibold)
                    Text("Une action, un indice ou un ETF. Pas d’actualités.")
                        .tvFont(28)
                        .foregroundStyle(Color(white: 0.8))
                    if trimmed.isEmpty {
                        ForEach(Presets.all) { list in
                            presetSection(list)
                        }
                    } else {
                        results
                    }
                }
            }
            .searchable(text: $query, prompt: "Nom ou symbole")
        }
        .onExitCommand {
            onActivity()
            if !trimmed.isEmpty {
                query = ""
                return
            }
            onClose()
        }
        .onChange(of: query) { _, _ in onActivity() }
        .task(id: query) {
            let current = query
            do { try await Task.sleep(for: .milliseconds(280)) } catch { return }
            let needle = current.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !needle.isEmpty else {
                hits = []
                phase = .idle
                return
            }
            phase = .searching
            do {
                let found = try await MarketClient.shared.search(needle)
                if Task.isCancelled { return }
                hits = found
                phase = found.isEmpty ? .empty : .results
            } catch is CancellationError {
                return
            } catch {
                if Task.isCancelled { return }
                hits = []
                phase = .failed
            }
        }
    }

    @ViewBuilder
    private var results: some View {
        switch phase {
        case .idle, .searching:
            Text("Recherche…")
                .tvFont(28)
                .foregroundStyle(Color(white: 0.8))
        case .empty:
            Text("Aucun résultat")
                .tvFont(32, weight: .medium)
        case .failed:
            Text("Recherche indisponible")
                .tvFont(32, weight: .medium)
        case .results:
            VStack(spacing: 16) {
                ForEach(hits) { hit in
                    addButton(symbol: hit.symbol, name: hit.name, detail: hit.exchange)
                }
            }
        }
    }

    private func presetSection(_ list: PresetList) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(LocalizedStringKey(stringLiteral: list.title))
                .tvFont(36, weight: .semibold)
            Text(LocalizedStringKey(stringLiteral: list.note))
                .tvFont(23)
                .foregroundStyle(Color(white: 0.8))
            VStack(spacing: 12) {
                ForEach(list.entries) { entry in
                    addButton(symbol: entry.symbol, name: entry.name, detail: entry.symbol)
                }
            }
        }
    }

    private func addButton(symbol: String, name: String, detail: String) -> some View {
        let already = existing.contains(symbol)
        let full = existing.count >= Symbols.maximum
        return Button {
            onActivity()
            guard !already, !full else { return }
            onAdd(symbol)
            onClose()
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 6) {
                    Text(symbol)
                        .tvFont(32, weight: .semibold)
                    Text(name)
                        .tvFont(24)
                        .foregroundStyle(Color(white: 0.8))
                        .lineLimit(1)
                }
                Spacer()
                Text(status(already: already, full: full, detail: detail))
                    .tvFont(24)
                    .foregroundStyle(already ? Palette.mark : Color(white: 0.8))
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
        }
        .buttonStyle(.card)
        .disabled(already || full)
    }

    private func status(already: Bool, full: Bool, detail: String) -> String {
        if already { return L10n.text("Ajouté") }
        if full { return L10n.text("Liste pleine") }
        return detail
    }
}
