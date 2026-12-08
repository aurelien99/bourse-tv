import SwiftUI

struct GalleryView: View {
    var current: SleepMode?
    var onSelect: (SleepMode) -> Void
    var onClose: () -> Void
    /// Menu. Distinct du bouton Accueil, pour qu’un même appui ne sorte pas deux fois.
    var onMenu: () -> Void
    var onActivity: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 28) {
            HStack {
                Button { onActivity(); onClose() } label: {
                    TVActionLabel(title: "Accueil", systemImage: "house.fill")
                }
                .buttonStyle(.bordered)
                .accessibilityLabel(Text("Accueil"))
                Spacer()
            }
            Text("Spectacles")
                .tvFont(64, weight: .semibold)
            Text("Le même portefeuille, autrement. Menu revient à l’accueil.")
                .tvFont(28)
                .foregroundStyle(.white.opacity(0.55))
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 420), spacing: 28)], spacing: 28) {
                    ForEach(GalleryEntry.order, id: \.self) { mode in
                        tile(mode)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color.black.ignoresSafeArea())
        .onExitCommand { onActivity(); onMenu() }
    }

    private func tile(_ mode: SleepMode) -> some View {
        Button {
            onActivity()
            onSelect(mode)
        } label: {
            VStack(alignment: .leading, spacing: 12) {
                Text(mode.title)
                    .tvFont(36, weight: .semibold)
                Text(mode.blurb)
                    .tvFont(24)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.leading)
                if mode == current {
                    Text("Dernier spectacle")
                        .tvFont(23, weight: .medium)
                        .foregroundStyle(Palette.mark)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 150, alignment: .topLeading)
            .padding(18)
        }
        .buttonStyle(.card)
    }
}

struct SleepView: View {
    var mode: SleepMode
    var quotes: [Quote]
    var libraryEmpty: Bool = false
    var loading: Bool = false
    var offline: Bool = false
    /// Aléatoire seulement : appelé à la fin d’un tour des 8 spectacles.
    var onCycleEnd: (() -> Void)?
    var onExit: () -> Void

