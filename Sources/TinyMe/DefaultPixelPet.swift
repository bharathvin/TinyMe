import SwiftUI
import RoutineCore

@MainActor private final class PixelPetFrames {
    static let shared = PixelPetFrames()
    private var frames: [String: [NSImage]] = [:]
    private var lowerEdges: [String: Int] = [:]
    func image(neighbor: BuiltinNeighbor, time: Double, sleepy: Bool, activity: String) -> NSImage? {
        let walking = activity.hasPrefix("walk-")
        let actionSuffix = walking ? "-walk" : (["happy", "giggle", "dragged", "teary", "sleep", "wave"].contains(activity) ? "-" + activity : "")
        let key = neighbor.resourcePrefix + actionSuffix
        if frames[key] == nil, let url = Bundle.module.url(forResource: key, withExtension: "png", subdirectory: "StudioResources"),
           let bitmap = NSBitmapImageRep(data: (try? Data(contentsOf: url)) ?? Data()), let sheet = bitmap.cgImage,
           sheet.width % 3 == 0, sheet.height % 2 == 0 {
            let width = sheet.width / 3, height = sheet.height / 2
            if activity == "idle" || activity == "sleep" {
                edgeScan: for y in stride(from: height - 1, through: 0, by: -1) {
                    for cell in 0..<6 {
                        for x in stride(from: 0, to: width, by: 8) {
                            if (bitmap.colorAt(x: (cell % 3) * width + x, y: (cell / 3) * height + y)?.alphaComponent ?? 0) > 0.8 {
                                lowerEdges[key] = y; break edgeScan
                            }
                        }
                    }
                }
            }
            frames[key] = (0..<6).compactMap { index in
                guard let cell = sheet.cropping(to: CGRect(x: (index % 3) * width, y: (index / 3) * height, width: width, height: height)) else { return nil }
                return NSImage(cgImage: cell, size: NSSize(width: width, height: height))
            }
        }
        guard let sequence = frames[key], sequence.count == 6 else { return nil }
        let phase = max(0, time).truncatingRemainder(dividingBy: 5)
        let index = activity == "wave" && time == 0 ? 2 : activity == "teary" ? min(5, Int(max(0, time) * 2.2)) : activity == "sleep" ? Int(max(0, time) * 1.7) % 6 : !actionSuffix.isEmpty ? Int(max(0, time) * (walking ? 7 : activity == "wave" ? 5 : 4)) % 6 : (sleepy ? 2 : (phase < 3.5 ? 0 : min(5, Int((phase - 3.5) * 4))))
        return sequence[index]
    }
    func bedOffset(neighbor: BuiltinNeighbor) -> Double {
        _ = image(neighbor: neighbor, time: 0, sleepy: false, activity: "idle")
        let idle = lowerEdges[neighbor.resourcePrefix] ?? 440
        let sleep = lowerEdges[neighbor.resourcePrefix + "-sleep"] ?? idle
        return Double(idle - sleep) / 512 * 250
    }
}

@MainActor struct DefaultPixelPet: View {
    let time: Double
    let activity: String
    let dog: Bool
    var neighbor: BuiltinNeighbor? = nil
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var actionStarted = Date().timeIntervalSinceReferenceDate
    private var sleeping: Bool { activity == "sleep" }
    private var teary: Bool { activity == "teary" }
    private var cheerful: Bool { ["happy", "celebrate", "landing"].contains(activity) }
    var body: some View {
        ZStack {
            if let image = PixelPetFrames.shared.image(neighbor: neighbor ?? (dog ? .dog : .cat), time: teary || activity == "giggle" ? max(0, time - actionStarted) : time, sleepy: sleeping || teary, activity: activity) {
                Image(nsImage: image).resizable().interpolation(.none).scaledToFit().frame(width: 280, height: 250)
                    .scaleEffect(x: activity == "walk-left" ? -1 : 1, y: 1)
                    .rotationEffect(.degrees(activity == "curious" ? sin(time * 2) * 5 : activity == "giggle" && time != 0 ? sin(time * 10) * 1.3 : 0))
                    .offset(y: sleeping ? PixelPetFrames.shared.bedOffset(neighbor: neighbor ?? (dog ? .dog : .cat)) : cheerful ? -abs(sin(time * 5)) * 5 : sin(time * 1.8) * 0.7)
                if sleeping {
                    SleepyZzz(time: time, still: reduced || time == 0)
                }
                if let symbol = prop {
                    Text(symbol).font(.system(size: 28)).offset(x: 39, y: 37)
                }
            } else {
                CozyPet(time: time, activity: activity, dog: dog)
            }
        }.frame(width: 210, height: 205)
            .onChange(of: activity) { _ in actionStarted = Date().timeIntervalSinceReferenceDate }
    }
    private var prop: String? {
        switch activity {
        case "water": return "💧"
        case "meal": return "🥣"
        case "read": return "📖"
        case "work", "focus": return "💻"
        case "exercise": return "🏋️"
        default: return nil
        }
    }
}
