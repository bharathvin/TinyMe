import Foundation

public enum AccentTheme: String, Codable, CaseIterable, Identifiable {
    case lavender, sage, peach, sky
    public var id: String { rawValue }
}

public enum WalkLength: String, Codable, CaseIterable, Identifiable {
    case short, long
    public var id: String { rawValue }
    public var title: String { self == .long ? "Long walks" : "Little strolls" }
}

public struct CompanionPreferences: Codable, Equatable {
    public var nickname = "TinyMe"
    public var characterScale = 1.0
    public var opacity = 1.0
    public var wandering = true
    public var walkLength: WalkLength = .long
    public var playfulMoments = true
    public var petting = true
    public var friendship = false
    public var friendPet = "dog"
    public var sharedPlay = true
    public var walkSpeed = 30.0
    public var reduceMotion = false
    public var idleBubbles = true
    public var greeting = "Hey 👋"
    public static let defaultPickup = "Up we go!"
    public var pickup = Self.defaultPickup
    public var interactionSounds = true
    public var soundStyle = SoundStyle.mochi
    public var reminderChime = true
    public var hoverGiggles = true
    public var sleepSounds = true
    public var dropReactions = true
    public var greetingSound = true
    public var greetingTune = GreetingTune.signature
    public var volume = 0.35
    public var customSoundPath: String?
    public var petSoundPath: String?

    public func greetingClip(for pet: BuiltinNeighbor?) -> String? {
        pet == nil ? customSoundPath : petSoundPath
    }

    public var muteDuringFocus = true
    public var quietHours = false
    public var quietStart = 22 * 60
    public var quietEnd = 8 * 60
    public var snoozeMinutes = 10
    public var keepAbove = true
    public var allDesktops = true
    public var showName = true
    public var accent: AccentTheme = .lavender
    public init() {}

    public func isQuiet(at date: Date, calendar: Calendar = .current) -> Bool {
        guard quietHours, quietStart != quietEnd else { return false }
        let minute = calendar.component(.hour, from: date) * 60 + calendar.component(.minute, from: date)
        return quietStart < quietEnd ? (minute >= quietStart && minute < quietEnd) : (minute >= quietStart || minute < quietEnd)
    }

    public mutating func normalize() {
        characterScale = characterScale.isFinite ? min(1.4, max(0.65, characterScale)) : 1
        opacity = opacity.isFinite ? min(1, max(0.4, opacity)) : 1
        walkSpeed = walkSpeed.isFinite ? min(55, max(15, walkSpeed)) : 30
        volume = volume.isFinite ? min(1, max(0, volume)) : 0.35
        quietStart = min(1439, max(0, quietStart)); quietEnd = min(1439, max(0, quietEnd))
        if ![5, 10, 15, 30].contains(snoozeMinutes) { snoozeMinutes = 10 }
        if !["cat", "dog"].contains(friendPet) { friendPet = "dog" }
        if ["Whee! ✨", "Whoa… feet off the floor! ✧", "Eep! ✧"].contains(pickup) { pickup = Self.defaultPickup }
        nickname = String(nickname.prefix(24))
        greeting = String(greeting.prefix(100)); pickup = String(pickup.prefix(100))
    }

