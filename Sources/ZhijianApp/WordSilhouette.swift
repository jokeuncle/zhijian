import SwiftUI

/// The clear parts of each panel are outside its painted outline.
struct WordSilhouette: View {
    let style: WordStyle
    let seed: Int

    var body: some View {
        Canvas { context, size in
            context.scaleBy(x: size.width / style.size.width, y: size.height / style.size.height)
            switch style {
            case .sticker: sticker(context)
            case .vinyl: vinyl(context)
            case .fan: fan(context)
            default: break
            }
        }.accessibilityHidden(true).allowsHitTesting(false)
    }

    private func sticker(_ c: GraphicsContext) {
        let outline = Path { p in
            p.move(to: CGPoint(x: 18, y: 59))
            p.addQuadCurve(to: CGPoint(x: 55, y: 23), control: CGPoint(x: 7, y: 21))
            p.addLine(to: CGPoint(x: 219, y: 14))
            p.addQuadCurve(to: CGPoint(x: 287, y: 31), control: CGPoint(x: 263, y: 3))
            p.addQuadCurve(to: CGPoint(x: 331, y: 87), control: CGPoint(x: 348, y: 23))
            p.addQuadCurve(to: CGPoint(x: 335, y: 163), control: CGPoint(x: 353, y: 124))
            p.addQuadCurve(to: CGPoint(x: 292, y: 204), control: CGPoint(x: 356, y: 211))
            p.addLine(to: CGPoint(x: 131, y: 210))
            p.addLine(to: CGPoint(x: 85, y: 230))
            p.addLine(to: CGPoint(x: 92, y: 209))
            p.addQuadCurve(to: CGPoint(x: 19, y: 166), control: CGPoint(x: -1, y: 221))
            p.addQuadCurve(to: CGPoint(x: 18, y: 59), control: CGPoint(x: 1, y: 125))
            p.closeSubpath()
        }
        let purple = Color(hex: 0x602AE1)
        let paints: [Color] = [style.paper, Color(hex: 0x92F7C6), Color(hex: 0xFFB0DE)]
        let stroke = StrokeStyle(lineWidth: 13, lineJoin: .round)
        c.stroke(outline, with: .color(.white), style: stroke)
        var shadow = c
        shadow.translateBy(x: 3, y: 5)
        shadow.stroke(outline, with: .color(.white), style: stroke)
        shadow.fill(outline, with: .color(purple))
        c.fill(outline, with: .color(paints[seed % 3]))
        c.stroke(outline, with: .color(style.ink), style: StrokeStyle(lineWidth: 2.5, lineJoin: .round))

        var face = c
        face.translateBy(x: 295, y: 44)
        face.rotate(by: .degrees(12))
        var burst = Path()
        for n in 0..<24 {
            let theta = Double(n) * .pi / 12
            let radius = n.isMultiple(of: 2) ? 37.0 : 25.0
            let pt = CGPoint(x: cos(theta) * radius, y: sin(theta) * radius)
            if n == 0 { burst.move(to: pt) } else { burst.addLine(to: pt) }
        }
        burst.closeSubpath()
        face.stroke(burst, with: .color(.white), style: StrokeStyle(lineWidth: 9, lineJoin: .round))
        face.fill(burst, with: .color(purple))
        face.stroke(burst, with: .color(style.ink), lineWidth: 1.5)
        for x in [-8, 4] {
            face.fill(Path(ellipseIn: CGRect(x: x,y: -13,width: 5,height: 13)), with: .color(.white))
        }
        var smile = Path()
        smile.addArc(center: .zero, radius: 14, startAngle: .degrees(15), endAngle: .degrees(165), clockwise: false)
        face.stroke(smile, with: .color(.white), style: StrokeStyle(lineWidth: 3, lineCap: .round))
    }

