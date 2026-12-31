import SwiftUI

enum WordStyle: String, Codable, CaseIterable {
    case sticker, vinyl, fan, mixed, mountain, stars, print, shuffle

    var label: String {
        switch self {
        case .sticker: "涂鸦贴纸"
        case .vinyl: "黑胶唱片"
        case .fan: "折扇"
        case .shuffle: "每批随机"
        case .mountain: "山水笺"
        case .stars: "星夜图"
        case .print: "套色版画"
        case .mixed: "混搭"
        }
    }

    static let individual: [Self] = [.sticker, .vinyl, .fan, .mountain, .stars, .print]
    func resolved(at slot: Int) -> Self {
        if self == .mixed { return Self.individual[slot % Self.individual.count] }
        return self
    }

    var size: CGSize {
        switch self {
        case .sticker: CGSize(width: 356, height: 244)
        case .vinyl: CGSize(width: 306, height: 306)
        case .fan: CGSize(width: 404, height: 294)
        default: CGSize(width: 328, height: 224)
        }
    }

    var paper: Color {
        switch self {
        case .vinyl: Color(hex: 0x241E33)
        case .sticker: Color(hex: 0xF8EF55)
        case .fan: Color(hex: 0xFFF1CE)
        case .stars: Color(hex: 0x14223C)
        case .print: Color(hex: 0xFFF0D6)
        default: Color(hex: 0xF8F6EB)
        }
    }
    var ink: Color {
        switch self {
        case .stars, .vinyl: Color(hex: 0xF4F4FF)
        case .sticker: Color(hex: 0x29204F)
        case .fan: Color(hex: 0x472E21)
        case .print: Color(hex: 0x2D2034)
        default: Color(hex: 0x213B34)
        }
    }
    var accent: Color {
        switch self {
        case .vinyl: Color(hex: 0xFFADC1)
        case .fan: Color(hex: 0x992F19)
        case .sticker: Color(hex: 0x402594)
        case .stars: Color(hex: 0xF9CB80)
        case .print: Color(hex: 0xA13219)
        default: Color(hex: 0x336458)
        }
    }
    var titleFont: NSFont {
        switch self {
        case .stars: NSFont.systemFont(ofSize: 25, weight: .medium)
        case .print, .sticker: NSFont.systemFont(ofSize: 25, weight: .heavy)
        case .vinyl: NSFont.systemFont(ofSize: 22, weight: .bold)
        default: NSFont(name: "Songti SC Bold", size: 26) ?? .systemFont(ofSize: 25, weight: .semibold)
        }
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(red: Double(hex >> 16) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255)
    }
}

/// A stable miniature for each concept, also used by the appearance chooser.
/// Drawing coordinates use a 128 × 96 artboard.
struct WordIllustration: View {
    let style: WordStyle
    let seed: Int

    var body: some View {
        Canvas { context, size in
            context.scaleBy(x: size.width / 128, y: size.height / 96)
            switch style {
            case .mountain: mountains(context)
            case .stars: constellation(context)
            case .print: printBlocks(context)
            default: break
            }
        }.accessibilityHidden(true).allowsHitTesting(false)
    }

    private func mountains(_ context: GraphicsContext) {
        let phase = Double(seed % 23)
        let sunX = 52 + Double(seed % 39)
        context.fill(Path(ellipseIn: CGRect(x: sunX, y: 11, width: 22, height: 22)), with: .color(Color(hex: 0xDC6848)))
        // Ink ridgelines disappear into mist at the foot of each range.
        for (i, hex) in [0xA1B6AB, 0x608A80, 0x24574E].enumerated() {
            let base = Double(51 + i * 13)
            let start = i * 18
            var ridge = Path()
            ridge.move(to: CGPoint(x: start, y: 88))
            for x in start...128 {
                let t = Double(x - start)
                let peaks = 15 + 9 * sin(t * 0.079 + phase + Double(i)) + 5 * sin(t * 0.143 + phase)
                let noise = sin(t * 1.21) + 1.4 * sin(t * 0.53) + 0.7 * sin(t * 2.95)
                let y = base + 14 - min(1, t / 38) * (peaks + noise + t * 0.13)
                ridge.addLine(to: CGPoint(x: Double(x), y: y))
            }
            ridge.addLine(to: CGPoint(x: 128, y: 90))
            ridge.closeSubpath()
            let color = Color(hex: UInt32(hex))
            context.fill(ridge, with: .linearGradient(Gradient(colors: [color, color.opacity(0.66), color.opacity(0)]),
                startPoint: CGPoint(x: 0, y: base - 22), endPoint: CGPoint(x: 0, y: base + 14)))
        }
        for i in 0...2 {
            let x = Double(22 + 9 * i), y = i == 1 ? 22.0 : Double(26 + 2 * i)
            var bird = Path()
            bird.move(to: CGPoint(x: x-4, y: y-1))
            bird.addQuadCurve(to: CGPoint(x: x, y: y+1), control: CGPoint(x: x-1, y: y-1))
            bird.addQuadCurve(to: CGPoint(x: x+4, y: y-2), control: CGPoint(x: x+1, y: y-2))
            context.stroke(bird, with: .color(style.ink.opacity(0.8)), lineWidth: 0.9)
        }
        // Distant boat and broken waterlines.
        let hull = Path { p in
            p.move(to: CGPoint(x: 60,y: 79)); p.addLine(to: CGPoint(x: 76,y: 79))
            p.addLine(to: CGPoint(x: 73,y: 81)); p.addLine(to: CGPoint(x: 63,y: 81))
            p.move(to: CGPoint(x: 68,y: 78)); p.addLine(to: CGPoint(x: 68,y: 68))
            p.addLine(to: CGPoint(x: 73,y: 78))
        }
        context.fill(hull, with: .color(style.ink))
        for i in 0..<8 {
            let x = Double(25 + i * 31 % 77), width = Double(8 + i * 11 % 27)
            let line = CGRect(x: x, y: Double(81 + i), width: width, height: 0.55)
            context.fill(Path(line), with: .color(style.accent.opacity(0.38)))
        }
    }

