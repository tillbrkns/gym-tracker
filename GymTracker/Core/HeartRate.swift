import Foundation

struct HeartRateSample: Codable, Hashable { var time: Date; var heartRate: Double }

/// Heart rate of a workout, matched by start and end time only.
struct HeartRateCurve: Codable, Hashable {
    /// sorted by time
    var values: [HeartRateSample]

    var average: Int {
        guard values.count > 1 else { return Int(values.first?.heartRate ?? 0) }
        var sum = 0.0, duration = 0.0
        for (a, b) in zip(values, values.dropFirst()) {
            let d = min(120, b.time.timeIntervalSince(a.time))
            sum += (a.heartRate + b.heartRate) / 2 * d; duration += d
        }
        return Int((duration > 0 ? sum / duration : values.reduce(0) { $0 + $1.heartRate } / Double(values.count)).rounded())
    }
    var peak: HeartRateSample? { values.max { $0.heartRate < $1.heartRate } }

    /// The highest peaks, at least five minutes apart
    func peaks(_ n: Int = 3) -> [HeartRateSample] {
        var out: [HeartRateSample] = []
        for w in values.sorted(by: { ($0.heartRate, $1.time) > ($1.heartRate, $0.time) }) where out.allSatisfy({ abs($0.time.timeIntervalSince(w.time)) >= 300 }) {
            out.append(w)
            if out.count == n { break }
        }
        return out
    }

    func rate(_ d: Date) -> Double? {
        guard let i = values.firstIndex(where: { $0.time >= d }) else { return nil }
        if i == 0 { return values[0].time.timeIntervalSince(d) < 1 ? values[0].heartRate : nil }
        let a = values[i - 1], b = values[i], l = b.time.timeIntervalSince(a.time)
        /// With large gaps the value would be a guess.
        guard l <= 45 else { return nil }
        return l > 0 ? a.heartRate + (b.heartRate - a.heartRate) * d.timeIntervalSince(a.time) / l : b.heartRate
    }

    /// How far the heart rate drops within one minute after the peaks, on average
    var recovery: Int? {
        let l = peaks(5).compactMap { s in rate(s.time.addingTimeInterval(60)).map { s.heartRate - $0 } }.filter { $0 > 0 }
        return l.count < 2 ? nil : Int((l.reduce(0, +) / Double(l.count)).rounded())
    }

    /// Thins out to at most n samples for storage while keeping the peaks
    func thinned(_ n: Int = 400) -> HeartRateCurve {
        guard values.count > n else { return self }
        let g = Double(values.count) / Double(n)
        return HeartRateCurve(values: (0..<n).compactMap { i in values[Int(Double(i) * g)..<min(values.count, Int(Double(i + 1) * g))].max { $0.heartRate < $1.heartRate } })
    }
}
