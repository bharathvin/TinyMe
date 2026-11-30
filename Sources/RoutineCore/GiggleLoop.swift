import Foundation

/// Older happy sheets often start and end in a neutral pose. Loop their expressive middle.
public enum GiggleLoop {
    public static func index(count: Int, time: Double, frameRate: Double, usingHappyFallback: Bool, still: Bool) -> Int {
        guard count > 1 else { return 0 }
        let first = usingHappyFallback && count > 3 ? 1 : 0
        let last = usingHappyFallback && count > 3 ? count - 2 : count - 1
        if still { return (first + last) / 2 }
        if !usingHappyFallback {
            return Int((max(0, time) * max(1, frameRate)).truncatingRemainder(dividingBy: Double(count)))
        }
        let span = last - first
        guard span > 0 else { return first }
        let step = Int((max(0, time) * max(1, frameRate)).truncatingRemainder(dividingBy: Double(span * 2)))
        return first + (step <= span ? step : span * 2 - step)
    }
}
