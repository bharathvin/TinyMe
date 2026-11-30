import SwiftUI

struct SleepyZzz: View {
    let time: Double
    let still: Bool
    var body: some View {
        ZStack {
            if still {
                Text("z z z").font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color.purple.opacity(0.55)).offset(x: 48, y: -60)
            } else {
                ForEach(0..<4) { index in
                    let phase = (max(0, time) * 0.24 + Double(index) / 4).truncatingRemainder(dividingBy: 1)
                    Text("z").font(.system(size: 9 + phase * 7, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color(red: 0.55, green: 0.43, blue: 0.70).opacity(sin(phase * .pi) * 0.7))
                        .rotationEffect(.degrees(-8 + phase * 16))
                        .offset(x: 38 + phase * 27 + sin(phase * .pi * 2) * 3, y: -30 - phase * 65)
                }
            }
        }.frame(width: 210, height: 205).allowsHitTesting(false).accessibilityHidden(true)
    }
}
