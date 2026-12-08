import Foundation

/// Échelle verticale partagée par la courbe, les graduations et la clôture de la veille.
struct ChartScale: Equatable, Sendable {
    var low: Double
    var high: Double
    var ticks: [Double]

    func contains(_ value: Double) -> Bool {
        let slack = max((high - low) * 1e-6, 1e-9)
        return value >= low - slack && value <= high + slack
    }

    /// 0 en bas de l'échelle, 1 en haut.
    func fraction(_ value: Double) -> Double {
        (value - low) / max(high - low, 1e-12)
    }

    static func make(closes: [Double], baseline: Double?, tickCount: Int = 4) -> ChartScale? {
        let finite = closes.filter(\.isFinite)
        guard let dataMin = finite.min(), let dataMax = finite.max() else { return nil }
        var low = dataMin
        var high = dataMax
        if let baseline, baseline.isFinite {
            low = min(low, baseline)
            high = max(high, baseline)
        }
        if low == high {
            let pad = max(abs(low) * 0.02, 0.01)
            low -= pad
            high += pad
        }
        let ticks = niceTicks(min: low, max: high, count: max(tickCount, 2))
        guard let first = ticks.first, let last = ticks.last, last > first else { return nil }
        return ChartScale(low: first, high: last, ticks: ticks)
    }

    static func niceTicks(min minValue: Double, max maxValue: Double, count: Int) -> [Double] {
        let span = maxValue - minValue
        guard span > 0, count >= 2 else { return [minValue] }
        let step = niceStep(span / Double(count - 1))
        guard step > 0, step.isFinite else { return [minValue, maxValue] }
        let start = floor(minValue / step) * step
        let end = ceil(maxValue / step) * step
        var ticks: [Double] = []
        var value = start
        var guardrail = 0
        while value <= end + step * 0.001, guardrail < 12 {
            ticks.append(snap(value, step: step))
            value += step
            guardrail += 1
        }
        if ticks.count < 2 {
            return [snap(minValue, step: step), snap(maxValue, step: step)]
        }
        if let first = ticks.first, first > minValue + step * 0.001 {
            ticks.insert(snap(first - step, step: step), at: 0)
        }
        if let last = ticks.last, last < maxValue - step * 0.001 {
            ticks.append(snap(last + step, step: step))
        }
        return ticks
    }

    static func niceStep(_ raw: Double) -> Double {
        guard raw > 0, raw.isFinite else { return 1 }
        let exponent = floor(log10(raw))
        let magnitude = pow(10, exponent)
        let residual = raw / magnitude
        let nice: Double
        if residual <= 1 {
            nice = 1
        } else if residual <= 2 {
            nice = 2
        } else if residual <= 2.5 {
            nice = 2.5
        } else if residual <= 5 {
            nice = 5
        } else {
            nice = 10
        }
        return nice * magnitude
    }

    static func isNiceStep(_ step: Double) -> Bool {
        guard step > 0, step.isFinite else { return false }
        let exponent = floor(log10(step))
        let magnitude = pow(10, exponent)
        let residual = step / magnitude
        return [1.0, 2.0, 2.5, 5.0, 10.0].contains { abs($0 - residual) < 0.001 }
    }

    private static func snap(_ value: Double, step: Double) -> Double {
        let places = max(0, Int(ceil(-log10(step)))) + 2
        let factor = pow(10, Double(min(places, 8)))
        return (value * factor).rounded() / factor
    }
}