    private enum CodingKeys: String, CodingKey {
        case soundStyle, reminderChime, hoverGiggles, greetingTune
        case nickname, characterScale, opacity, wandering, walkLength, playfulMoments, petting, friendship, friendPet, sharedPlay, walkSpeed, reduceMotion, idleBubbles, greeting, pickup
        case interactionSounds, sleepSounds, dropReactions, greetingSound, volume, customSoundPath, petSoundPath, muteDuringFocus, quietHours, quietStart, quietEnd, snoozeMinutes
        case keepAbove, allDesktops, showName, accent
    }
    private enum LegacyKey: String, CodingKey { case chirpGreeting }
    public init(from decoder: Decoder) throws {
        self.init()
        let c = try decoder.container(keyedBy: CodingKeys.self)
        soundStyle = SoundStyle(rawValue: try c.decodeIfPresent(String.self, forKey: .soundStyle) ?? "") ?? .mochi
        reminderChime = try c.decodeIfPresent(Bool.self, forKey: .reminderChime) ?? reminderChime
        hoverGiggles = try c.decodeIfPresent(Bool.self, forKey: .hoverGiggles) ?? hoverGiggles
        nickname = try c.decodeIfPresent(String.self, forKey: .nickname) ?? nickname
        characterScale = try c.decodeIfPresent(Double.self, forKey: .characterScale) ?? characterScale
        opacity = try c.decodeIfPresent(Double.self, forKey: .opacity) ?? opacity
        wandering = try c.decodeIfPresent(Bool.self, forKey: .wandering) ?? wandering
        walkLength = WalkLength(rawValue: try c.decodeIfPresent(String.self, forKey: .walkLength) ?? "") ?? .long
        playfulMoments = try c.decodeIfPresent(Bool.self, forKey: .playfulMoments) ?? playfulMoments
        petting = try c.decodeIfPresent(Bool.self, forKey: .petting) ?? petting
        friendship = try c.decodeIfPresent(Bool.self, forKey: .friendship) ?? friendship
        friendPet = try c.decodeIfPresent(String.self, forKey: .friendPet) ?? friendPet
        sharedPlay = try c.decodeIfPresent(Bool.self, forKey: .sharedPlay) ?? sharedPlay
        walkSpeed = try c.decodeIfPresent(Double.self, forKey: .walkSpeed) ?? walkSpeed
        reduceMotion = try c.decodeIfPresent(Bool.self, forKey: .reduceMotion) ?? reduceMotion
        idleBubbles = try c.decodeIfPresent(Bool.self, forKey: .idleBubbles) ?? idleBubbles
        greeting = try c.decodeIfPresent(String.self, forKey: .greeting) ?? greeting
        pickup = try c.decodeIfPresent(String.self, forKey: .pickup) ?? pickup
        interactionSounds = try c.decodeIfPresent(Bool.self, forKey: .interactionSounds) ?? interactionSounds
        sleepSounds = try c.decodeIfPresent(Bool.self, forKey: .sleepSounds) ?? sleepSounds
        dropReactions = try c.decodeIfPresent(Bool.self, forKey: .dropReactions) ?? dropReactions
        let old = try decoder.container(keyedBy: LegacyKey.self)
        let legacyChirp = try old.decodeIfPresent(Bool.self, forKey: .chirpGreeting) ?? false
        greetingTune = GreetingTune(rawValue: try c.decodeIfPresent(String.self, forKey: .greetingTune) ?? "") ?? (legacyChirp ? .pip : .signature)
        greetingSound = try c.decodeIfPresent(Bool.self, forKey: .greetingSound) ?? greetingSound
        volume = try c.decodeIfPresent(Double.self, forKey: .volume) ?? volume
        customSoundPath = try c.decodeIfPresent(String.self, forKey: .customSoundPath)
        petSoundPath = try c.decodeIfPresent(String.self, forKey: .petSoundPath)
        muteDuringFocus = try c.decodeIfPresent(Bool.self, forKey: .muteDuringFocus) ?? muteDuringFocus
        quietHours = try c.decodeIfPresent(Bool.self, forKey: .quietHours) ?? quietHours
        quietStart = try c.decodeIfPresent(Int.self, forKey: .quietStart) ?? quietStart
        quietEnd = try c.decodeIfPresent(Int.self, forKey: .quietEnd) ?? quietEnd
        snoozeMinutes = try c.decodeIfPresent(Int.self, forKey: .snoozeMinutes) ?? snoozeMinutes
        keepAbove = try c.decodeIfPresent(Bool.self, forKey: .keepAbove) ?? keepAbove
        allDesktops = try c.decodeIfPresent(Bool.self, forKey: .allDesktops) ?? allDesktops
        showName = try c.decodeIfPresent(Bool.self, forKey: .showName) ?? showName
        accent = AccentTheme(rawValue: try c.decodeIfPresent(String.self, forKey: .accent) ?? "") ?? .lavender
        normalize()
    }
}
