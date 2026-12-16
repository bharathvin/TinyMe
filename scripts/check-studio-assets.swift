import AppKit

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath).appendingPathComponent("Sources/TinyMe/StudioResources")
var failures = 0
let styles = ["pixels", "paper", "plush", "toy", "clay"]
let neighbors = ["cat", "dog", "bunny", "fox"].flatMap { animal in
    ["", "-walk", "-happy", "-giggle", "-dragged", "-teary", "-sleep", "-wave"].map { "default-" + animal + $0 }
}
for name in styles + neighbors + ["tiny-icon", "pocket-props"] {
    guard let data = try? Data(contentsOf: root.appendingPathComponent("\(name).png")), let bitmap = NSBitmapImageRep(data: data), bitmap.hasAlpha else {
        print("FAIL \(name): missing PNG with alpha"); failures += 1; continue
    }
    let sheet = name.hasPrefix("default-") || name == "pocket-props"
    let columns = sheet ? 3 : 1, rows = sheet ? 2 : 1
    guard bitmap.pixelsWide % columns == 0, bitmap.pixelsHigh % rows == 0 else { print("FAIL \(name): invalid grid"); failures += 1; continue }
    let width = bitmap.pixelsWide / columns, height = bitmap.pixelsHigh / rows
    var valid = true
    for row in 0..<rows {
        for column in 0..<columns {
            let samples = [(0, 0), (width - 1, 0), (0, height - 1), (width - 1, height - 1)] + (sheet ? [(width / 2, 0), (width / 2, height - 1), (0, height / 2), (width - 1, height / 2)] : [])
            for point in samples {
                let alpha = bitmap.colorAt(x: column * width + point.0, y: row * height + point.1)?.alphaComponent ?? 1
                if alpha > 0.03 { valid = false }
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
for name in ["meadow", "moonlight"] {
    guard let data = try? Data(contentsOf: root.appendingPathComponent("\(name).png")),
          let image = NSBitmapImageRep(data: data), image.pixelsWide >= 1200, image.pixelsHigh >= 500,
          image.pixelsWide >= image.pixelsHigh * 2 else {
        print("FAIL \(name) needs a wide, full-resolution backdrop")
        failures += 1
        continue
    }
    print("PASS \(name) \(image.pixelsWide)×\(image.pixelsHigh)")
}
exit(failures == 0 ? 0 : 1)
