import SwiftUI

/// La Constellation : les 40 valeurs du CAC 40 à la dernière clôture. Positions et textes : `ConstellationModel`.
struct ConstellationView: View {
    var source: any ConstellationSource
    var now: @Sendable () -> Date
    var panelOpen: Bool
    var onOpenPanel: () -> Void
    var onMenu: () -> Void
    var overrides = ShowOverrides.current

    @State private var snapshot: ConstellationSnapshot?
    @State private var filterIndex = 0
    @FocusState private var focused: Bool
    @Namespace private var rotor
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.accessibilityReduceTransparency) private var systemReduceTransparency
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var motion: ShowMotion {
        ShowMotion(
            reduceMotion: systemReduceMotion || overrides.reduceMotion,
            reduceTransparency: systemReduceTransparency || overrides.reduceTransparency
        )
    }

    private var factor: Double { dynamicTypeSize.tvFactor }

    var body: some View {
        GeometryReader { geo in
            let canvas = ConstellationLayout.canvas
            let scale = min(geo.size.width / canvas.width, geo.size.height / canvas.height)
            ZStack(alignment: .topLeading) {
                Color.black
                if let snapshot {
                    stage(snapshot)
                } else {
                    Text(L10n.text("Chargement des cours…"))
                        .tvFont(29)
                        .foregroundStyle(Palette.help)
                        .frame(width: canvas.width, height: canvas.height)
                }
                if panelOpen, let snapshot {
                    ConstellationPanel(snapshot: snapshot, filter: filter(in: snapshot), motion: motion)
                }
            }
            .frame(width: canvas.width, height: canvas.height, alignment: .topLeading)
            .scaleEffect(scale, anchor: .topLeading)
        }
        .ignoresSafeArea()
        .background(Color.black.ignoresSafeArea())
        .focusable(!panelOpen)
        .focused($focused)
        .defaultFocus($focused, true, priority: .userInitiated)
        .onAppear { focused = true }
        .onChange(of: panelOpen) { _, open in if !open { focused = true } }
        .onTapGesture { if !panelOpen { onOpenPanel() } }
        .onExitCommand(perform: onMenu)
        .onMoveCommand { direction in
            guard !panelOpen, let snapshot else { return }
            switch direction {
            case .left: changeSector(by: -1, in: snapshot)
            case .right: changeSector(by: 1, in: snapshot)
            case .up, .down: break
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityRotor(Text(L10n.text("Étoiles"))) {
            ForEach(rotorStars, id: \.symbol) { star in
                AccessibilityRotorEntry(Text(verbatim: star.name), id: star.symbol, in: rotor)
            }
        }
        .task(id: overrides) { await refreshLoop() }
    }

    /// Rotor « Étoiles » : les étoiles du secteur choisi, par capitalisation décroissante.
    private var rotorStars: [Star] {
        guard let snapshot else { return [] }
        return ConstellationModel.rows(snapshot.stars, filter: filter(in: snapshot))
    }

    private func filter(in snapshot: ConstellationSnapshot) -> StarSector? {
        let filters = ConstellationModel.filters(snapshot.stars)
        return filters.indices.contains(filterIndex) ? filters[filterIndex] : nil
    }

    private func changeSector(by step: Int, in snapshot: ConstellationSnapshot) {
        let filters = ConstellationModel.filters(snapshot.stars)
        filterIndex = ConstellationModel.move(filterIndex, by: step, count: filters.count)
        AccessibilityNotification.Announcement(ConstellationModel.filterTitle(filter(in: snapshot))).post()
    }

    @ViewBuilder
    private func stage(_ snapshot: ConstellationSnapshot) -> some View {
        let filter = filter(in: snapshot)
        let placement = ConstellationLayout.place(snapshot.stars, factor: factor)
        let labels = ConstellationLayout.labels(stars: snapshot.stars, placed: placement.stars, cells: placement.cells, filter: filter, factor: factor)
        let bySymbol = Dictionary(uniqueKeysWithValues: snapshot.stars.map { ($0.symbol, $0) })
        let fade = motion.reduceMotion ? nil : Animation.easeInOut(duration: 0.4)

        ConstellationHeader(snapshot: snapshot, filter: filter, now: now, forced: overrides.state)

        ForEach(placement.cells, id: \.sector) { cell in
            Text(verbatim: cell.title.text)
                .font(.system(size: cell.title.size, weight: .semibold))
                .multilineTextAlignment(.center)
                .lineLimit(cell.title.lines)
                .fixedSize()
                .foregroundStyle(filter == cell.sector ? Color.white : Palette.help)
                .opacity(filter == nil || filter == cell.sector ? 1 : 0.35)
                .position(x: cell.title.box.midX, y: cell.title.box.midY)
                .accessibilityHidden(true)
        }
        .animation(fade, value: filterIndex)

        ForEach(placement.stars, id: \.symbol) { spot in
            if let star = bySymbol[spot.symbol] {
                StarMark(star: star, radius: spot.radius, motion: motion)
                    .opacity(filter == nil || filter == star.sector ? 1 : 0.35)
                    .position(x: spot.x, y: spot.y)
                    .accessibilityElement()
                    .accessibilityLabel(Text(verbatim: ConstellationModel.spoken(star, day: snapshot.day)))
                    .accessibilityRotorEntry(id: star.symbol, in: rotor)
            }
        }
        .animation(fade, value: filterIndex)

        ForEach(labels, id: \.text) { label in
            Text(verbatim: label.text)
                .font(.system(size: label.size))
                .lineLimit(1)
                .fixedSize()
                .foregroundStyle(.white)
                .position(x: label.box.midX, y: label.box.midY)
                .accessibilityHidden(true)
        }

        ConstellationFooter(factor: factor)
    }

    private func refreshLoop() async {
        while !Task.isCancelled {
            await load()
            do { try await Task.sleep(for: ConstellationModel.refresh) } catch { return }
        }
    }

    private func load() async {
        let members = ConstellationModel.members
        if overrides.state == .unavailable {
            snapshot = ConstellationModel.snapshot(members: members, closes: [], caps: [:], now: now())
            return
        }
        let symbols = members.map(\.symbol)
        let closes: [DailyCloses]
        do {
            closes = try await source.dailyCloses(symbols: symbols)
        } catch {
            if Task.isCancelled { return }
            if snapshot == nil {
                snapshot = ConstellationModel.snapshot(members: members, closes: [], caps: [:], now: now())
            }
            return
        }
        let caps = await source.marketCaps(symbols: symbols)
        if Task.isCancelled { return }
        snapshot = ConstellationModel.snapshot(members: members, closes: closes, caps: caps, now: now())
    }
}

extension ConstellationView {
    /// Source réelle, ou données d’exemple et date fixe avec `-bourse-tv-sample 1` en DEBUG.
    static func feed(_ overrides: ShowOverrides = .current) -> (source: any ConstellationSource, now: @Sendable () -> Date) {
        #if DEBUG
        if overrides.sample {
            return (ConstellationSample(), { ConstellationSample.reference })
        }
        #endif
        return (MarketClient.shared, { Date() })
    }
}

/// Gris des étoiles à 0,00 % et sans valeur (`#9A9A9E` de la spec).
private let starGrey = Color(red: 154 / 255, green: 154 / 255, blue: 158 / 255)

/// Forme d’une étoile, dans l’en-tête comme dans le ciel.
struct StarGlyph: View {
    var shape: StarShape
    var radius: Double
    var color: Color

    var body: some View {
        switch shape {
        case .disc:
            Circle().fill(color).frame(width: radius * 2, height: radius * 2)
        case .ring:
            Circle().strokeBorder(color, lineWidth: max(3, radius * 0.28)).frame(width: radius * 2, height: radius * 2)
        case .dot:
            ZStack {
                Circle().strokeBorder(starGrey, lineWidth: 2).frame(width: radius * 2, height: radius * 2)
                Circle().fill(starGrey).frame(width: 6, height: 6)
            }
        case .missing:
            Circle().fill(starGrey).frame(width: 8, height: 8)
        }
    }

    static func color(_ tone: ChangeTone?) -> Color {
        switch tone {
        case .rise?: return Palette.up
        case .fall?: return Palette.down
        case .flat?, nil: return starGrey
        }
    }
}

private struct StarMark: View {
    var star: Star
    var radius: Double
    var motion: ShowMotion

    var body: some View {
        let color = StarGlyph.color(star.tone)
        let halo = motion.halo(radius: radius, change: star.changePercent)
        let drawn = star.shape == .missing ? 4 : radius
        ZStack {
            if let halo {
                Circle()
                    .fill(RadialGradient(colors: [color.opacity(halo.opacity), .clear], center: .center, startRadius: radius, endRadius: halo.radius))
                    .frame(width: halo.radius * 2, height: halo.radius * 2)
            }
            StarGlyph(shape: star.shape, radius: radius, color: color)
            if motion.outline > 0 {
                Circle()
                    .strokeBorder(Color.white, lineWidth: motion.outline)
                    .frame(width: (drawn + motion.outline) * 2, height: (drawn + motion.outline) * 2)
            }
        }
        .animation(motion.reduceMotion ? nil : .easeInOut(duration: 1.2), value: star.changePercent)
        .animation(motion.reduceMotion ? nil : .easeInOut(duration: 0.6), value: star.shape)
    }
}

private struct ConstellationHeader: View {
    var snapshot: ConstellationSnapshot
    var filter: StarSector?
    var now: @Sendable () -> Date
    var forced: ShowOverrides.State?

    var body: some View {
        let safe = ConstellationLayout.safe
        TimelineView(.periodic(from: .now, by: 30)) { _ in
            let current = now()
            let state = freshness(at: current)
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(L10n.text("La Constellation"))
                        .tvFont(29)
                        .foregroundStyle(Palette.help)
                    Text(verbatim: Presets.cac40.title)
                        .tvFont(56, weight: .semibold)
                    census
                    Text(verbatim: dateLine(freshness: state, now: current))
                        .tvFont(29)
                        .foregroundStyle(Palette.help)
                        .lineLimit(1)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: ConstellationModel.summary(snapshot, freshness: state, now: current)))
                .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 40)
                Text(verbatim: ConstellationModel.filterTitle(filter))
                    .tvFont(29, weight: .semibold)
                    .lineLimit(1)
            }
            .frame(width: safe.width, alignment: .topLeading)
            .offset(x: safe.x, y: safe.y)
        }
    }

    private var census: some View {
        let parts = ConstellationModel.censusParts(ConstellationModel.census(snapshot.stars))
        let shapes: [(StarShape, ChangeTone?)] = [(.disc, .rise), (.ring, .fall), (.dot, .flat), (.missing, nil)]
        return HStack(spacing: 12) {
            if snapshot.isUnavailable {
                Text(L10n.text("Indisponible"))
            } else {
                ForEach(Array(parts.enumerated()), id: \.offset) { index, part in
                    if index > 0 { Text(verbatim: "·").foregroundStyle(Palette.help) }
                    StarGlyph(shape: shapes[index].0, radius: 10, color: StarGlyph.color(shapes[index].1))
                    Text(verbatim: part)
                }
            }
        }
        .tvFont(29)
        .lineLimit(1)
    }

    private func freshness(at current: Date) -> DataFreshness {
        if forced == .late { return .late(since: snapshot.receivedAt ?? current.addingTimeInterval(-900)) }
        guard let received = snapshot.receivedAt else { return .current }
        return DataFreshness.make(receivedAt: received, now: current, interval: ConstellationModel.refresh)
    }

    private func dateLine(freshness: DataFreshness, now: Date) -> String {
        var line = snapshot.day.map(ConstellationModel.dateLine) ?? L10n.text("Indisponible")
        if let late = DataFreshness.lateText(freshness, now: now) { line += " · " + late }
        return line
    }
}

