import Foundation

public enum StudioSubject: String, CaseIterable, Codable, Identifiable {
    case person = "My photo", cat = "Little cat", dog = "Little dog"
    public var id: String { rawValue }
    public var symbol: String { self == .person ? "person.crop.square" : (self == .cat ? "cat.fill" : "dog.fill") }
}

public enum CharacterStyle: String, CaseIterable, Codable, Identifiable {
    case pixels, paper, plush, toy, clay
    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .pixels: return "Pocket Pixels"
        case .paper: return "Paper Pop"
        case .plush: return "Cloud Plush"
        case .toy: return "Mini Muse"
        case .clay: return "Clay Charm"
        }
    }
    public var subtitle: String {
        switch self {
        case .pixels: return "Little retro adventures"
        case .paper: return "A smile in sticker form"
        case .plush: return "Soft enough to hug"
        case .toy: return "Your collectible little self"
        case .clay: return "Made with a little magic"
        }
    }
    public var direction: String {
        switch self {
        case .pixels: return "Detailed crisp pixel art with visible square pixels, clean dark outlines, controlled palette and charming game-sprite shading. No smooth airbrushing."
        case .paper: return "Premium flat illustrated die-cut sticker, bold smooth contours, clean white sticker rim, expressive illustrated eyes and restrained pastel cel shading."
        case .plush: return "A miniature handmade plush figure, soft tactile fuzzy fabric, tiny embroidered features, subtle seams, rounded limbs and polished studio lighting."
        case .toy: return "A premium 3D matte vinyl collectible figure, rounded sculpted forms, expressive face, soft studio lighting and beautifully clean material rendering."
        case .clay: return "A handcrafted polymer-clay miniature figure with delicate tactile texture, rounded features, expressive eyes and gentle stop-motion charm."
        }
    }
}

public enum StudioOutfit: String, CaseIterable, Codable, Identifiable {
    case photo = "From my photo", cozy = "Cozy casual", smart = "Smart & sweet", sporty = "Sporty"
    public var id: String { rawValue }
    public var direction: String {
        switch self {
        case .photo: return "Preserve the clothing, colors and shoes in the photo."
        case .cozy: return "Dress in a soft sage sweater, cream trousers and simple sneakers."
        case .smart: return "Dress in a neat cream shirt, charcoal trousers and clean sneakers."
        case .sporty: return "Dress in a sage athletic T-shirt, dark shorts and running shoes."
        }
    }
}

public struct StudioRecipe: Codable, Equatable {
    public var subject: StudioSubject = .person
    public var style: CharacterStyle = .pixels
    public var outfit: StudioOutfit = .photo
    public var extraCute = true
    public var details = ""
    public var detailed = true
    public var seed = 42
    public init() {}
    public var portraitPrompt: String {
        if subject != .person {
            return """
            Create ONE original adorable full-body \(subject == .cat ? "cream and apricot kitten with a little striped tail, tiny pink nose and mint bandana" : "caramel and cream puppy with soft floppy ears, tiny brown nose and lavender bandana") desktop companion. \(style.direction)
            Apply the selected material and illustration style to this animal, preserving recognizable animal anatomy, paws, muzzle, ears and tail. \(extraCute ? "Slightly oversized head, bright expressive eyes, rounded tiny body, subtle blush and a gentle smile." : "Balanced miniature animal proportions with a warm gentle expression.")
            Front-facing, entire animal visible, centered with generous empty margins. A single solid pale gray background for foreground extraction. No scene, text, logos, watermark, floor or cast shadow. Additional preferences: \(details.prefix(600)).
            """
        }
        return """
        Transform the person in the reference photo into ONE adorable full-body miniature desktop companion. \(style.direction)
        Preserve recognizable facial structure, skin tone, hairstyle, hairline, facial hair and distinctive features visible in the photo. Keep only accessories visibly present in the photo; do not invent new accessories. Keep their identity rather than making a generic face. \(extraCute ? "A slightly oversized head, small rounded body, bright expressive eyes, subtle blush, warm smile and relaxed little hands." : "Balanced miniature proportions, natural stylized eyes, a gentle smile and relaxed hands.")
        \(outfit.direction) No earphones or headphones in this resting portrait. Front-facing, standing, entire body visible, centered with generous empty margins. A single solid pale gray background for clean foreground extraction. No scene, props, text, watermark, floor or cast shadow.
        Additional preferences: \(details.trimmingCharacters(in: .whitespacesAndNewlines).prefix(600)).
        """
    }
    public func actionPrompt(_ action: CharacterAction) -> String {
        """
        Create ONE six-frame animation sprite sheet of the exact canonical character in the reference. \(style.direction)
        Exactly 3 columns and 2 rows, read left to right then top to bottom, equal 512x512 cells, total 1536x1024. A single complete character in each cell, identical size, identity, face, hair, skin tone and clothing. Keep a consistent baseline. Furniture fits entirely inside its cell. No grid lines or labels.
        Action: \(action.direction)
        \(subject == .person ? "Preserve the approved person's likeness." : "Keep this an animal character with paws, ears, muzzle and tail, never a human. Adapt gestures and props to cute animal motions.")
        All six frames show ONLY this action: \(action == .giggle ? "continuous expressive giggling, paws or hands tucked close throughout, with a seamless loop and no neutral recovery" : action == .dragged ? "held in the air throughout, following the exact six swing and blink poses above, with no landing" : "anticipation, progressive motion, expression peak and gentle recovery"). Keep only the props needed for this specific action. Do not add unrelated accessories. Single solid pale gray background with no cast shadows for foreground extraction. No extra characters, captions or watermark.
        """
    }
}