    private func constellation(_ context: GraphicsContext) {
        let gold = style.accent, blue = Color(hex: 0x9DBDFA)
        for i in 0..<58 {
            let x = (37 * i + seed) % 123, y = (i * i * 3 + 17 * i + seed) % 87
            let d = i % 7 == 0 ? 1.7 : 0.85
            context.fill(Path(ellipseIn: CGRect(x: Double(x), y: Double(y), width: d, height: d)),
                         with: .color(.white.opacity(0.56)))
        }
        var chart = context
        chart.translateBy(x: 81, y: 40)
        chart.rotate(by: .degrees(-22))
        for radius in [30.0, 44, 58] {
            let ring = CGRect(x: -radius, y: -radius * 0.68, width: radius * 2, height: radius * 1.36)
            chart.stroke(Path(ellipseIn: ring), with: .color(blue.opacity(0.38)),
                         style: StrokeStyle(lineWidth: 0.6, dash: radius == 44 ? [2,3] : []))
        }
        var line = Path()
        for i in 0..<6 {
            let x = Double(15 + 19 * i)
            let y = 43 + 20 * sin(Double(seed % 31) + Double(i) * 1.92)
            if i == 0 { line.move(to: CGPoint(x: x,y: y)) }
            else { line.addLine(to: CGPoint(x: x,y: y)) }
            var star = Path()
            let r = i == 3 ? 8.0 : 3.6
            for j in 0..<8 {
                let a = Double(j) * .pi / 4, d = j.isMultiple(of: 2) ? r : r * 0.28
                let point = CGPoint(x: x + cos(a) * d, y: y + sin(a) * d)
                if j == 0 { star.move(to: point) } else { star.addLine(to: point) }
            }
            context.fill(star, with: .color(i.isMultiple(of: 2) ? .white : gold))
        }
        context.stroke(line, with: .color(gold.opacity(0.8)), lineWidth: 0.8)
    }

    private func printBlocks(_ context: GraphicsContext) {
        let inks: [Color] = [Color(hex: 0xF2542F), Color(hex: 0xFFB521), Color(hex: 0x3348AD), Color(hex: 0x176D60)]
        let colors = (0..<4).map { inks[($0 + seed) % 4] }
        var stamp = context
        stamp.translateBy(x: 79, y: 41)
        stamp.rotate(by: .degrees(Double(seed % 25) - 12))
        for i in 0..<4 {
            var tile = stamp
            tile.rotate(by: .degrees(Double(i * 90)))
            switch (i + seed) % 4 {
            case 0:
                for j in 0..<6 {
                    tile.fill(Path(CGRect(x: 1 + j*6, y: 1, width: 3, height: 36)), with: .color(colors[i]))
                }
            case 1:
                tile.fill(Path(ellipseIn: CGRect(x: 1, y: 1, width: 36, height: 36)), with: .color(colors[i]))
                tile.fill(Path(ellipseIn: CGRect(x: 11, y: 11, width: 16, height: 16)), with: .color(style.paper))
            case 2:
                var petal = Path()
                petal.move(to: CGPoint(x: 1,y: 1))
                petal.addQuadCurve(to: CGPoint(x: 37,y: 37), control: CGPoint(x: 37,y: 1))
                petal.addQuadCurve(to: CGPoint(x: 1,y: 1), control: CGPoint(x: 1,y: 37))
                tile.fill(petal, with: .color(colors[i]))
            default:
                for r in [9.0, 20, 31] {
                    var arc = Path()
                    arc.addArc(center: CGPoint(x: 1,y: 1), radius: r, startAngle: .zero, endAngle: .degrees(90), clockwise: false)
                    tile.stroke(arc, with: .color(colors[i]), lineWidth: 7)
                }
            }
        }
    }
}