private struct ConstellationFooter: View {
    var factor: Double

    var body: some View {
        let safe = ConstellationLayout.safe
        let height = ConstellationLayout.footerHeight(factor: factor)
        ShowFooter(
            legend: [L10n.text("Taille\u{00A0}: capitalisation"), L10n.text("Éclat\u{00A0}: variation à la clôture")].joined(separator: " · "),
            hints: [L10n.text("Gauche et droite\u{00A0}: secteur"), L10n.text("Clic\u{00A0}: valeurs exactes")].joined(separator: " · ")
        )
        .frame(width: safe.width, height: height, alignment: .bottomLeading)
        .offset(x: safe.x, y: safe.maxY - height)
    }
}

/// Panneau « Valeurs exactes » : une ligne par valeur, triées par capitalisation.
private struct ConstellationPanel: View {
    var snapshot: ConstellationSnapshot
    var filter: StarSector?
    var motion: ShowMotion

    @FocusState private var focusedRow: String?

    var body: some View {
        let safe = ConstellationLayout.safe
        let rows = ConstellationModel.rows(snapshot.stars, filter: filter)
        VStack(alignment: .leading, spacing: 16) {
            Text(L10n.text("Valeurs exactes"))
                .tvFont(40, weight: .semibold)
            Text(verbatim: [ConstellationModel.filterTitle(filter), snapshot.day.map(ConstellationModel.dateLine) ?? L10n.text("Indisponible")].joined(separator: " · "))
                .tvFont(29)
                .foregroundStyle(Palette.help)
            HStack(spacing: 24) {
                Spacer()
                Text(L10n.text("Variation")).frame(width: 220, alignment: .trailing)
                Text(L10n.text("Cours de clôture")).frame(width: 300, alignment: .trailing)
                Text(L10n.text("Capitalisation")).frame(width: 400, alignment: .trailing)
            }
            .tvFont(23)
            .foregroundStyle(Palette.help)
            .accessibilityHidden(true)
            ScrollView {
                LazyVStack(spacing: 4) {
                    ForEach(rows, id: \.symbol) { star in
                        row(star)
                            .focusable()
                            .focused($focusedRow, equals: star.symbol)
                    }
                }
            }
            .accessibilityChartDescriptor(ConstellationChart(stars: rows, title: L10n.text("Valeurs exactes")))
        }
        .padding(.horizontal, safe.x)
        .padding(.vertical, safe.y)
        .frame(width: ConstellationLayout.canvas.width, height: ConstellationLayout.canvas.height, alignment: .topLeading)
        .background(Color.black.opacity(motion.panelOpacity))
        .onAppear { focusedRow = rows.first?.symbol }
    }

