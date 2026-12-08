import SwiftUI

struct MarketChartView: View {
    var points: [QuotePoint]
    var volumes: [Double?]
    var positive: Bool
    var scrubbing: Bool
    var baseline: Double?
    var axis: AxisMode
    var scrub: Int?

    private var color: Color { scrubbing ? Palette.scrub : (positive ? Palette.up : Palette.down) }
    private let gutter: CGFloat = 120
    private let axisHeight: CGFloat = 48

    var body: some View {
        chart.accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("Graphique"))
    }

    private var chart: some View {
        GeometryReader { geo in
            let plot = plotSize(in: geo.size)
            let scale = ChartScale.make(closes: closes, baseline: baseline)
            let hasVolume = volumes.contains { ($0 ?? 0) > 0 }
            VStack(spacing: 8) {
                ZStack(alignment: .topLeading) {
                    Canvas { context, size in
                        guard let scale else { return }
                        draw(context: context, size: size, scale: scale)
                    }
                    .frame(width: plot.width, height: plot.height)
                    if let scale, let mark = scrubMark(in: plot, scale: scale) {
                        Text("\(MarketFormat.scrub(mark.time, mode: axis))  \(MarketFormat.precise(mark.close))")
                            .tvFont(23, weight: .medium)
                            .monospacedDigit()
                            .foregroundStyle(Palette.scrub)
                            .position(x: min(max(mark.x, 110), plot.width - 110), y: 18)
                        Circle()
                            .fill(Palette.scrub)
                            .frame(width: 14, height: 14)
                            .position(x: mark.x, y: mark.y)
                    }
                    if let scale {
                        ForEach(Array(scale.ticks.enumerated()), id: \.offset) { _, tick in
                            Text(MarketFormat.tick(tick))
                                .tvFont(23)
                                .foregroundStyle(Color(white: 0.8))
                                .monospacedDigit()
                                .position(
                                    x: plot.width + gutter / 2,
                                    y: y(tick, scale: scale, height: plot.height, hasVolume: hasVolume)
                                )
                        }
                        if let baseline, scale.contains(baseline) {
                            let labelY = y(baseline, scale: scale, height: plot.height, hasVolume: hasVolume)
                            Text(MarketFormat.precise(baseline))
                                .tvFont(23, weight: .medium)
                                .monospacedDigit()
                                .foregroundStyle(Color(white: 0.92))
                                .position(x: 78, y: min(max(labelY - 16, 16), plot.height - 16))
                        }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                HStack {
                    ForEach(Array(xLabels.enumerated()), id: \.offset) { _, time in
                        Text(MarketFormat.axis(time, mode: axis))
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .tvFont(23)
                .foregroundStyle(Color(white: 0.8))
                .monospacedDigit()
                .frame(width: plot.width, alignment: .leading)
            }
        }
    }

    private var closes: [Double] { points.map(\.close) }

    private var xLabels: [TimeInterval] {
        guard points.count >= 2 else { return [] }
        return [0, 0.33, 0.66, 1].map { ratio in
            points[min(points.count - 1, Int((ratio * Double(points.count - 1)).rounded()))].time
        }
    }

    private func plotSize(in size: CGSize) -> CGSize {
        CGSize(width: max(size.width - gutter, 10), height: max(size.height - axisHeight, 10))
    }

    private func y(_ value: Double, scale: ChartScale, height: CGFloat, hasVolume: Bool) -> CGFloat {
        let plotTop: CGFloat = 28
        let plotBottom = hasVolume ? height * 0.72 : height - 8
        return plotTop + (1 - CGFloat(scale.fraction(value))) * (plotBottom - plotTop)
    }

    private func draw(context: GraphicsContext, size: CGSize, scale: ChartScale) {
        guard points.count >= 2 else { return }
        let hasVolume = volumes.contains { ($0 ?? 0) > 0 }
        func y(_ value: Double) -> CGFloat { self.y(value, scale: scale, height: size.height, hasVolume: hasVolume) }
        func x(_ index: Int) -> CGFloat { size.width * CGFloat(index) / CGFloat(points.count - 1) }
        let plotTop = y(scale.high)
        let plotBottom = y(scale.low)
        var grid = Path()
        for tick in scale.ticks {
            grid.move(to: CGPoint(x: 0, y: y(tick)))
            grid.addLine(to: CGPoint(x: size.width, y: y(tick)))
        }
        context.stroke(grid, with: .color(.white.opacity(0.22)), lineWidth: 1)
        if let baseline, scale.contains(baseline) {
            var base = Path()
            let baseY = y(baseline)
            base.move(to: CGPoint(x: 0, y: baseY))
            base.addLine(to: CGPoint(x: size.width, y: baseY))
            context.stroke(base, with: .color(.white.opacity(0.7)), style: StrokeStyle(lineWidth: 1.5, dash: [5, 5]))
        }
        let plotted = points.indices.map { CGPoint(x: x($0), y: y(points[$0].close)) }
        var line = Path()
        if let first = plotted.first {
            line.move(to: first)
            for index in 1..<plotted.count {
                let previous = plotted[index - 1]
                let current = plotted[index]
                let mid = CGPoint(x: (previous.x + current.x) / 2, y: (previous.y + current.y) / 2)
                line.addQuadCurve(to: mid, control: previous)
            }
            line.addLine(to: plotted[plotted.count - 1])
        }
        var area = line
        if let last = plotted.last, let first = plotted.first {
            area.addLine(to: CGPoint(x: last.x, y: plotBottom))
            area.addLine(to: CGPoint(x: first.x, y: plotBottom))
            area.closeSubpath()
        }
        context.fill(area, with: .linearGradient(Gradient(colors: [color.opacity(0.34), color.opacity(0.02)]), startPoint: CGPoint(x: 0, y: plotTop), endPoint: CGPoint(x: 0, y: plotBottom)))
        context.stroke(line, with: .color(color), style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
        if hasVolume {
            let maxVolume = volumes.compactMap { $0 }.max() ?? 1
            let barWidth = max(1, size.width / CGFloat(points.count) * 0.62)
            let top = size.height * 0.8
            let bottom = size.height - 2
            for index in points.indices {
                let volume = volumes.indices.contains(index) ? (volumes[index] ?? 0) : 0
                guard volume > 0 else { continue }
                let height = (bottom - top) * CGFloat(volume / maxVolume)
                let rect = CGRect(x: x(index) - barWidth / 2, y: bottom - height, width: barWidth, height: height)
                context.fill(Path(rect), with: .color(color.opacity(0.45)))
            }
        }
        if let scrub, points.indices.contains(scrub) {
            var marker = Path()
            marker.move(to: CGPoint(x: x(scrub), y: plotTop))
            marker.addLine(to: CGPoint(x: x(scrub), y: hasVolume ? size.height - 2 : plotBottom))
            context.stroke(marker, with: .color(Palette.scrub), lineWidth: 1.5)
        }
    }

    private func scrubMark(in plot: CGSize, scale: ChartScale) -> (x: CGFloat, y: CGFloat, time: TimeInterval, close: Double)? {
        guard points.count >= 2, let scrub, points.indices.contains(scrub) else { return nil }
        let hasVolume = volumes.contains { ($0 ?? 0) > 0 }
        let x = plot.width * CGFloat(scrub) / CGFloat(points.count - 1)
        let y = y(points[scrub].close, scale: scale, height: plot.height, hasVolume: hasVolume)
        return (x, y, points[scrub].time, points[scrub].close)
    }
}
