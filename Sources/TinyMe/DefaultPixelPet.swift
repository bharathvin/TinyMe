import SwiftUI
import RoutineCore

@MainActor private final class PixelPetFrames {
    static let shared = PixelPetFrames()
    private var frames: [String: [NSImage]] = [:]
    private var lowerEdges: [String: Int] = [:]
    func image(neighbor: BuiltinNeighbor, time: Double, activity: String, greeting: GreetingMotion? = nil, stridePhase: Double? = nil) -> NSImage? {
        let walking = activity.hasPrefix("walk-")
        let actionSuffix = walking ? "-walk" : (["happy", "giggle", "dragged", "teary", "sleep", "wave"].contains(activity) ? "-" + activity : "")
        let key = neighbor.resourcePrefix + actionSuffix
        if frames[key] == nil, let url = Bundle.module.url(forResource: key, withExtension: "png", subdirectory: "StudioResources"),
           let bitmap = NSBitmapImageRep(data: (try? Data(contentsOf: url)) ?? Data()), let sheet = bitmap.cgImage,
           sheet.width % 3 == 0, sheet.height % 2 == 0 {
            let width = sheet.width / 3, height = sheet.height / 2
            if actionSuffix.isEmpty || activity == "sleep" {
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
        let time = max(0, time)
        let index: Int
        switch activity {
        case "wave": index = greeting?.frame ?? 2
        case "teary": index = min(5, Int(time * 2.2))
        case "sleep": index = Int(time * 1.7) % 6
        case "walk-left", "walk-right": index = stridePhase.map { min(5, Int($0 * 6)) } ?? (Int(time * 7) % 6)
        case "dragged": index = PickupMotion(elapsed: time).frame
        case "giggle", "happy": index = Int(time * 4) % 6
        default:
            let phase = time.truncatingRemainder(dividingBy: 5)
            index = phase < 3.5 ? 0 : min(5, Int((phase - 3.5) * 4))
        }
        return sequence[index]
    }
    func bedOffset(neighbor: BuiltinNeighbor) -> Double {
        _ = image(neighbor: neighbor, time: 0, activity: "idle")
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
    var stridePhase: Double? = nil
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var actionStarted = Date().timeIntervalSinceReferenceDate
    private var sleeping: Bool { activity == "sleep" }
    private var pose: String { activity == "celebrate" ? "happy" : activity }
    private var playbackTime: Double {
        guard time > 0 else { return 0 }
        if ["teary", "wave", "happy", "giggle", "dragged"].contains(pose) { return max(0, time - actionStarted) }
        return time
    }
    private var cheerful: Bool { ["happy", "celebrate", "landing"].contains(activity) }
    var body: some View {
        ZStack {
            let hello = pose == "wave" ? GreetingMotion(elapsed: playbackTime, still: reduced || time == 0) : nil
            let held = pose == "dragged" ? PickupMotion(elapsed: playbackTime, still: reduced || time == 0) : nil
            let action = hello?.resting == true ? "idle" : pose
            if let image = PixelPetFrames.shared.image(neighbor: neighbor ?? (dog ? .dog : .cat), time: reduced ? 0 : playbackTime, activity: action, greeting: hello, stridePhase: stridePhase) {
                Image(nsImage: image).resizable().interpolation(.none).scaledToFit().frame(width: 280, height: 250)
                    .scaleEffect(x: activity == "walk-left" ? -1 : 1, y: 1)
                    .rotationEffect(.degrees(activity == "curious" ? sin(time * 2) * 5 : activity == "giggle" && time != 0 ? sin(time * 10) * 1.3 : 0))
                    .rotationEffect(.degrees(hello?.tilt ?? 0), anchor: .bottom)
                    .rotationEffect(.degrees(held?.tilt ?? 0), anchor: .top)
                    .offset(y: held?.drop ?? (hello != nil ? -(hello?.lift ?? 0) * 0.72 : sleeping ? PixelPetFrames.shared.bedOffset(neighbor: neighbor ?? (dog ? .dog : .cat)) : cheerful ? -abs(sin(time * 5)) * 5 : sin(time * 1.8) * 0.7))
                if sleeping {
                    SleepyZzz(time: time, still: reduced || time == 0)
                }
                PocketProp(activity: activity)?.view(time: time)
            } else {
                CozyPet(time: time, activity: activity, dog: dog)
            }
        }.frame(width: 210, height: 205)
            .onChange(of: activity) { _ in actionStarted = Date().timeIntervalSinceReferenceDate }
    }
}