    private func row(_ star: Star) -> some View {
        let missing = L10n.text("Indisponible")
        return HStack(spacing: 24) {
            StarGlyph(shape: star.shape, radius: 12, color: StarGlyph.color(star.tone))
                .frame(width: 28)
            Text(verbatim: star.name)
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(verbatim: star.changePercent.map(MarketFormat.percent) ?? missing)
                .frame(width: 220, alignment: .trailing)
            Text(verbatim: star.close.map { MarketFormat.price($0, currency: "EUR", instrument: .equity, decimals: 2) } ?? missing)
                .frame(width: 300, alignment: .trailing)
            Text(verbatim: ConstellationModel.capText(star))
                .lineLimit(2)
                .multilineTextAlignment(.trailing)
                .frame(width: 400, alignment: .trailing)
        }
        .tvFont(23)
        .monospacedDigit()
        .padding(.vertical, 6)
        .padding(.horizontal, 12)
        .focusPlate()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: [
            ConstellationModel.spoken(star, day: snapshot.day),
            star.close.map { MarketFormat.price($0, currency: "EUR", instrument: .equity, decimals: 2) },
            star.marketCap == nil ? nil : ConstellationModel.capText(star),
        ].compactMap { $0 }.joined(separator: " ")))
    }
}

/// Description du panneau pour VoiceOver : axe des x, les valeurs ; axe des y, la variation en %.
private struct ConstellationChart: AXChartDescriptorRepresentable {
    var stars: [Star]
    var title: String

    func makeChartDescriptor() -> AXChartDescriptor {
        let known = stars.filter { $0.changePercent != nil }
        let values = known.compactMap(\.changePercent)
        let low = min(values.min() ?? 0, 0)
        let high = max(values.max() ?? 0, 0)
        let xAxis = AXCategoricalDataAxisDescriptor(title: L10n.text("Valeurs"), categoryOrder: known.map(\.name))
        let yAxis = AXNumericDataAxisDescriptor(title: L10n.text("Variation"), range: low...max(high, low + 0.01), gridlinePositions: []) { MarketFormat.percent($0) }
        let series = AXDataSeriesDescriptor(
            name: L10n.text("Variation"),
            isContinuous: false,
            dataPoints: known.compactMap { star in star.changePercent.map { AXDataPoint(x: star.name, y: $0) } }
        )
        return AXChartDescriptor(title: title, summary: nil, xAxis: xAxis, yAxis: yAxis, additionalAxes: [], series: [series])
    }
}
