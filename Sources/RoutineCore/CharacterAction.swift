import Foundation

/// Every personalized character uses the same identity-independent action contract.
public enum CharacterAction: String, CaseIterable, Identifiable, Codable {
    case idle, wave, water, meal, stretch, exercise, read, work, sleep, celebrate
    case happy, giggle, curious, dragged, landing, teary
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
        case .giggle: return "Cuddly giggle"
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
        case .wave: return "Six consecutive full-body hello poses. 1 Dips with knees bent in anticipation. 2 Springs onto one foot, lifting the other knee and raising an open hand. 3 Balances on one foot with a joyful high outward wave above the head, the other leg kicked playfully to the side, huge open smile and bright eyes. 4 Same lifted leg, waving wrist tilted inward, eyes squeezed into smiling crescents. 5 Lowers the raised knee while finishing the wave. 6 Lands with relaxed knees and a warm smile. Keep the support foot and waving side consistent. For pets, lift one front paw high, perk the ears and wiggle the tail instead, keeping animal anatomy. No symbols or text."
        case .water: return "Lift a bottle, take a small sip with softly relaxed eyes, then lower it."
        case .meal: return "Hold a bowl and spoon, take a bite, with a subtle content expression."
        case .stretch: return "Raise and lower arms slowly; gently closed eyes at the top of the stretch."
        case .exercise: return "Gentle dumbbell curls, focused effort, natural brows and white wireless earbuds."
        case .read: return "Eyes lowered to an open book, small reading eye movements and a page turn."
        case .work: return "Sit in a chair at a small desk, wearing over-ear headphones, typing on a laptop; eyes focused slightly downward with natural blinks."
        case .sleep: return "Sleep in a tiny bed under a cozy quilt, head on a pillow, eyes closed, relaxed face, slow blanket breathing and drifting zzz. No earbuds or headphones."
        case .celebrate: return "Small happy fist pumps, subtle delighted smile and tiny sparkles."
        case .happy: return "Eyes squeeze into joyful crescents, mouth opens into a happy grin, fists tuck beside cheeks and knees bounce."
        case .giggle: return "A seamless looping cuddly giggle: in ALL six frames keep both hands tucked close beside the cheeks or chest, elbows bent inward, crescent smiling eyes, rosy cheeks and a delighted laughing mouth. For a person, show these exact poses in order. 1 Beaming closed-mouth smile. 2 Small open laugh with head tilted. 3 Wide open laugh and raised shoulders. 4 Centered with a tiny smile between laughs. 5 A softer laugh. 6 Wide laugh with a playful tilt. Tiny knee bobs, no neutral recovery or arms-down ending. First and last poses blend smoothly. For animals use their own front paws tucked close and ears gently wiggling, never human hands or extra limbs. No baked-in hearts; the app adds love effects."
        case .curious: return "Head tilts, one eyebrow lifts and bright eyes glance around before a warm little smile."
        case .dragged: return "A shy, curious pickup with both feet dangling. Keep the familiar eye shape, softly raised brows, two matching catchlights, a gentle upward gaze, blush and a tiny round mouth. No staring white rings, crossed eyes, tears or distress. Hands or front paws tucked together under chin, no new limbs. Hold the crown steady. Six poses in reading order: 1 centered, 2 feet swing a little left, 3 farther left, 4 centered with eyes closed for one soft blink, 5 feet a little right, 6 farther right. Ears, hair and tail follow the swing. Keep all poses airborne and exactly the same size."
        case .teary: return "Six-frame little cry and recovery: 1 inner eyebrows raised together, watery eyes and downturned pout; 2 eyes squeeze shut with sad curved lids, tiny wobbly open mouth, short blue tear trails accurately attached to cheeks, shoulder sob; 3 peak cute sob, hands tucked beside cheeks; 4 tears taper, watery eyes partly open; 5 one hand wipes cheek; 6 tears gone, relaxed brows and relieved smile. Keep identity exact; expression must change eyes, brows, mouth and body together, never paste tears on a surprised face. Safe cartoon drama with no injury. For animals use lowered ears and front paws, no human hands."
        case .landing: return "A soft knee bend, small squash and relieved smile as the character settles after being set down."
        case .walkRight: return "A cheerful right-facing walk cycle with alternating feet, opposite arm swing and a small head bob."
        case .walkLeft: return "A cheerful left-facing walk cycle with alternating feet, opposite arm swing and a small head bob."
        }
    }
    public static let styleGuide = "Use the supplied person's photo only for likeness and outfit. First approve one canonical cute pixel-art character. Preserve that character's face, hairstyle, skin tone, build, outfit and pixel shading in every action. Generate six-frame sprite sheets in a 3-column by 2-row grid, 1536x1024 pixels. Keep all tiles on a 512x512 canvas with consistent character scale and baseline; furniture must fit within its tile. All background pixels must have zero alpha. Never generate a white matte or glow. Make emotions readable through coordinated eyes, eyebrows, mouth, cheeks and body poses, with anticipation, a clear expression peak and recovery, while preserving identity. No earbuds outside exercise; work uses over-ear headphones. Keep the photo private and never bundle it into the public app."
}
