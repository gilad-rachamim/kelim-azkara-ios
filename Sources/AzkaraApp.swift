import SwiftUI

extension Color {
    private static func dyn(_ light: UInt32, _ dark: UInt32) -> Color {
        Color(uiColor: UIColor { t in
            let v = t.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: CGFloat((v >> 16) & 255) / 255, green: CGFloat((v >> 8) & 255) / 255, blue: CGFloat(v & 255) / 255, alpha: 1)
        })
    }
    static let stone = dyn(0xEFEBE3, 0x111216)    // אבן ירושלמית
    static let slab = dyn(0xFCFAF6, 0x1C1E24)
    static let ink = dyn(0x25272D, 0xECE9E2)
    static let faded = dyn(0x6B6A66, 0x9D9C99)
    static let slate = dyn(0x44536B, 0xAFC0DC)    // צפחה: קווים וכפתורים
    static let flame = Color(red: 0.95, green: 0.62, blue: 0.18)
    static let night = Color(red: 0.09, green: 0.10, blue: 0.13)
}

@main
struct AzkaraApp: App {
    @StateObject private var store = Store()
    @Environment(\.scenePhase) private var phase

    init() { TestHooks.reset() }

    var body: some Scene {
        WindowGroup {
            TimelineScreen()
                .pendingProbe()
                .environmentObject(store)
                .environment(\.layoutDirection, .rightToLeft)
                .environment(\.locale, Locale(identifier: "he_IL"))
                .tint(.slate)
                .onChange(of: phase) { _, p in if p == .active { store.reschedule() } }
        }
    }
}

/// נר נשמה: כוס זכוכית ולהבה שנעה. כשהוא כבוי נשאר רק הפתיל.
struct Candle: View {
    var lit: Bool
    var size: CGFloat = 40

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: !lit)) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            let sway = CGFloat(sin(t * 3.1) * 0.035 + sin(t * 7.7) * 0.02)
            ZStack(alignment: .bottom) {
                if lit {
                    Circle()
                        .fill(RadialGradient(colors: [.flame.opacity(0.45), .clear], center: .center, startRadius: 0, endRadius: size * 0.9))
                        .frame(width: size * 1.8, height: size * 1.8)
                        .offset(y: -size * 0.05)
                }
                RoundedRectangle(cornerRadius: size * 0.09)
                    .fill(LinearGradient(colors: [Color(white: 0.97), Color(white: 0.80)], startPoint: .leading, endPoint: .trailing))
                    .frame(width: size * 0.56, height: size * 0.62)
                    .overlay(RoundedRectangle(cornerRadius: size * 0.09).stroke(Color.faded.opacity(0.5), lineWidth: 1))
                Capsule().fill(Color(white: 0.25))
                    .frame(width: max(1.5, size * 0.035), height: size * 0.14)
                    .offset(y: -size * 0.60)
                if lit {
                    FlameShape()
                        .fill(LinearGradient(colors: [.white, .yellow, .flame], startPoint: .bottom, endPoint: .top))
                        .frame(width: size * 0.24, height: size * (0.44 + sway))
                        .rotationEffect(.degrees(Double(sway) * 60), anchor: .bottom)
                        .offset(y: -size * 0.70)
                }
            }
            .frame(width: size, height: size * 1.2, alignment: .bottom)
        }
        .accessibilityHidden(true)
    }
}

struct FlameShape: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.midX, y: r.minY))
        p.addCurve(to: CGPoint(x: r.midX, y: r.maxY), control1: CGPoint(x: r.midX + r.width * 0.2, y: r.minY + r.height * 0.35), control2: CGPoint(x: r.maxX + r.width * 0.35, y: r.maxY))
        p.addCurve(to: CGPoint(x: r.midX, y: r.minY), control1: CGPoint(x: r.minX - r.width * 0.35, y: r.maxY), control2: CGPoint(x: r.midX - r.width * 0.2, y: r.minY + r.height * 0.35))
        return p
    }
}
