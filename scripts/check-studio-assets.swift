import AppKit

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath).appendingPathComponent("Sources/TinyMe/StudioResources")
var failures = 0
for name in ["pixels", "paper", "plush", "toy", "clay", "default-cat", "default-dog", "default-cat-walk", "default-dog-walk", "default-cat-dragged", "default-dog-dragged", "default-cat-happy", "default-dog-happy", "default-cat-teary", "default-dog-teary"] {
    guard let data = try? Data(contentsOf: root.appendingPathComponent("\(name).png")), let bitmap = NSBitmapImageRep(data: data), bitmap.hasAlpha else {
        print("FAIL \(name): missing PNG with alpha"); failures += 1; continue
    }
    let sheet = name.hasPrefix("default-")
    let columns = sheet ? 3 : 1, rows = sheet ? 2 : 1
    guard bitmap.pixelsWide % columns == 0, bitmap.pixelsHigh % rows == 0 else { print("FAIL \(name): invalid grid"); failures += 1; continue }
    let width = bitmap.pixelsWide / columns, height = bitmap.pixelsHigh / rows
    var valid = true
    for row in 0..<rows {
        for column in 0..<columns {
            for point in [(0, 0), (width - 1, 0), (0, height - 1), (width - 1, height - 1)] {
                let alpha = bitmap.colorAt(x: column * width + point.0, y: row * height + point.1)?.alphaComponent ?? 1
                if alpha > 0.01 { valid = false }
            }
            var foreground = 0
            for y in stride(from: 0, to: height, by: 8) {
                for x in stride(from: 0, to: width, by: 8) {
                    if (bitmap.colorAt(x: column * width + x, y: row * height + y)?.alphaComponent ?? 0) > 0.5 { foreground += 1 }
                }
            }
            if foreground < 50 { valid = false }
        }
    }
    print("\(valid ? "PASS" : "FAIL") \(name): \(bitmap.pixelsWide)×\(bitmap.pixelsHigh), \(columns * rows) cells, transparent corners and visible artwork")
    if !valid { failures += 1 }
}
exit(failures == 0 ? 0 : 1)