    @State private var index = 0
    @State private var concrete: ConcreteMode
    @State private var paused = false
    @State private var mark: PlaybackMark?
    @FocusState private var focused: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(mode: SleepMode, quotes: [Quote], libraryEmpty: Bool = false, loading: Bool = false, offline: Bool = false, onCycleEnd: (() -> Void)? = nil, onExit: @escaping () -> Void) {
        self.mode = mode
        self.quotes = quotes
        self.libraryEmpty = libraryEmpty
        self.loading = loading
        self.offline = offline
        self.onCycleEnd = onCycleEnd
        self.onExit = onExit
        _concrete = State(initialValue: mode.concrete ?? .horizon)
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            Group {
                if let quote = quotes.isEmpty ? nil : quotes[index % quotes.count] {
                    stage(quote)
                        .id(showsAll ? concrete.rawValue : "\(concrete.rawValue)-\(quote.symbol)")
                        .transition(.opacity)
                } else {
                    Text(libraryEmpty ? L10n.text("Aucun favori") : L10n.text("Cours indisponibles"))
                        .tvFont(48, weight: .medium)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            if let mark {
                Image(systemName: mark.symbolName)
                    .font(.system(size: 28, weight: .semibold))
                    .foregroundStyle(Color.white.opacity(0.82))
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                    .padding(.top, 12)
                    .padding(.trailing, 12)
                    .accessibilityHidden(true)
                    .transition(reduceMotion ? .identity : .opacity)
            }
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: mark)
        .safeAreaInset(edge: .bottom, spacing: 16) {
            if let stamped {
                Text(QuoteCaption.line(quote: stamped, loading: loading && quotes.isEmpty, offline: offline))
                    .tvFont(23)
                    .foregroundStyle(Color(white: 0.8))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.bottom, 8)
            }
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.7), value: index)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.7), value: concrete)
        .focusable()
        .focused($focused)
        .defaultFocus($focused, true, priority: .userInitiated)
        .onTapGesture(perform: onExit)
        .onExitCommand(perform: onExit)
        .onMoveCommand { direction in
            guard stepsQuotes else { return }
            switch direction {
            case .left: step(-1)
            case .right: step(1)
            case .up, .down: break
            }
        }
        .onPlayPauseCommand(perform: togglePlayback)
        .accessibilityHint(stepsQuotes ? Text(paused ? L10n.text("En pause") : L10n.text("Lecture")) : Text(verbatim: ""))
        .onAppear { focused = true }
        .onChange(of: index) { _, _ in holdFocus() }
        .onChange(of: concrete) { _, _ in holdFocus() }
        .onChange(of: quotes.count) { _, _ in holdFocus() }
        .task(id: mark) {
            guard let mark else { return }
            do { try await Task.sleep(for: .seconds(mark.seconds)) } catch { return }
            self.mark = nil
        }
        .task(id: "\(mode.rawValue)|\(concrete.rawValue)|\(paused)|\(index)|\(quotes.count)") {
            guard !paused, !quotes.isEmpty else { return }
            do { try await Task.sleep(for: .seconds(showsAll ? 16 : 8)) } catch { return }
            guard !Task.isCancelled, !quotes.isEmpty else { return }
            index = (index + 1) % quotes.count
            if mode == .shuffle {
                if concrete.endsCycle, let onCycleEnd {
                    onCycleEnd()
                } else {
                    concrete = concrete.next
                }
            }
        }
    }

    private func holdFocus() {
        if !focused { focused = true }
    }

    private func step(_ delta: Int) {
        guard stepsQuotes, !quotes.isEmpty else { return }
        index = (index + delta + quotes.count) % quotes.count
    }

    private func togglePlayback() {
        guard stepsQuotes else { return }
        paused.toggle()
        mark = paused ? .pause : .play
        let announcement = paused ? L10n.text("Pause") : L10n.text("Lecture")
        AccessibilityNotification.Announcement(announcement).post()
    }

    private enum PlaybackMark: Equatable {
        case pause
        case play

        var symbolName: String {
            switch self {
            case .pause: return "pause.fill"
            case .play: return "play.fill"
            }
        }

        var seconds: Double {
            switch self {
            case .pause: return 4
            case .play: return 3
            }
        }
    }

    private var stamped: Quote? {
        guard !quotes.isEmpty else { return nil }
        switch concrete {
        case .horizon, .projector, .slideshow, .candles:
            return quotes[index % quotes.count]
        case .mosaic, .ribbon, .orbit, .balance:
            return quotes.max { $0.receivedAt < $1.receivedAt }
        }
    }

    private var showsAll: Bool { !stepsQuotes }

    /// Horizon, Projecteur, Diaporama et Bougies montrent une valeur à la fois.
    private var stepsQuotes: Bool {
        switch concrete {
        case .horizon, .projector, .slideshow, .candles:
            return true
        case .mosaic, .ribbon, .orbit, .balance:
            return false
        }
    }

    @ViewBuilder
    private func stage(_ quote: Quote) -> some View {
        switch concrete {
        case .horizon: HorizonSleep(quote: quote)
        case .projector: ProjectorSleep(quote: quote)
        case .slideshow: SlideshowSleep(quote: quote)
        case .mosaic: MosaicSleep(quotes: quotes)
        case .ribbon: RibbonSleep(quotes: quotes)
        case .candles: CandleSleep(quote: quote)
        case .orbit: OrbitSleep(quotes: quotes)
        case .balance: BalanceSleep(quotes: quotes)
        }
    }
}

