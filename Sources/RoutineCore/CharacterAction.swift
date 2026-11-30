import Foundation

/// Every personalized character uses the same identity-independent action contract.
public enum CharacterAction: String, CaseIterable, Identifiable, Codable {
    case idle, wave, water, meal, stretch, exercise, read, work, sleep, celebrate
    case happy, curious, dragged, landing, teary
    case walkRight = "walk-right"
    case walkLeft = "walk-left"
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
        case .happy: return "Delighted"
        case .curious: return "Curious"
        case .dragged: return "Picked up"
        case .landing: return "Set down"
        case .teary: return "Little tears"
        case .walkRight: return "Walking right"
        case .walkLeft: return "Walking left"
        }
    }
    public var direction: String {
        switch self {
        case .idle: return "A warm small smile, curious glances, gentle breathing and natural blinks."
        case .wave: return "Bright eyes, a friendly open smile, a small head tilt and a gentle hand wave."
        case .water: return "Lift a bottle, take a small sip with softly relaxed eyes, then lower it."
        case .meal: return "Hold a bowl and spoon, take a bite, with a subtle content expression."
        case .stretch: return "Raise and lower arms slowly; gently closed eyes at the top of the stretch."
        case .exercise: return "Gentle dumbbell curls, focused effort, natural brows and white wireless earbuds."
        case .read: return "Eyes lowered to an open book, small reading eye movements and a page turn."
        case .work: return "Sit in a chair at a small desk, wearing over-ear headphones, typing on a laptop; eyes focused slightly downward with natural blinks."
        case .sleep: return "Sleep in a tiny bed under a cozy quilt, head on a pillow, eyes closed, relaxed face, slow blanket breathing and drifting zzz. No earbuds or headphones."
        case .celebrate: return "Small happy fist pumps, subtle delighted smile and tiny sparkles."
        case .happy: return "Eyes squeeze into joyful crescents, mouth opens into a happy grin, fists tuck beside cheeks and knees bounce."
        case .curious: return "Head tilts, one eyebrow lifts and bright eyes glance around before a warm little smile."
        case .dragged: return "Raised eyebrows, round surprised eyes and a tiny O mouth while the feet gently dangle. Playful, never distressed."
        case .teary: return "A brief cute pout after a surprising landing: inner eyebrows raised, eyes gently squeezed with two tiny sparkling tears, quivering lower lip, hands near cheeks; then wipe tears and recover a relieved smile. Playful cartoon drama, no injury or pain. For animals use lowered ears, tiny tears, a paw wiping the cheek, then a warm recovered smile."
        case .landing: return "A soft knee bend, small squash and relieved smile as the character settles after being set down."
        case .walkRight: return "A cheerful right-facing walk cycle with alternating feet, opposite arm swing and a small head bob."
        case .walkLeft: return "A cheerful left-facing walk cycle with alternating feet, opposite arm swing and a small head bob."
        }
    }
    public static let styleGuide = "Use the supplied person's photo only for likeness and outfit. First approve one canonical cute pixel-art character. Preserve that character's face, hairstyle, skin tone, build, outfit and pixel shading in every action. Generate six-frame sprite sheets in a 3-column by 2-row grid, 1536x1024 pixels. Keep all tiles on a 512x512 canvas with consistent character scale and baseline; furniture must fit within its tile. All background pixels must have zero alpha. Never generate a white matte or glow. Make emotions readable through coordinated eyes, eyebrows, mouth, cheeks and body poses, with anticipation, a clear expression peak and recovery, while preserving identity. No earbuds outside exercise; work uses over-ear headphones. Keep the photo private and never bundle it into the public app."
}
