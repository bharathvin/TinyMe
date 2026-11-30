import Foundation

public enum BuiltinNeighbor: String, CaseIterable, Identifiable {
    case cat, dog, bunny, fox
    public var id: String { rawValue }
    public var name: String {
        switch self { case .cat: return "Apricot"; case .dog: return "Pippin"; case .bunny: return "Clover"; case .fox: return "Juniper" }
    }
    public var kind: String {
        switch self { case .cat: return "Little cat"; case .dog: return "Little dog"; case .bunny: return "Little bunny"; case .fox: return "Little fox" }
    }
    public var note: String {
        switch self {
        case .cat: return "A curious little daydreamer. Always ready for a gentle pat."
        case .dog: return "Your cheerful sidekick, with a tail full of good news."
        case .bunny: return "Soft ears, small hops, and the sweetest quiet company."
        case .fox: return "A bright-eyed explorer with a soft spot for tiny adventures."
        }
    }
    public var resourcePrefix: String { "default-" + rawValue }
    public static let animationSuffixes = ["", "-walk", "-happy", "-giggle", "-dragged", "-teary", "-sleep", "-wave"]
    public static func saved(_ value: String) -> Self { Self(rawValue: value) ?? .cat }
    public func matches(_ query: String) -> Bool {
        query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || (name + " " + kind + " " + note).localizedCaseInsensitiveContains(query.trimmingCharacters(in: .whitespacesAndNewlines))
    }
}