private struct HorizonSleep: View {
    var quote: Quote

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            RadialGradient(colors: [(quote.change >= 0 ? Palette.up : Palette.down).opacity(0.45), .clear], center: .bottom, startRadius: 40, endRadius: 900)
                .ignoresSafeArea()
            VStack(alignment: .leading, spacing: 16) {
                Text(quote.name)
                    .tvFont(44)
                Text(quote.symbol)
                    .tvFont(24)
                    .foregroundStyle(Palette.help)
                Text(MarketFormat.price(quote.price, currency: quote.currency, instrument: quote.instrument, decimals: quote.decimals))
                    .tvFont(96, weight: .medium)
                    .monospacedDigit()
                    .lineLimit(1)
                    .truncationMode(.tail)
                HStack(spacing: 24) {
                    Text(MarketFormat.signed(quote.change, decimals: quote.decimals))
                    Text(MarketFormat.percent(quote.changePercent))
                }
                .tvFont(40)
                .foregroundStyle(quote.change >= 0 ? Palette.up : Palette.down)
                .monospacedDigit()
                MarketChartView(
                    points: zip(quote.sparkTimes, quote.sparkline).map { QuotePoint(time: $0.0, close: $0.1) },
                    volumes: [],
                    positive: quote.change >= 0,
                    scrubbing: false,
                    baseline: quote.previousClose,
                    axis: .intraday,
                    scrub: nil
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }
}

private struct ProjectorSleep: View {
    var quote: Quote

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 20) {
                Text(quote.symbol)
                    .tvFont(36)
                    .foregroundStyle(.white.opacity(0.55))
                Text(MarketFormat.price(quote.price, currency: quote.currency, instrument: quote.instrument, decimals: quote.decimals))
                    .tvFont(150, weight: .medium)
                    .monospacedDigit()
                    .lineLimit(1)
                    .truncationMode(.tail)
                PercentPill(value: quote.changePercent, textSize: 36)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

private struct SlideshowSleep: View {
    var quote: Quote

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(alignment: .leading, spacing: 24) {
                Text(quote.name)
                    .tvFont(64, weight: .semibold)
                Text(MarketFormat.price(quote.price, currency: quote.currency, instrument: quote.instrument, decimals: quote.decimals))
                    .tvFont(84, weight: .medium)
                    .monospacedDigit()
                    .lineLimit(1)
                    .truncationMode(.tail)
                PercentPill(value: quote.changePercent, textSize: 32)
                Sparkline(
                    values: quote.sparkline,
                    positive: quote.change >= 0,
                    baseline: quote.previousClose,
                    baselineLabel: MarketFormat.precise(quote.previousClose)
                )
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

private struct MosaicSleep: View {
    var quotes: [Quote]

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 360), spacing: 24)], spacing: 24) {
                ForEach(quotes) { quote in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(quote.symbol)
                            .tvFont(28, weight: .semibold)
                        Text(MarketFormat.price(quote.price, currency: quote.currency, instrument: quote.instrument, decimals: quote.decimals))
                            .tvFont(36, weight: .medium)
                            .monospacedDigit()
                            .lineLimit(1)
                            .truncationMode(.tail)
                        PercentPill(value: quote.changePercent, textSize: 23)
                        Sparkline(
                            values: quote.sparkline,
                            positive: quote.change >= 0,
                            baseline: quote.previousClose,
                            baselineLabel: MarketFormat.precise(quote.previousClose)
                        )
                            .frame(height: 100)
                            .frame(maxWidth: .infinity)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }
}

private struct RibbonWidthKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

private struct RibbonViewportKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

private struct RibbonSleep: View {
    var quotes: [Quote]
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var unitWidth: CGFloat = 0
    @State private var viewport: CGFloat = 0
    @State private var page = 0
    @State private var started = Date()

