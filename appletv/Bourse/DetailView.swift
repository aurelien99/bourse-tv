import SwiftUI

struct DetailView: View {
    var symbol: String
    var quote: Quote?
    var loading: Bool
    var offline: Bool
    var onHome: () -> Void
    var onActivity: () -> Void

    @State private var range: RangeKey = .d1
    @State private var series: ChartSeries?
    @State private var chartFailed = false
    @State private var scrub: Int?
    @FocusState private var focus: DetailFocus?

    private var points: [QuotePoint] {
        if let candles = series?.candles, candles.count >= 2 {
            return candles.map { QuotePoint(time: $0.time, close: $0.close) }
        }
        if let points = series?.points, points.count >= 2 { return points }
        if range == .d1, let quote, quote.sparkline.count >= 2 {
            return zip(quote.sparkTimes, quote.sparkline).map { QuotePoint(time: $0.0, close: $0.1) }
        }
        return []
    }

    private var change: (value: Double, percent: Double) {
        let closes = points.map(\.close)
        if range != .d1, let first = closes.first, let last = closes.last, first != 0 {
            return (last - first, ((last - first) / first) * 100)
        }
        return (quote?.change ?? 0, quote?.changePercent ?? 0)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            DetailHeading(
                symbol: symbol,
                quote: quote,
                loading: loading,
                offline: offline,
                phrase: range.phrase,
                percent: change.percent,
                focus: $focus,
                onHome: { onActivity(); onHome() }
            )
            DetailChart(
                points: points,
                positive: change.value >= 0,
                baseline: range == .d1 ? quote?.previousClose : nil,
                axis: range.axis,
                scrub: focus == .chart ? scrub : nil,
                failed: chartFailed,
                loading: series == nil
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .focusable()
            .focused($focus, equals: .chart)
            .onMoveCommand { direction in
                guard focus == .chart else { return }
                onActivity()
                switch direction {
                case .left: nudge(-1)
                case .right: nudge(1)
                case .up: focus = .home
                case .down: focus = .range(range)
                }
            }
            DetailPeriods(range: range, focus: $focus) { key in
                onActivity()
                range = key
                scrub = nil
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color.black.ignoresSafeArea())
        .safeAreaInset(edge: .bottom, spacing: 12) {
            Text("Gauche et droite déplacent le curseur  ·  Menu revient à l’accueil")
                .tvFont(23)
                .foregroundStyle(Palette.help)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.bottom, 8)
        }
        .onAppear { focus = .chart }
        .onExitCommand { onActivity(); onHome() }
        .onChange(of: focus) { _, _ in onActivity() }
        .task(id: "\(symbol)|\(range.rawValue)") {
            await loadChart()
        }
    }

    private func loadChart() async {
        let requested = range
        if series?.range != requested {
            series = nil
            chartFailed = false
        }
        do {
            let loaded = try await MarketClient.shared.chart(symbol: symbol, range: requested)
            if Task.isCancelled { return }
            series = loaded
            chartFailed = false
        } catch is CancellationError {
            return
        } catch {
            if Task.isCancelled { return }
            if series?.range != requested {
                series = nil
                chartFailed = true
            }
        }
    }

    private func nudge(_ delta: Int) {
        let last = points.count - 1
        guard last > 0 else { return }
        let step = max(1, last / 36)
        let start = scrub ?? last
        scrub = min(last, max(0, start + delta * step))
    }
}

private struct DetailHeading: View {
    var symbol: String
    var quote: Quote?
    var loading: Bool
    var offline: Bool
    var phrase: String
    var percent: Double
    var focus: FocusState<DetailFocus?>.Binding
    var onHome: () -> Void

    var body: some View {
        HStack(alignment: .bottom, spacing: 24) {
            Button(action: onHome) {
                TVActionLabel(title: "Accueil", systemImage: "house.fill")
            }
            .buttonStyle(.bordered)
            .focused(focus, equals: .home)
            .accessibilityLabel(Text("Accueil"))
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .firstTextBaseline, spacing: 18) {
                    Text(quote?.symbol ?? symbol)
                        .tvFont(64, weight: .semibold)
                        .lineLimit(1)
                    Text(DisplayName.visible(symbol: symbol, fetched: quote?.name, loading: loading && quote == nil))
                        .tvFont(32)
                        .foregroundStyle(.white.opacity(0.82))
                        .lineLimit(1)
                }
                Text(QuoteCaption.line(quote: quote, loading: loading && quote == nil, offline: offline))
                    .tvFont(23)
                    .foregroundStyle(Palette.help)
                    .lineLimit(1)
            }
            Spacer(minLength: 16)
            VStack(alignment: .trailing, spacing: 10) {
                if let quote {
                    Text(MarketFormat.price(quote.price, currency: quote.currency, instrument: quote.instrument, decimals: quote.decimals))
                        .tvFont(64, weight: .medium)
                        .monospacedDigit()
                        .lineLimit(1)
                        .truncationMode(.tail)
                    HStack(spacing: 12) {
                        PercentPill(value: percent)
                        Text(phrase)
                            .tvFont(24)
                            .foregroundStyle(Palette.help)
                            .lineLimit(1)
                    }
                } else {
                    Text(loading ? "Chargement…" : "Indisponible")
                        .tvFont(40, weight: .medium)
                }
            }
        }
    }
}

private struct DetailChart: View {
    var points: [QuotePoint]
    var positive: Bool
    var baseline: Double?
    var axis: AxisMode
    var scrub: Int?
    var failed: Bool
    var loading: Bool

    var body: some View {
        Group {
            if points.count >= 2 {
                MarketChartView(
                    points: points,
                    volumes: [],
                    positive: positive,
                    scrubbing: scrub != nil,
                    baseline: baseline,
                    axis: axis,
                    scrub: scrub
                )
            } else {
                Text(failed || !loading ? L10n.text("Graphique indisponible.") : L10n.text("Tracé du graphique…"))
                    .tvFont(32)
                    .foregroundStyle(Palette.help)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }
}

private struct DetailPeriods: View {
    var range: RangeKey
    var focus: FocusState<DetailFocus?>.Binding
    var onSelect: (RangeKey) -> Void

    var body: some View {
        HStack(spacing: 12) {
            ForEach(RangeKey.offered) { key in
                Button {
                    onSelect(key)
                } label: {
                    Text(key.short)
                        .tvFont(26, weight: .semibold)
                }
                .emphasisStyle(key == range)
                .focused(focus, equals: .range(key))
            }
            Spacer(minLength: 0)
        }
    }
}

private enum DetailFocus: Hashable {
    case home
    case chart
    case range(RangeKey)
}
