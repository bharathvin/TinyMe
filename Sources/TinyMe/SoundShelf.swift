import SwiftUI
import RoutineCore

struct SoundShelf: View {
    @ObservedObject var model: CompanionModel
    @State private var playing: String?
    @State private var sampleID = UUID()
    private var muted: Bool { !model.preferences.interactionSounds || model.isQuiet || (model.preferences.muteDuringFocus && model.focusEnd != nil) }
    private var accent: Color { model.preferences.accent.color }

    private func play(_ sound: CompanionSound, _ label: String) {
        guard !muted, model.preferences.volume > 0 else { return }
        let id = UUID()
        sampleID = id; playing = label
        model.previewSound?(sound, model.preferences.soundStyle)
        DispatchQueue.main.asyncAfter(deadline: .now() + (sound == .sleepy || sound == .teary ? 1.35 : 0.7)) {
            if id == sampleID { playing = nil }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                Image(systemName: "waveform").foregroundStyle(accent)
                Text("Sound style").font(.system(size: 17, weight: .bold, design: .rounded))
                Spacer()
                Image(systemName: model.preferences.volume == 0 ? "speaker.slash.fill" : "speaker.wave.2.fill").foregroundStyle(accent)
                Slider(value: $model.preferences.volume, in: 0...1, step: 0.05).frame(width: 136).accessibilityLabel("Sound volume")
                Text(model.preferences.volume.formatted(.percent.precision(.fractionLength(0)))).font(.system(size: 12, weight: .medium, design: .rounded)).monospacedDigit().frame(width: 38)
            }
            HStack(spacing: 10) {
                styleChoice(.mochi, "heart.fill", "Soft little coos", Color(red: 1, green: 0.91, blue: 0.93), Color(red: 0.84, green: 0.28, blue: 0.44))
                styleChoice(.dew, "drop.fill", "Bubbly pops", Color(red: 0.87, green: 0.95, blue: 1), Color(red: 0.18, green: 0.52, blue: 0.79))
                styleChoice(.musicBox, "music.note.list", "Bell-like notes", TinyPalette.lilac, Color(red: 0.47, green: 0.32, blue: 0.72))
            }
            HStack(spacing: 6) {
                sample("Pickup", .pickup)
                sample("Landing", .landing)
                sample("Giggle", .giggle)
                sample("Tears", .teary)
                sample("Sleep", .sleepy)
                sample("Nudge", .nudge)
            }.disabled(muted || model.preferences.volume == 0)
            if muted || model.preferences.volume == 0 {
                Text(!model.preferences.interactionSounds ? "Turn on Tiny sound effects to try the sounds." : muted ? "Sound previews are paused during quiet time or quiet focus." : "Turn up the volume to hear a preview.").font(.caption).foregroundStyle(TinyPalette.muted)
            }
        }
        .padding(18).background(.white, in: RoundedRectangle(cornerRadius: 21)).overlay(RoundedRectangle(cornerRadius: 21).stroke(TinyPalette.ink.opacity(0.07)))
    }

    private func styleChoice(_ style: SoundStyle, _ symbol: String, _ detail: String, _ tint: Color, _ color: Color) -> some View {
        let selected = model.preferences.soundStyle == style
        return Button {
            model.preferences.soundStyle = style
            play(.landing, style.rawValue)
        } label: {
            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Image(systemName: symbol).font(.system(size: 17)).foregroundStyle(color)
                    Spacer()
                    if selected { Image(systemName: "checkmark.circle.fill").foregroundStyle(color, .white) }
                }.padding(.bottom, 3)
                Text(style.rawValue).font(.system(size: 15, weight: .bold, design: .rounded))
                Text(detail).font(.system(size: 12, design: .rounded)).foregroundStyle(TinyPalette.ink.opacity(0.75))
            }.padding(14).frame(maxWidth: .infinity, alignment: .leading)
                .background(tint, in: RoundedRectangle(cornerRadius: 16))
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(color.opacity(selected ? 0.8 : 0), lineWidth: 1.5))
                .contentShape(Rectangle())
        }.buttonStyle(.plain).help("Choose and preview " + style.rawValue).accessibilityAddTraits(selected ? .isSelected : [])
    }
    private func sample(_ title: String, _ sound: CompanionSound) -> some View {
        Button { play(sound, title) } label: {
            HStack(spacing: 5) {
                Image(systemName: playing == title ? "waveform" : "play.fill").font(.system(size: 9))
                Text(title).font(.system(size: 12, weight: .medium, design: .rounded))
            }.frame(maxWidth: .infinity).frame(height: 31).foregroundStyle(playing == title ? .white : accent)
                .background(accent.opacity(playing == title ? 1 : 0.08), in: Capsule())
                .contentShape(Rectangle())
        }.buttonStyle(.plain).accessibilityLabel("Preview " + title)
    }
}
