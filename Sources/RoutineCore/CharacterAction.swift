import Foundation

/// Every personalized character uses the same identity-independent action contract.
public enum CharacterAction: String, CaseIterable, Identifiable, Codable {
    case idle, wave, water, meal, stretch, exercise, read, work, sleep, celebrate
    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .idle: return "Resting"
        case .wave: return "Waving"
        case .water: return "Water"
        case .meal: return "Meal"
        case .stretch: return "Stretch"
        case .exercise: return "Workout"
        case .read: return "Reading"
        case .work: return "Working"
        case .sleep: return "Bedtime"
        case .celebrate: return "Celebrating"
        }
    }
    public var direction: String {
        switch self {
        case .idle: return "Relaxed face, gentle breathing and occasional natural blinks."
        case .wave: return "A warm small smile, friendly eye contact and a gentle hand wave."
        case .water: return "Lift a bottle, take a small sip with softly relaxed eyes, then lower it."
        case .meal: return "Hold a bowl and spoon, take a bite, with a subtle content expression."
        case .stretch: return "Raise and lower arms slowly; gently closed eyes at the top of the stretch."
        case .exercise: return "Gentle dumbbell curls, focused effort, natural brows and white wireless earbuds."
        case .read: return "Eyes lowered to an open book, small reading eye movements and a page turn."
        case .work: return "Sit in a chair at a small desk, wearing over-ear headphones, typing on a laptop; eyes focused slightly downward with natural blinks."
        case .sleep: return "Sleep in a tiny bed under a cozy quilt, head on a pillow, eyes closed, relaxed face, slow blanket breathing and drifting zzz. No earbuds or headphones."
        case .celebrate: return "Small happy fist pumps, subtle delighted smile and tiny sparkles."
        }
    }
    public static let styleGuide = "Use the supplied person's photo only for likeness and outfit. First approve one canonical cute pixel-art character. Preserve that character's face, hairstyle, skin tone, build, outfit and pixel shading in every action. Generate six-frame sprite sheets in a 3-column by 2-row grid, 1536x1024 pixels. Keep all tiles on a 512x512 canvas with consistent character scale and baseline; furniture must fit within its tile. All background pixels must have zero alpha. Never generate a white matte or glow. Express emotion with subtle changes to eyelids, brows and mouth without changing identity. No earbuds outside exercise; work uses over-ear headphones. Keep the photo private and never bundle it into the public app."
}
