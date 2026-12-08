import SwiftUI

/// Le Match : un favori contre l’indice de sa place, puis CAC 40 contre S&P 500. Règles et textes : `MatchModel`.
struct MatchView: View {
    var favorites: [String]
    var source: any MatchSource
    var now: @Sendable () -> Date
    var panelOpen: Bool
    var onOpenPanel: () -> Void
    var onMenu: () -> Void
    var overrides = ShowOverrides.current

    @State private var index = 0
    @State private var state: DuelState?
    @State private var announce = false
    @State private var drawn: CGFloat = 1
    @FocusState private var focused: Bool
    @Namespace private var lead
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.accessibilityReduceTransparency) private var systemReduceTransparency

    private var motion: ShowMotion {
        ShowMotion(
            reduceMotion: systemReduceMotion || overrides.reduceMotion,
            reduceTransparency: systemReduceTransparency || overrides.reduceTransparency
        )
    }

    private var duels: [Duel] { MatchDuels.duels(favorites: favorites) }

    private var duel: Duel {
        let all = duels
        return all[min(max(index, 0), all.count - 1)]
    }

    private var shown: DuelState? {
        guard let state, state.duel == duel else { return nil }
        return state
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(alignment: .leading, spacing: 20) {
                header
                if let shown {
                    TimelineView(.periodic(from: .now, by: 30)) { _ in
                        notices(shown)
                    }
                    scoreboard(shown)
                    trace(shown)
                } else {
                    Text(L10n.text("Chargement des cours…"))
                        .tvFont(29)
                        .foregroundStyle(Palette.help)
                }
                Spacer(minLength: 0)
                ShowFooter(
                    legend: L10n.text("Variation depuis la clôture précédente"),
                    hints: [L10n.text("Gauche et droite\u{00A0}: autre duel"), L10n.text("Clic\u{00A0}: valeurs exactes")].joined(separator: " · ")
                )
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .animation(motion.reduceMotion ? nil : .easeInOut(duration: 0.4), value: duel)
            if panelOpen, let shown {
                MatchPanel(state: shown, motion: motion)
            }
        }
        .focusable(!panelOpen)
        .focused($focused)
        .defaultFocus($focused, true, priority: .userInitiated)
        .onAppear { focused = true }
        .onChange(of: panelOpen) { _, open in if !open { focused = true } }
        .onTapGesture { if !panelOpen { onOpenPanel() } }
        .onExitCommand(perform: onMenu)
        .onMoveCommand { direction in
            guard !panelOpen else { return }
            switch direction {
            case .left: changeDuel(by: -1)
            case .right: changeDuel(by: 1)
            case .up, .down: break
            }
        }
        .task(id: "\(duel.left)|\(duel.right)|\(overrides.state?.rawValue ?? "")") { await refreshLoop(duel) }
    }

    private func changeDuel(by step: Int) {
        let count = duels.count
        guard count > 1 else { return }
        index = MatchModel.move(index, by: step, count: count)
        announce = true
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(L10n.text("Le Match"))
                .tvFont(29)
                .foregroundStyle(Palette.help)
            Text(verbatim: MatchModel.title(duel))
                .tvFont(56, weight: .semibold)
                .lineLimit(1)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: shown.map { MatchModel.spoken($0, freshness: freshness($0), now: now()) } ?? MatchModel.title(duel)))
        .accessibilityAddTraits(.isHeader)
    }

    @ViewBuilder
    private func notices(_ state: DuelState) -> some View {
        let lines = [MatchModel.banner(state), DataFreshness.lateText(freshness(state), now: now())].compactMap { $0 }
        if !lines.isEmpty {
            VStack(alignment: .leading, spacing: 4) {
                ForEach(lines, id: \.self) { line in
                    Text(verbatim: line)
                        .tvFont(29)
                        .lineLimit(2)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 10)
            .background(Color.white.opacity(motion.reduceTransparency ? 0.22 : 0.12), in: RoundedRectangle(cornerRadius: 14))
            .accessibilityHidden(true)
        }
    }

    private func scoreboard(_ state: DuelState) -> some View {
        HStack(alignment: .center, spacing: 24) {
            camp(state.left, symbol: state.duel.left, side: .left, leader: state.leader)
            centre(state)
                .frame(width: 300)
            camp(state.right, symbol: state.duel.right, side: .right, leader: state.leader)
        }
        .animation(motion.reduceMotion ? nil : .easeInOut(duration: 0.7), value: state.leader)
        .animation(motion.reduceMotion ? nil : .easeInOut(duration: 0.3), value: state.isTie)
        .accessibilityHidden(true)
    }

    private func camp(_ camp: MatchCamp?, symbol: String, side: MatchSide, leader: MatchSide?) -> some View {
        let alignment: HorizontalAlignment = side == .left ? .leading : .trailing
        let ahead = camp != nil && leader == side
        return VStack(alignment: alignment, spacing: 12) {
            HStack(spacing: 16) {
                if side == .right { leadTag(visible: ahead) }
                Text(verbatim: camp?.name ?? MatchModel.name(for: symbol))
                    .tvFont(44, weight: .semibold)
                    .lineLimit(1)
                if side == .left { leadTag(visible: ahead) }
            }
            if let camp {
                HStack(spacing: 16) {
                    Image(systemName: camp.tone.symbolName)
                        .tvFont(110, weight: .semibold)
                    Text(verbatim: MarketFormat.percent(camp.change))
                        .tvFont(150, weight: .semibold)
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                }
                .foregroundStyle(color(camp.tone))
                Text(verbatim: MatchModel.clockLine(camp))
                    .tvFont(29)
                    .foregroundStyle(Palette.help)
                    .lineLimit(1)
            } else {
                Text(L10n.text("Indisponible"))
                    .tvFont(56, weight: .semibold)
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity, alignment: side == .left ? .leading : .trailing)
        .background(motion.reduceTransparency ? Color(white: 0.12) : Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 24))
        .overlay(RoundedRectangle(cornerRadius: 24).strokeBorder(Color.white.opacity(ahead ? 1 : 0.2), lineWidth: ahead ? 4 : 2))
    }

    @ViewBuilder
    private func leadTag(visible: Bool) -> some View {
        if visible {
            Text(L10n.text("En tête"))
                .tvFont(29, weight: .semibold)
                .foregroundStyle(.black)
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .background(Color.white, in: Capsule())
                .matchedGeometryEffect(id: "lead", in: lead)
        }
    }

    @ViewBuilder
    private func centre(_ state: DuelState) -> some View {
        VStack(spacing: 8) {
            if state.isTie {
                Text(L10n.text("Égalité"))
                    .tvFont(29, weight: .semibold)
                    .transition(.opacity)
            } else if let gap = state.gap {
                Text(L10n.text("Écart en points de pourcentage"))
                    .tvFont(23)
                    .foregroundStyle(Palette.help)
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
                Text(verbatim: MatchModel.gapText(gap))
                    .tvFont(56, weight: .semibold)
                    .monospacedDigit()
            } else if let text = MatchModel.unavailableText(state) {
                Text(verbatim: text)
                    .tvFont(23)
                    .foregroundStyle(Palette.help)
                    .multilineTextAlignment(.center)
            }
        }
    }

    private func trace(_ state: DuelState) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            if state.window != nil, let left = state.left, let right = state.right {
                HStack(spacing: 32) {
                    legend(name: left.name, dashed: false)
                    legend(name: right.name, dashed: true)
                }
                MatchTrace(state: state, drawn: drawn)
                    .frame(maxWidth: .infinity, minHeight: 160, maxHeight: 280)
            }
            HStack {
                if let line = MatchModel.windowLine(state) { Text(verbatim: line) }
                Spacer(minLength: 24)
                if let line = MatchModel.leadChangesLine(state) { Text(verbatim: line) }
            }
            .tvFont(23)
            .foregroundStyle(Palette.help)
        }
        .accessibilityHidden(true)
    }

    private func legend(name: String, dashed: Bool) -> some View {
        HStack(spacing: 12) {
            Path { path in
                path.move(to: CGPoint(x: 0, y: 6))
                path.addLine(to: CGPoint(x: 48, y: 6))
            }
            .stroke(Color.white, style: StrokeStyle(lineWidth: 4, dash: dashed ? [10, 8] : []))
            .frame(width: 48, height: 12)
            Text(verbatim: name)
                .tvFont(23)
        }
    }

    private func color(_ tone: ChangeTone) -> Color {
        switch tone {
        case .rise: return Palette.up
        case .fall: return Palette.down
        case .flat: return .white
        }
    }

    private func freshness(_ state: DuelState) -> DataFreshness {
        let current = now()
        if overrides.state == .late { return .late(since: state.receivedAt ?? current.addingTimeInterval(-900)) }
        guard let received = state.receivedAt else { return .current }
        return DataFreshness.make(receivedAt: received, now: current, interval: MatchModel.refresh(for: state.duel, now: current))
    }

    private func refreshLoop(_ duel: Duel) async {
        let first = state?.duel != duel
        while !Task.isCancelled {
            await load(duel)
            if first, state?.duel == duel { reveal() }
            do { try await Task.sleep(for: MatchModel.refresh(for: duel, now: now())) } catch { return }
        }
    }

    private func reveal() {
        if motion.reduceMotion {
            drawn = 1
        } else {
            drawn = 0
            withAnimation(.easeInOut(duration: 2.4)) { drawn = 1 }
        }
    }

    private func load(_ duel: Duel) async {
        let next: DuelState
        if overrides.state == .unavailable {
            next = MatchModel.state(duel: duel, left: nil, right: nil)
        } else {
            async let leftData = fetch(duel.left)
            async let rightData = fetch(duel.right)
            let (l, r) = await (leftData, rightData)
            if Task.isCancelled { return }
            let current = now()
            let previous = state?.duel == duel ? state : nil
            let left = MatchModel.camp(symbol: duel.left, daily: l.daily, intraday: l.intraday, now: current) ?? previous?.left
            let right = MatchModel.camp(symbol: duel.right, daily: r.daily, intraday: r.intraday, now: current) ?? previous?.right
            next = MatchModel.state(duel: duel, left: left, right: right)
        }
        state = next
        if announce {
            announce = false
            AccessibilityNotification.Announcement(MatchModel.spoken(next, freshness: freshness(next), now: now())).post()
        }
    }

    private func fetch(_ symbol: String) async -> (daily: DailyCloses?, intraday: IntradayCloses?) {
        async let daily = try? source.dailyCloses(symbol: symbol)
        async let intraday = try? source.intraday(symbol: symbol)
        return await (daily, intraday)
    }
}

