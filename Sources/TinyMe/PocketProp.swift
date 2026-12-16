import SwiftUI

/// A single atlas shared by pet activities and the Together play ball.
enum PocketProp: Int, CaseIterable {
    case laptop, breakfast, water, book, weight, ball

    init?(activity: String) {
        switch activity {
        case "water": self = .water
        case "meal": self = .breakfast
        case "read": self = .book
        case "work", "focus": self = .laptop
        case "exercise": self = .weight
        default: return nil
        }
    }

    // Positions are measured from the center of the 210 × 205 companion stage.
    private var layout: (size: CGFloat, x: CGFloat, y: CGFloat) {
        switch self {
        case .laptop: return (110, 8, 51)
        case .breakfast: return (72, 17, 57)
        case .water: return (75, 44, 55)
        case .book: return (92, 5, 56)
        case .weight: return (84, 3, 52)
        case .ball: return (40, 0, 0)
        }
    }

    private static let artwork: [PocketProp: NSImage] = {
        guard let url = Bundle.module.url(forResource: "pocket-props", withExtension: "png", subdirectory: "StudioResources"),
              let data = try? Data(contentsOf: url), let sheet = NSBitmapImageRep(data: data)?.cgImage else { return [:] }
        let width = sheet.width / 3, height = sheet.height / 2
        var cells: [PocketProp: NSImage] = [:]
        for prop in allCases {
            let rect = CGRect(x: prop.rawValue % 3 * width, y: prop.rawValue / 3 * height, width: width, height: height)
            if let image = sheet.cropping(to: rect) { cells[prop] = NSImage(cgImage: image, size: rect.size) }
        }
        return cells
    }()

    @ViewBuilder func view(time: Double) -> some View {
        if let art = Self.artwork[self] {
            let lift = time == 0 ? 0 : (1 - cos(time * 3)) / 2
            Image(nsImage: art).resizable().interpolation(.high).scaledToFit()
                .frame(width: layout.size, height: layout.size)
                .rotationEffect(.degrees(self == .water ? -7 * lift : 0), anchor: .bottom)
                .offset(x: layout.x, y: layout.y - (self == .weight ? 19 * lift : 0))
                .accessibilityHidden(true)
        }
    }
}
