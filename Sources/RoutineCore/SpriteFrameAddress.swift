import Foundation

/// A PNG filename, optionally followed by #column,row,columns,rows for an atlas tile.
public struct SpriteFrameAddress: Equatable {
    public let filename: String
    public let column: Int
    public let row: Int
    public let columns: Int
    public let rows: Int

    public init?(_ text: String) {
        let parts = text.split(separator: "#", omittingEmptySubsequences: false)
        guard parts.count == 1 || parts.count == 2 else { return nil }
        let file = String(parts[0])
        guard !file.contains("/"), !file.contains("\\"), !file.hasPrefix("."),
              file.lowercased().hasSuffix(".png") else { return nil }
        var values = [0, 0, 1, 1]
        if parts.count == 2 {
            let numbers = parts[1].split(separator: ",", omittingEmptySubsequences: false)
            guard numbers.count == 4 else { return nil }
            let parsed = numbers.compactMap { Int($0) }
            guard parsed.count == 4 else { return nil }
            values = parsed
        }
        guard (1...16).contains(values[2]), (1...16).contains(values[3]),
              (0..<values[2]).contains(values[0]), (0..<values[3]).contains(values[1]) else { return nil }
        filename = file; column = values[0]; row = values[1]; columns = values[2]; rows = values[3]
    }
}