extension MatchView {
    /// Source réelle, ou données d’exemple, favoris d’exemple et date fixe avec `-bourse-tv-sample 1` en DEBUG.
    static func feed(favorites: [String], _ overrides: ShowOverrides = .current) -> (favorites: [String], source: any MatchSource, now: @Sendable () -> Date) {
        #if DEBUG
        if overrides.sample {
            return (MatchSample.favorites, MatchSample(), { MatchSample.reference })
        }
        #endif
        return (favorites, MarketClient.shared, { Date() })
    }
}

/// Tracé de la fenêtre commune : camp de gauche en trait plein, camp de droite en tireté, changements de tête en pointillé.
private struct MatchTrace: View {
    var state: DuelState
    var drawn: CGFloat

    var body: some View {
        GeometryReader { geo in
            if let window = state.window {
                let values = (state.leftTrace + state.rightTrace).map(\.change) + [0]
                let low = values.min() ?? 0
                let high = max(values.max() ?? 0, low + 0.01)
                let x: (TimeInterval) -> CGFloat = { time in
                    CGFloat((time - window.start) / max(window.end - window.start, 1)) * geo.size.width
                }
                let y: (Double) -> CGFloat = { change in
                    CGFloat(1 - (change - low) / (high - low)) * (geo.size.height - 36) + 4
                }
                ZStack(alignment: .topLeading) {
                    Path { path in
                        path.move(to: CGPoint(x: 0, y: y(0)))
                        path.addLine(to: CGPoint(x: geo.size.width, y: y(0)))
                    }
                    .stroke(Color.white.opacity(0.35), style: StrokeStyle(lineWidth: 2, dash: [2, 8]))
                    ForEach(state.leadChanges, id: \.self) { time in
                        Path { path in
                            path.move(to: CGPoint(x: x(time), y: 0))
                            path.addLine(to: CGPoint(x: x(time), y: geo.size.height - 32))
                        }
                        .stroke(Color.white.opacity(0.6), style: StrokeStyle(lineWidth: 2, dash: [3, 7]))
                    }
                    line(state.leftTrace, x: x, y: y)
                        .trim(from: 0, to: drawn)
                        .stroke(Color.white, style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
                    line(state.rightTrace, x: x, y: y)
                        .trim(from: 0, to: drawn)
                        .stroke(Color.white, style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round, dash: [12, 10]))
                    HStack {
                        Text(verbatim: MarketFormat.clock(Date(timeIntervalSince1970: window.start)).time)
                        Spacer()
                        Text(verbatim: MarketFormat.clock(Date(timeIntervalSince1970: window.end)).time)
                    }
                    .tvFont(23)
                    .foregroundStyle(Palette.help)
                    .frame(width: geo.size.width, height: geo.size.height, alignment: .bottom)
                }
            }
        }
    }