    private func vinyl(_ c: GraphicsContext) {
        func circle(_ radius: CGFloat) -> Path {
            Path(ellipseIn: CGRect(x: 153-radius, y: 153-radius, width: 2*radius, height: 2*radius))
        }
        let black = Color(hex: 0x100F19)
        let sheen = Color(hex: 0x706885)
        let accents: [Color] = [Color(hex: 0xFC739F), Color(hex: 0x6AF7DE), Color(hex: 0xF8AE58)]
        let edge = accents[seed % accents.count]
        c.fill(circle(151), with: .conicGradient(Gradient(colors: [
            black, black, sheen, black, black, black, sheen, black, black
        ]), center: CGPoint(x: 153,y: 153), angle: .degrees(-48)))
        c.stroke(circle(151), with: .color(.white.opacity(0.55)), lineWidth: 1)
        for r in stride(from: 122, to: 151, by: 2) {
            c.stroke(circle(CGFloat(r)), with: .color(.black.opacity(0.6)), lineWidth: 1)
        }
        c.fill(circle(118), with: .color(style.paper))
        c.stroke(circle(118), with: .color(edge), lineWidth: 2)
        c.stroke(circle(113), with: .color(edge.opacity(0.3)), lineWidth: 0.7)
        for i in -11...11 {
            let h = 2 + abs(sin(Double(i) * 0.69 + Double(seed))) * Double(13 - abs(i))
            let bar = CGRect(x: 152 + Double(i * 4), y: 56 - h / 2, width: 2, height: h)
            c.fill(Path(roundedRect: bar, cornerRadius: 1), with: .color(edge))
        }
        // Machined tonearm above the grooves.
        var arm = Path()
        arm.move(to: CGPoint(x: 272, y: 32))
        arm.addLine(to: CGPoint(x: 293, y: 136))
        arm.addLine(to: CGPoint(x: 281, y: 169))
        c.stroke(arm, with: .color(black), lineWidth: 9)
        c.stroke(arm, with: .color(Color(hex: 0xD9D7D1)), lineWidth: 5)
        for r in [15, 11, 5] {
            let dial = CGRect(x: 272-r,y: 32-r,width: 2*r,height: 2*r)
            c.fill(Path(ellipseIn: dial), with: .color(r == 11 ? .gray : black))
        }
        var needle = c
        needle.translateBy(x: 280, y: 169)
        needle.rotate(by: .degrees(21))
        needle.fill(Path(roundedRect: CGRect(x: -7, y: -12, width: 14, height: 27), cornerRadius: 3), with: .color(edge))
    }

    private func fan(_ c: GraphicsContext) {
        let pivot = CGPoint(x: 202, y: 272)
        let deep = Color(hex: 0x5B3021), light = Color(hex: 0xD9974E)
        func spoke(_ i: Int, _ fraction: Double) -> CGPoint {
            let theta = Double(i - 12) * 0.082
            let r = i.isMultiple(of: 2) ? 1 : 0.979
            return CGPoint(x: 202 + sin(theta) * 233 * fraction * r,
                           y: 272 - cos(theta) * 266 * fraction * r)
        }
        for i in 0...24 {
            var rib = Path()
            rib.move(to: pivot)
            rib.addLine(to: spoke(i, 1))
            c.stroke(rib, with: .color(deep), style: StrokeStyle(lineWidth: i % 24 == 0 ? 9 : 4, lineCap: .round))
            c.stroke(rib, with: .color(light), lineWidth: 2)
        }
        for i in 0..<24 {
            var slice = Path()
            slice.move(to: spoke(i, 1))
            slice.addLine(to: spoke(i+1, 1))
            slice.addLine(to: spoke(i+1, 0.27))
            slice.addLine(to: spoke(i, 0.27))
            slice.closeSubpath()
            let paper = i.isMultiple(of: 2) ? style.paper : Color(hex: 0xF5E2BD)
            c.fill(slice, with: .color(paper))
            c.stroke(slice, with: .color(paper), lineWidth: 1)
            for f in [0.96, 0.98, 0.30] {
                var edge = Path()
                edge.move(to: spoke(i, f))
                edge.addLine(to: spoke(i+1, f))
                c.stroke(edge, with: .color(light), lineWidth: f == 0.98 ? 2 : 0.7)
            }
        }
        // Two sprays of plum blossoms follow the ribs, leaving the reading area clear.
        for sign in [-1.0, 1.0] {
            var spray = c
            spray.translateBy(x: 202, y: 272)
            spray.scaleBy(x: sign, y: 1)
            var stem = Path()
            stem.move(to: CGPoint(x: 127,y: -101))
            stem.addLine(to: CGPoint(x: 146,y: -148))
            stem.addLine(to: CGPoint(x: 130,y: -164))
            stem.addLine(to: CGPoint(x: 123,y: -195))
            stem.move(to: CGPoint(x: 146,y: -148))
            stem.addLine(to: CGPoint(x: 162,y: -153))
            spray.stroke(stem, with: .color(deep), lineWidth: 2)
            for (x,y) in [(124,-185), (140,-153), (163,-153), (133,-123)] {
                var blossom = spray
                blossom.translateBy(x: CGFloat(x), y: CGFloat(y))
                for _ in 0..<5 {
                    blossom.rotate(by: .degrees(72))
                    blossom.fill(Path(ellipseIn: CGRect(x: -3,y: -9,width: 6,height: 8)),
                                 with: .color(seed.isMultiple(of: 2) ? Color(hex: 0xC94032) : Color(hex: 0xB34666)))
                }
                blossom.fill(Path(ellipseIn: CGRect(x: -2,y: -2,width: 4,height: 4)), with: .color(light))
            }
        }
        c.fill(Path(ellipseIn: CGRect(x: 193,y: 263,width: 18,height: 18)), with: .color(deep))
        c.fill(Path(ellipseIn: CGRect(x: 198,y: 268,width: 8,height: 8)), with: .color(light))
    }
}
