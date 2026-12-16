import SwiftUI

/// A painted backdrop with a few drifting petals in daylight and fireflies at night.
enum GardenArt {
    static let day = load("meadow")
    static let night = load("moonlight")
    static let icon = load("tiny-icon")
    private static func load(_ name: String) -> NSImage {
        guard let url = Bundle.module.url(forResource: name, withExtension: "png", subdirectory: "StudioResources"),
              let art = NSImage(contentsOf: url) else { return NSImage() }
        return art
    }
}

struct Garden: View {
    let night: Bool
    let still: Bool
    var body: some View {
        GeometryReader { geo in
            ZStack {
                Image(nsImage: GardenArt.day).resizable().scaledToFill()
                Image(nsImage: GardenArt.night).resizable().scaledToFill()
                    .opacity(night ? 1 : 0).animation(still ? nil : .easeInOut(duration: 0.6), value: night)
                if !still {
                    TimelineView(.animation(minimumInterval: 1 / 18)) { clock in
                        Canvas { ctx, size in
                            let t = clock.date.timeIntervalSinceReferenceDate
                            for i in 0..<14 {
                                let k = Double(i)
                                let p = (t / (7 + k * 0.4) + k * 0.347).truncatingRemainder(dividingBy: 1)
                                let origin = (k * 0.287).truncatingRemainder(dividingBy: 1)
                                let x = size.width * (night ? origin : origin * 0.45 + 0.21 * p) + sin(k + p * 9) * 22
                                let y = size.height * (night ? 0.7 + sin(p * 6.28 + k) * 0.19 : p * 0.9)
                                var particle = ctx
                                particle.opacity = sin(.pi * p) * 0.9
                                particle.translateBy(x: x, y: y)
                                if night {
                                    particle.addFilter(.shadow(color: .yellow, radius: 3))
                                    particle.fill(Path(ellipseIn: CGRect(x: -1.7, y: -1.7, width: 3.4, height: 3.4)), with: .color(.yellow))
                                } else {
                                    particle.rotate(by: .radians(k + p * 6))
                                    particle.fill(Path(ellipseIn: CGRect(x: -3.7, y: -1.8, width: 7.4, height: 3.6)), with: .color(Color(red: 1, green: 0.73, blue: 0.8)))
                                }
                            }
                        }
                    }
                }
            }.frame(width: geo.size.width, height: geo.size.height).clipped()
        }.allowsHitTesting(false).accessibilityHidden(true)
    }
}

struct SoftButton: ButtonStyle {
    var fill = Color.white
    var ink = TinyPalette.ink
    var prominent = false
    @Environment(\.isEnabled) var enabled
    @Environment(\.accessibilityReduceMotion) var still
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.system(size: 13, weight: .bold, design: .rounded))
            .padding(.horizontal, 15).frame(height: 37)
            .foregroundStyle(ink)
            .background(fill, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 13, style: .continuous).stroke(ink.opacity(prominent ? 0.10 : 0.09)))
            .shadow(color: fill == .white ? TinyPalette.ink.opacity(0.08) : fill.opacity(0.3), radius: 2, y: configuration.isPressed ? 0 : 2)
            .opacity(enabled ? 1 : 0.55)
            .scaleEffect(configuration.isPressed && !still ? 0.97 : 1)
    }
}