    private let spacing: CGFloat = 48
    private let speed: CGFloat = 70

    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width
            Group {
                if reduceMotion {
                    RibbonPage(quotes: pageQuotes(in: width), spacing: spacing)
                } else {
                    RibbonMarquee(
                        quotes: quotes,
                        spacing: spacing,
                        unitWidth: unitWidth,
                        viewport: width,
                        started: started,
                        speed: speed
                    )
                }
            }
            .preference(key: RibbonViewportKey.self, value: width)
        }
        .background {
            RibbonLane(quotes: quotes, spacing: spacing)
                .fixedSize(horizontal: true, vertical: false)
                .background {
                    GeometryReader { proxy in
                        Color.clear.preference(key: RibbonWidthKey.self, value: proxy.size.width)
                    }
                }
                .opacity(0)
                .accessibilityHidden(true)
                .allowsHitTesting(false)
        }
        .onPreferenceChange(RibbonWidthKey.self) { width in
            guard abs(width - unitWidth) > 1 else { return }
            unitWidth = width
        }
        .onPreferenceChange(RibbonViewportKey.self) { viewport = $0 }
        .clipped()
        .background(Color.black.ignoresSafeArea())
        .ignoresSafeArea()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(quotes.map { "\($0.name), \(MarketFormat.percent($0.dayChangePercent))" }.joined(separator: ". "))
        .task(id: "\(reduceMotion)-\(quotes.count)-\(Int(unitWidth))-\(Int(viewport))") {
            guard reduceMotion, viewport > 1 else { return }
            page = 0
            while !Task.isCancelled {
                do { try await Task.sleep(for: .seconds(8)) } catch { return }
                let count = max(pageCount(in: viewport), 1)
                page = (page + 1) % count
            }
        }
    }

    private func itemsPerPage(in width: CGFloat) -> Int {
        let item = unitWidth > 1 ? unitWidth / CGFloat(max(quotes.count, 1)) : 520
        return max(1, Int((width + spacing) / max(item + spacing, 1)))
    }

    private func pageCount(in width: CGFloat) -> Int {
        let perPage = itemsPerPage(in: width)
        return max(1, Int(ceil(Double(quotes.count) / Double(perPage))))
    }

    private func pageQuotes(in width: CGFloat) -> [Quote] {
        let perPage = itemsPerPage(in: width)
        let pages = pageCount(in: width)
        let current = ((page % pages) + pages) % pages
        let start = current * perPage
        return Array(quotes.dropFirst(start).prefix(perPage))
    }
}

private struct RibbonPage: View {
    var quotes: [Quote]
    var spacing: CGFloat

    var body: some View {
        HStack(spacing: spacing) {
            ForEach(quotes) { quote in
                RibbonItem(quote: quote)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}

private struct RibbonMarquee: View {
    var quotes: [Quote]
    var spacing: CGFloat
    var unitWidth: CGFloat
    var viewport: CGFloat
    var started: Date
    var speed: CGFloat

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1.0 / 30.0)) { context in
            let period = RibbonTrack.period(unitWidth: Double(unitWidth), spacing: Double(spacing))
            let copies = RibbonTrack.copies(viewport: Double(viewport), period: period)
            let elapsed = context.date.timeIntervalSince(started)
            let offset = CGFloat(RibbonTrack.offset(elapsed: elapsed, speed: Double(speed), period: period))
            Color.clear
                .overlay(alignment: .leading) {
                    HStack(spacing: spacing) {
                        ForEach(0..<copies, id: \.self) { copy in
                            RibbonLane(quotes: quotes, spacing: spacing)
                                .background {
                                    if copy == 0 {
                                        GeometryReader { proxy in
                                            Color.clear.preference(key: RibbonWidthKey.self, value: proxy.size.width)
                                        }
                                    }
                                }
                        }
                    }
                    .fixedSize(horizontal: true, vertical: false)
                    .offset(x: -offset)
                    .animation(nil, value: offset)
                }
                .clipped()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}

private struct RibbonLane: View {
    var quotes: [Quote]
    var spacing: CGFloat

    var body: some View {
        HStack(spacing: spacing) {
            ForEach(quotes) { quote in
                RibbonItem(quote: quote)
            }
        }
    }
}

private struct CandleSleep: View {
    var quote: Quote
    @State private var candles: [Candle] = []

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(alignment: .leading, spacing: 20) {
                HStack {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(quote.symbol)
                            .tvFont(48, weight: .semibold)
                        Text(quote.name)
                            .tvFont(28)
                            .foregroundStyle(.white.opacity(0.6))
                    }
                    Spacer()
                    PercentPill(value: quote.changePercent, textSize: 32)
                }
                CandleCanvas(candles: candles, previousClose: quote.previousClose, closeLabel: MarketFormat.precise(quote.previousClose))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .ignoresSafeArea(edges: .horizontal)
            }
        }
        .task(id: quote.symbol) {
            do {
                let series = try await MarketClient.shared.chart(symbol: quote.symbol, range: .mo6)
                if Task.isCancelled { return }
                candles = series.candles
            } catch is CancellationError {
                return
            } catch {
                if Task.isCancelled { return }
                candles = []
            }
        }
    }
}

