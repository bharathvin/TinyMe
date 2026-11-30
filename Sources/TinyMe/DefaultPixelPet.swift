import SwiftUI
import RoutineCore

@MainActor private final class PixelPetFrames {
    static let shared = PixelPetFrames()
    private var frames: [String: [NSImage]] = [:]
    func image(neighbor: BuiltinNeighbor, time: Double, sleepy: Bool, activity: String) -> NSImage? {
        let walking = activity.hasPrefix("walk-")
        let actionSuffix = walking ? "-walk" : (["happy", "dragged", "teary"].contains(activity) ? "-" + activity : "")
        let key = neighbor.resourcePrefix + actionSuffix
        if frames[key] == nil, let url = Bundle.module.url(forResource: key, withExtension: "png", subdirectory: "StudioResources"),
           let bitmap = NSBitmapImageRep(data: (try? Data(contentsOf: url)) ?? Data()), let sheet = bitmap.cgImage,
           sheet.width % 3 == 0, sheet.height % 2 == 0 {
            let width = sheet.width / 3, height = sheet.height / 2
            frames[key] = (0..<6).compactMap { index in
                guard let cell = sheet.cropping(to: CGRect(x: (index % 3) * width, y: (index / 3) * height, width: width, height: height)) else { return nil }
                return NSImage(cgImage: cell, size: NSSize(width: width, height: height))
            }
        }
        guard let sequence = frames[key], sequence.count == 6 else { return nil }
        let phase = max(0, time).truncatingRemainder(dividingBy: 5)
        let index = activity == "teary" ? min(5, Int(max(0, time) * 2.2)) : !actionSuffix.isEmpty ? Int(max(0, time) * (walking ? 7 : 4)) % 6 : (sleepy ? 2 : (phase < 3.5 ? 0 : min(5, Int((phase - 3.5) * 4))))
        return sequence[index]
    }
}

@MainActor struct DefaultPixelPet: View {
    let time: Double
    let activity: String
    let dog: Bool
    var neighbor: BuiltinNeighbor? = nil
    @State private var actionStarted = Date().timeIntervalSinceReferenceDate
    private var sleeping: Bool { activity == "sleep" }
    private var teary: Bool { activity == "teary" }
    private var cheerful: Bool { ["happy", "celebrate", "landing"].contains(activity) }
    var body: some View {
        ZStack {
            if let image = PixelPetFrames.shared.image(neighbor: neighbor ?? (dog ? .dog : .cat), time: teary ? max(0, time - actionStarted) : time, sleepy: sleeping || teary, activity: activity) {
                Image(nsImage: image).resizable().interpolation(.none).scaledToFit().frame(width: 280, height: 250)
                    .scaleEffect(x: activity == "walk-left" ? -1 : 1, y: 1)
                    .rotationEffect(.degrees(activity == "curious" ? sin(time * 2) * 5 : 0))
                    .offset(y: cheerful ? -abs(sin(time * 5)) * 5 : sin(time * 1.8) * 0.7)
                if sleeping {
                    Rectangle().fill(Color(red: 0.77, green: 0.70, blue: 0.89)).frame(width: 105, height: 38).offset(y: 55)
                    Text("z z z").font(.system(size: 12, weight: .bold, design: .monospaced)).foregroundStyle(Color.purple.opacity(0.6)).offset(x: 48, y: -58 - sin(time) * 3)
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
