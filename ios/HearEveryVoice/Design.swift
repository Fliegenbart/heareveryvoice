import SwiftUI

extension Color {
    init(hex: Int) {
        self.init(red: Double(hex >> 16 & 255) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255)
    }
    static let ink = Color(hex: 0x311C22)
    static let wine = Color(hex: 0x821F39)
    static let muted = Color(hex: 0x6B5C5D)
    static let paper = Color(hex: 0xFAF8F2)
    static let line = Color(hex: 0xE4DAD3)
    static let mist = Color(hex: 0xF1ECE5)
    static let ivory = Color(hex: 0xFFF4DC)
}

extension Voice {
    var light: Color { Color(hex: [0xFFD978, 0xFF9A78, 0x86D3D6, 0xF7F1EC][rawValue]) }
    var dark: Color { Color(hex: [0x98621B, 0xAD442C, 0x196F76, 0x615378][rawValue]) }
    var tint: Color { Color(hex: [0xFAEBCB, 0xFCE1D5, 0xDCEFEA, 0xEEE8F2][rawValue]) }
}

extension Font {
    static func book(_ size: CGFloat, _ weight: Font.Weight = .medium) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }
}

struct Velvet: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: 0x510E24), Color(hex: 0x8B2039), Color(hex: 0x550C28)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            RadialGradient(colors: [Color(hex: 0xCB3F3C).opacity(0.55), .clear], center: .init(x: 0.18, y: 0.58),
                           startRadius: 0, endRadius: 330)
        }.accessibilityHidden(true)
    }
}

struct Mark: View {
    var body: some View {
        HStack(spacing: 3) {
            ForEach(Voice.allCases) { v in
                Capsule().fill(v.light).frame(width: 4, height: [15, 25, 21, 12][v.id])
                    .offset(y: [1, -3, 3, 1][v.id])
            }
        }.rotationEffect(.degrees(12)).accessibilityHidden(true)
    }
}

struct Tapestry: View {
    var highlighted: Voice?
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 24, paused: highlighted == nil || reduceMotion)) { timeline in
            let t = highlighted == nil || reduceMotion ? 0 : timeline.date.timeIntervalSinceReferenceDate
            Canvas { context, size in
                // Each pair of cubic outlines describes one woven voice.
                let ribbons: [[Double]] = [
                    [0.51, 0.17, 0.94, 0.86, 0.49, 0.20, 0.14, 0.54, 0.73, 0.14],
                    [0.24, 0.71, 0.02, 0.31, 0.56, 1.08, 0.77, 0.41, 0.74, 0.92],
                    [0.83, 0.89, 0.54, 0.41, 0.31, 0.04, 0.39, 0.68, 0.04, 0.01],
                    [0.62, 0.05, 0.39, 0.59, 0.65, 0.99, 0.23, 0.17, 0.98, 0.50]
                ]
                for v in [Voice.bass, .tenor, .alto, .soprano] {
                    let r = ribbons[v.id]
                    let active = highlighted == v
                    let intensity = highlighted == nil || active ? 1.0 : 0.32
                    let wave = active ? sin(t * 3.5) * 0.066 : 0
                    let count = v == .bass ? 17 : 32
                    for i in 0...count {
                        let f = Double(i) / Double(count)
                        func point(_ x: Double, _ k: Int, _ variation: Double) -> CGPoint {
                            let arc = sin(Double(k) * 1.38 + Double(v.id) + 1.9) * variation
                            let dy = (f - 0.5) * arc + wave * cos(x * 13 + f)
                            return CGPoint(x: x * size.width, y: (r[k] + dy) * size.height)
                        }
                        var path = Path()
                        path.move(to: point(-0.15, 0, 0.45))
                        path.addCurve(to: point(0.30, 3, 0.29), control1: point(0.07, 1, 0.55), control2: point(0.12 + f * 0.05, 2, 0.8))
                        path.addCurve(to: point(0.68, 6, 0.19), control1: point(0.45, 4, 0.49), control2: point(0.54 + f * 0.06, 5, 0.41))
                        path.addCurve(to: point(1.09, 9, 0.46), control1: point(0.81, 7, 0.53), control2: point(0.92 - f * 0.04, 8, 0.69))
                        let edge = i == 0 || i == count
                        let alpha = edge ? 0.88 : 0.19 + pow(abs(f * 2 - 1), 2) * 0.33
                        context.stroke(path, with: .color(v.light.opacity(alpha * intensity)), lineWidth: edge ? 1 : 0.48)
                    }
                }
                for n in 1...115 {
                    let x = sin(Double(n) * 405.9) * 0.5 + 0.5
                    let y = cos(Double(n) * 21.3) * 0.39 + 0.5
                    let d = n.isMultiple(of: 9) ? 2.3 : 1.0
                    context.fill(Path(ellipseIn: CGRect(x: x * size.width, y: y * size.height, width: d, height: d)),
                                 with: .color(.ivory.opacity(n.isMultiple(of: 9) ? 0.7 : 0.32)))
                }
            }
        }.accessibilityHidden(true)
    }
}

struct Filled: ButtonStyle {
    var secondary = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.system(.headline, design: .default, weight: .semibold))
            .frame(maxWidth: .infinity, minHeight: 55)
            .foregroundStyle(secondary ? Color.wine : Color.white)
            .background(secondary ? Color.wine.opacity(0.09) : Color.wine, in: Capsule())
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

struct GlassCircle: View {
    let name: String
    init(_ name: String) { self.name = name }
    var body: some View {
        Image(systemName: name).font(.system(size: 17, weight: .medium))
            .frame(width: 38, height: 38)
            .background(.white.opacity(0.1), in: Circle())
            .overlay(Circle().strokeBorder(.white.opacity(0.19)))
            .frame(width: 44, height: 44)
    }
}

struct PrimaryAction: View {
    let title: String
    var symbol: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) { Image(systemName: symbol); Text(title) }
        }.buttonStyle(Filled())
    }
}