private struct CandleCanvas: View {
    var candles: [Candle]
    var previousClose: Double
    var closeLabel: String

    var body: some View {
        GeometryReader { geo in
            Canvas { context, size in
                drawCandles(context: context, size: size)
            }
            if candles.count >= 2 {
                let y = candleY(previousClose, in: geo.size)
                Text(closeLabel)
                    .tvFont(23)
                    .foregroundStyle(Color(white: 0.92))
                    .position(x: geo.size.width - 78, y: min(max(y - 18, 16), geo.size.height - 16))
            }
        }
    }

    private func drawCandles(context: GraphicsContext, size: CGSize) {
        guard candles.count >= 2 else { return }
        let lows = candles.map(\.low) + [previousClose]
        let highs = candles.map(\.high) + [previousClose]
        let low = lows.min() ?? 0
        let high = highs.max() ?? 1
        let span = max(high - low, 0.0001)
        let slot = size.width / CGFloat(candles.count)
        let bodyWidth = max(2, slot * 0.62)
        func y(_ value: Double) -> CGFloat { (1 - CGFloat((value - low) / span)) * (size.height - 8) + 4 }
        let baseY = y(previousClose)
        var base = Path()
        base.move(to: CGPoint(x: 0, y: baseY))
        base.addLine(to: CGPoint(x: max(0, size.width - 150), y: baseY))
        context.stroke(base, with: .color(.white.opacity(0.85)), style: StrokeStyle(lineWidth: 2.5, dash: [12, 8]))
        for (index, candle) in candles.enumerated() {
            let x = slot * CGFloat(index) + slot / 2
            var wick = Path()
            wick.move(to: CGPoint(x: x, y: y(candle.high)))
            wick.addLine(to: CGPoint(x: x, y: y(candle.low)))
            let rising = candle.close >= candle.open
            let color: Color = rising ? Palette.up : Palette.down
            context.stroke(wick, with: .color(color), lineWidth: 1.5)
            let top = y(max(candle.open, candle.close))
            let bottom = y(min(candle.open, candle.close))
            let rect = CGRect(x: x - bodyWidth / 2, y: top, width: bodyWidth, height: max(2, bottom - top))
            context.fill(Path(rect), with: .color(color))
        }
    }

    private func candleY(_ value: Double, in size: CGSize) -> CGFloat {
        let lows = candles.map(\.low) + [previousClose]
        let highs = candles.map(\.high) + [previousClose]
        let low = lows.min() ?? 0
        let high = highs.max() ?? 1
        let span = max(high - low, 0.0001)
        return (1 - CGFloat((value - low) / span)) * (size.height - 8) + 4
    }
}

private struct RibbonItem: View {
    var quote: Quote

    private var variation: Double { quote.dayChangePercent }

    var body: some View {
        HStack(spacing: 18) {
            VStack(alignment: .leading, spacing: 6) {
                Text(quote.symbol)
                    .tvFont(36, weight: .semibold)
                    .lineLimit(1)
                Text(MarketFormat.price(quote.price, currency: quote.currency, instrument: quote.instrument, decimals: quote.decimals))
                    .tvFont(32, weight: .medium)
                    .monospacedDigit()
                    .lineLimit(1)
                    .truncationMode(.tail)
                Text(MarketFormat.percent(variation))
                    .tvFont(28, weight: .semibold)
                    .monospacedDigit()
                    .foregroundStyle(variation > 0 ? Palette.up : (variation < 0 ? Palette.down : Color.white))
                    .lineLimit(1)
            }
            Sparkline(values: quote.sparkline, positive: variation >= 0, baseline: quote.previousClose)
                .frame(width: 220, height: 84)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(quote.name), \(MarketFormat.percent(variation))")
    }
}

private struct BalanceSleep: View {
    var quotes: [Quote]