    private func line(_ points: [TracePoint], x: (TimeInterval) -> CGFloat, y: (Double) -> CGFloat) -> Path {
        var path = Path()
        guard let first = points.first else { return path }
        path.move(to: CGPoint(x: x(first.time), y: y(first.change)))
        for point in points.dropFirst() {
            path.addLine(to: CGPoint(x: x(point.time), y: y(point.change)))
        }
        return path
    }
}

/// Panneau « Valeurs exactes » des deux camps.
private struct MatchPanel: View {
    var state: DuelState
    var motion: ShowMotion

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            Text(L10n.text("Valeurs exactes"))
                .tvFont(40, weight: .semibold)
            Text(verbatim: MatchModel.title(state.duel))
                .tvFont(29)
                .foregroundStyle(Palette.help)
            HStack(alignment: .top, spacing: 48) {
                column(state.left, symbol: state.duel.left)
                column(state.right, symbol: state.duel.right)
            }
            ForEach([MatchModel.windowLine(state), MatchModel.leadChangesLine(state), MatchModel.banner(state)].compactMap { $0 }, id: \.self) { line in
                Text(verbatim: line)
                    .tvFont(23)
                    .foregroundStyle(Palette.help)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color.black.opacity(motion.panelOpacity).ignoresSafeArea())
        .accessibilityElement(children: .contain)
        .accessibilityChartDescriptor(MatchChart(state: state))
    }

    private func column(_ camp: MatchCamp?, symbol: String) -> some View {
        let missing = L10n.text("Indisponible")
        return VStack(alignment: .leading, spacing: 16) {
            Text(verbatim: camp?.name ?? MatchModel.name(for: symbol))
                .tvFont(36, weight: .semibold)
            StatCell(label: L10n.text("Variation"), value: camp.map { MarketFormat.percent($0.change) } ?? missing)
            StatCell(label: L10n.text("Cours"), value: camp.map { price($0.price, symbol: symbol) } ?? missing)
            StatCell(label: L10n.text("Clôture précédente"), value: camp.map { price($0.previousClose, symbol: symbol) } ?? missing)
            StatCell(label: L10n.text("Heure"), value: camp.map(MatchModel.clockLine) ?? missing)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Indices sans devise ; `.PA` en euros ; valeurs américaines en dollars.
    private func price(_ value: Double, symbol: String) -> String {
        if symbol.hasPrefix("^") {
            return MarketFormat.price(value, currency: "", instrument: .index, decimals: 2)
        }
        return MarketFormat.price(value, currency: symbol.hasSuffix(".PA") ? "EUR" : "USD", instrument: .equity, decimals: 2)
    }
}

/// Description du tracé pour VoiceOver : axe des x, l’heure ; axe des y, la variation en % ; une série par camp.
private struct MatchChart: AXChartDescriptorRepresentable {
    var state: DuelState

    func makeChartDescriptor() -> AXChartDescriptor {
        let window = state.window ?? TimeWindow(start: 0, end: 1)
        let values = (state.leftTrace + state.rightTrace).map(\.change) + [0]
        let low = values.min() ?? 0
        let high = max(values.max() ?? 0, low + 0.01)
        let xAxis = AXNumericDataAxisDescriptor(title: L10n.text("Heure"), range: window.start...max(window.end, window.start + 1), gridlinePositions: []) { time in
            MarketFormat.clock(Date(timeIntervalSince1970: time)).time
        }
        let yAxis = AXNumericDataAxisDescriptor(title: L10n.text("Variation"), range: low...high, gridlinePositions: [0]) { MarketFormat.percent($0) }
        let series = [(state.left, state.leftTrace), (state.right, state.rightTrace)].compactMap { camp, trace -> AXDataSeriesDescriptor? in
            guard let camp else { return nil }
            return AXDataSeriesDescriptor(name: camp.name, isContinuous: true, dataPoints: trace.map { AXDataPoint(x: $0.time, y: $0.change) })
        }
        return AXChartDescriptor(title: MatchModel.title(state.duel), summary: MatchModel.windowLine(state), xAxis: xAxis, yAxis: yAxis, additionalAxes: [], series: series)
    }
}
