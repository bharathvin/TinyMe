import SwiftUI

struct SleepyZzz: View {
    let time: Double
    let still: Bool
    var body: some View {
        ZStack {
            if still {
                Text("z z z").font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color.indigo.opacity(0.95)).offset(x: 48, y: -60)
            } else {
                ForEach(0..<4) { index in
                    let phase = (max(0, time) * 0.24 + Double(index) / 4).truncatingRemainder(dividingBy: 1)
                    Text("z").font(.system(size: 10 + phase * 9, weight: .bold, design: .rounded))
                        .foregroundStyle(Color(red: 0.59, green: 0.46, blue: 0.86))
                        .shadow(color: .white, radius: 1.2).shadow(color: .white, radius: 1)
                        .opacity(min(1, sin(phase * .pi) * 1.25))
                        .rotationEffect(.degrees(-8 + phase * 16))
                        .offset(x: 38 + phase * 27 + sin(phase * .pi * 2) * 3, y: -30 - phase * 65)
                }
            }
        }.frame(width: 210, height: 205).allowsHitTesting(false).accessibilityHidden(true)
    }
}