    var body: some View {
        let declines = BalanceScale.declines(quotes)
        let advances = BalanceScale.advances(quotes)
        let flats = BalanceScale.flats(quotes)
        VStack(spacing: 18) {
            Text("0\u{00A0}%")
                .tvFont(23, weight: .medium)
                .foregroundStyle(Color(white: 0.9))
                .frame(maxWidth: .infinity)
                .accessibilityHidden(true)
            GeometryReader { geo in
                ZStack {
                    Rectangle()
                        .fill(Color.white.opacity(0.45))
                        .frame(width: 3)
                        .accessibilityHidden(true)
                    HStack(spacing: 0) {
                        BalanceSide(quotes: declines, height: geo.size.height, onRight: false)
                            .padding(.trailing, 20)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .trailing)
                        BalanceSide(quotes: advances, height: geo.size.height, onRight: true)
                            .padding(.leading, 20)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                    }
                }
            }
            if !flats.isEmpty {
                BalanceFlatLine(quotes: flats)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

private struct BalanceSide: View {
    var quotes: [Quote]
    var height: CGFloat
    var onRight: Bool

    var body: some View {
        let plan = BalanceScale.plan(count: quotes.count, height: height)
        let columns = BalanceScale.columns(quotes, count: plan.columns)
        HStack(alignment: .top, spacing: 18) {
            ForEach(Array(columns.enumerated()), id: \.offset) { _, column in
                VStack(alignment: onRight ? .leading : .trailing, spacing: 8) {
                    ForEach(column) { quote in
                        BalanceLabel(quote: quote, font: plan.font, onRight: onRight)
                    }
                    Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: onRight ? .topLeading : .topTrailing)
            }
        }
        .padding(.horizontal, 12)
    }
}

private struct BalanceFlatLine: View {
    var quotes: [Quote]

    var body: some View {
        HStack(spacing: 28) {
            ForEach(quotes) { quote in
                BalanceLabel(quote: quote, font: 23, onRight: false)
            }
        }
        .frame(maxWidth: .infinity, alignment: .center)
    }
}

private struct BalanceLabel: View {
    var quote: Quote
    var font: CGFloat
    var onRight: Bool

    var body: some View {
        let percent = quote.dayChangePercent
        let fields = BalanceRowOrder.fields(percentTowardAxis: onRight)
        HStack(spacing: 18) {
            ForEach(Array(fields.enumerated()), id: \.offset) { _, field in
                fieldView(field, percent: percent)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(quote.name), \(BalanceRowOrder.priceText(quote)), \(MarketFormat.percent(percent))")
    }

    @ViewBuilder
    private func fieldView(_ field: BalanceField, percent: Double) -> some View {
        switch field {
        case .name:
            Text(quote.name)
                .tvFont(font, weight: .semibold)
                .foregroundStyle(.white)
                .lineLimit(1)
                .truncationMode(.tail)
                .frame(maxWidth: .infinity, alignment: onRight ? .leading : .trailing)
        case .price:
            Text(BalanceRowOrder.priceText(quote))
                .tvFont(font, weight: .medium)
                .monospacedDigit()
                .foregroundStyle(quote.price.isFinite ? Color.white.opacity(0.88) : Palette.help)
                .lineLimit(1)
                .truncationMode(.tail)
                .layoutPriority(1)
        case .percent:
            Text(MarketFormat.percent(percent))
                .tvFont(font, weight: .semibold)
                .monospacedDigit()
                .foregroundStyle(percent > 0 ? Palette.up : (percent < 0 ? Palette.down : Color.white))
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
                .layoutPriority(2)
        }
    }
}

private struct OrbitSleep: View {
    var quotes: [Quote]
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1.0 / 30.0)) { context in
            let time = reduceMotion ? 0 : context.date.timeIntervalSinceReferenceDate / 18
            ZStack {
                ForEach(Array(quotes.enumerated()), id: \.element.id) { index, quote in
                    let angle = time + Double(index) / Double(max(quotes.count, 1)) * Double.pi * 2
                    VStack(spacing: 8) {
                        Text(quote.symbol)
                            .tvFont(28, weight: .semibold)
                        PercentPill(value: quote.changePercent, textSize: 23)
                    }
                    .offset(x: cos(angle) * 620, y: sin(angle) * 280)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(Color.black.ignoresSafeArea())
        .ignoresSafeArea()
    }
}
