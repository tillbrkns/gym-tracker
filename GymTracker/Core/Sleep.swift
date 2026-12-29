import Foundation

enum SleepMath {
    /// Total duration in hours. Overlapping intervals, e.g. from iPhone and watch, count once.
    static func hours(_ l: [DateInterval]) -> Double {
        var sum = 0.0, end = Date.distantPast
        for i in l.sorted(by: { $0.start < $1.start }) where i.end > end {
            sum += i.end.timeIntervalSince(max(i.start, end))
            end = i.end
        }
        return sum / 3600
    }
}

struct Trend: Hashable {
    /// Weekly values, oldest first
    var values: [Double]
    var current: Double? { values.last }
    var baseline: Double? { values.count > 1 ? values.first : nil }
}
