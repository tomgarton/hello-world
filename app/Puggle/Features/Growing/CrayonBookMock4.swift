import SwiftUI

// Mock-ups, not features (30 November 2026). The page around the drawing, tried on top of the third crayon book:
//   1. The lower part of the page is used: the date is stamped on in ink and the sticker sits beside it.
//   2. Each kind of first has its own sticker.
//   3. The title is stamped a letter at a time, as from a set of alphabet stamps, in the app's own type.
//   4. Puggle's sleeves are shapes of their own, so her arms read as arms.
// Shown with "-debugBookStyle crayon4". The earlier pages (crayon2, crayon3) are kept as they were.

extension StickerStyle {
    /// The sticker for a first, by what kind of first it is. Anything not known keeps the blossom.
    static func forFirst(_ title: String) -> StickerStyle {
        let name = title.lowercased()
        func has(_ words: String...) -> Bool { words.contains { name.contains($0) } }
        if has("smile") { return StickerStyle(shape: "shape-blossom", foil: .sunset, emblem: "icon-milestone") }
        if has("laugh", "giggle") { return StickerStyle(shape: "shape-quatrefoil", foil: .rainbow, emblem: "icon-play") }
        if has("roll", "tummy", "crawl", "sat", "sit") { return StickerStyle(shape: "shape-pebble", foil: .sea, emblem: "icon-tummy-time") }
        if has("food", "solid") { return StickerStyle(shape: "shape-soft-hexagon", foil: .gold, emblem: "icon-solids") }
        if has("step", "walk", "stood", "stand") { return StickerStyle(shape: "shape-soft-square", foil: .sea, emblem: "icon-walk") }
        if has("word", "talk") { return StickerStyle(shape: "shape-quatrefoil", foil: .pearl, emblem: "icon-note") }
        if has("potty", "wee", "poo") { return StickerStyle(shape: "shape-soft-hexagon", foil: .rainbow, emblem: "icon-potty") }
        if has("tooth", "teeth") { return StickerStyle(shape: "shape-pebble", foil: .pearl, emblem: "icon-teeth") }
        if has("haircut", "hair cut") { return StickerStyle(shape: "shape-soft-square", foil: .sunset, emblem: "icon-scissors") }
        if has("sleep", "night") { return StickerStyle(shape: "shape-pebble", foil: .rainbow, emblem: "icon-sleep") }
        if has("bath", "swim") { return StickerStyle(shape: "shape-quatrefoil", foil: .sea, emblem: "icon-bath") }
        return StickerStyle(shape: "shape-blossom", foil: .sunset, emblem: "icon-milestone")
    }
}

/// Stamp-pad ink: it goes on unevenly, a little thin in places.
private struct Inked: ViewModifier {
    let seed: Double

    func body(content: Content) -> some View {
        content
            .compositingGroup()
            .colorEffect(ShaderLibrary.crayonWax(.float(1.4), .float(seed)))
    }
}

/// Words stamped a letter at a time from a set of alphabet stamps: the app's own type, each letter a touch off
/// straight and inked a little differently. Read aloud as the plain words.
struct StampedWords: View {
    let text: String
    var size: CGFloat = 30
    let seed: UInt64
    static let ink = Color(light: 0x27407F, dark: 0xC6D4FF)

    private struct Letter: Identifiable {
        let id: Int
        let character: Character
        let turn: Double
        let drop: CGFloat
        let ink: Double
    }

    /// One line, or two for a long title, broken at the space nearest the middle.
    private var lines: [[Letter]] {
        var hand = Hand(state: seed | 1)
        var rows: [String] = [text]
        if text.count > 13 {
            let spaces = text.indices.filter { text[$0] == " " }
            let middle = text.count / 2
            if let cut = spaces.min(by: { abs(text.distance(from: text.startIndex, to: $0) - middle) < abs(text.distance(from: text.startIndex, to: $1) - middle) }) {
                rows = [String(text[..<cut]), String(text[text.index(after: cut)...])]
            }
        }
        var count = 0
        return rows.map { row in
            row.map { character in
                count += 1
                return Letter(id: count, character: character, turn: Double(hand.nudge(2.6)), drop: hand.nudge(1.3),
                              ink: 0.84 + Double(hand.nudge(0.14)))
            }
        }
    }

    var body: some View {
        VStack(spacing: -size * 0.12) {
            ForEach(Array(lines.enumerated()), id: \.offset) { _, row in
                HStack(spacing: 0) {
                    ForEach(row) { letter in
                        Text(String(letter.character)).displayFont(size)
                            .frame(minWidth: letter.character == " " ? size * 0.28 : 0)
                            .rotationEffect(.degrees(letter.turn))
                            .offset(y: letter.drop)
                            .opacity(letter.ink)
                    }
                }
            }
        }
        .foregroundStyle(Self.ink)
        .modifier(Inked(seed: Double(seed % 97)))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(text)
    }
}

/// The date, from a rubber date stamp: red ink, a ruled box, not quite square to the page.
struct DateStamp: View {
    let date: Date
    var tilt: Double = -4
    static let ink = Color(light: 0xB3261F, dark: 0xFF9C8F)

    var body: some View {
        Text(date.formatted(.dateTime.day().month(.abbreviated).year()).uppercased())
            .font(.system(.callout, design: .monospaced).weight(.bold))
            .tracking(1.2)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .overlay { RoundedRectangle(cornerRadius: 4, style: .continuous).stroke(lineWidth: 2) }
            .foregroundStyle(Self.ink)
            .opacity(0.9)
            .modifier(Inked(seed: 41))
            .rotationEffect(.degrees(tilt))
            .accessibilityLabel(date.formatted(.dateTime.day().month(.wide).year()))
    }
}

/// A rubber stamp with more to it (Tom, 30 November 2026): a double-ruled frame, the app's quatrefoil as its mark,
/// the date large and the age small under it, inked unevenly and stamped at an angle. "-debugBookStyle crayon5".
struct FirstStamp: View {
    /// A simple shape, the kind cut into a child's rubber stamp. The detailed pictures are left to the stickers
    /// (Tom, 30 November 2026).
    /// The picture cut into the stamp and the colour of its ink pad, by the kind of first (Tom, 30 November 2026).
    /// Anything not known keeps the quatrefoil in red.
    static func look(for title: String) -> (mark: CutMark?, ink: Color) {
        let name = title.lowercased()
        func has(_ words: String...) -> Bool { words.contains { name.contains($0) } }
        let red = DateStamp.ink
        let blue = Color(light: 0x27407F, dark: 0xC6D4FF)
        let green = Color(light: 0x1F6B3A, dark: 0x8FE0A8)
        let purple = Color(light: 0x6A3A9A, dark: 0xD3B4F5)
        let teal = Color(light: 0x0F6670, dark: 0x86D8E0)
        let brown = Color(light: 0x8A4B14, dark: 0xEDB988)
        if has("smile") { return (.face, red) }
        if has("laugh", "giggle") { return (.star, purple) }
        if has("roll", "tummy", "crawl", "sat", "sit") { return (.spiral, teal) }
        if has("food", "solid") { return (.apple, brown) }
        if has("step", "walk", "stood", "stand") { return (.foot, green) }
        if has("word", "talk") { return (.bubble, blue) }
        if has("potty", "wee", "poo") { return (.drop, green) }
        if has("tooth", "teeth") { return (.diamond, teal) }
        if has("haircut", "hair cut") { return (.flower, purple) }
        if has("sleep", "night") { return (.moon, blue) }
        if has("bath", "swim") { return (.bubbles, teal) }
        return (nil, red)
    }

    var mark: CutMark?
    var ink = DateStamp.ink
    let date: Date
    var age = ""
    var tilt: Double = -7
    var seed: Double = 41

    var body: some View {
        HStack(spacing: 9) {
            if let mark {
                CutMarkShape(mark: mark).frame(width: 31, height: 31)
            } else {
                ZStack {
                    Quatrefoil().frame(width: 30, height: 30)
                    Quatrefoil().fill(Palette.scrap).frame(width: 11, height: 11).blendMode(.destinationOut)
                }
                .compositingGroup()
            }
            VStack(alignment: .leading, spacing: 1) {
                Text(date.formatted(.dateTime.day().month(.abbreviated).year()).uppercased())
                    .font(.system(.callout, design: .rounded).weight(.heavy))
                    .tracking(1.0)
                if !age.isEmpty {
                    Text("AT \(age.uppercased())")
                        .font(.system(.caption2, design: .rounded).weight(.bold))
                        .tracking(1.6)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
        }
        .padding(.leading, 10)
        .padding(.trailing, 14)
        .padding(.vertical, 8)
        .background {
            ZStack {
                RoundedRectangle(cornerRadius: 9, style: .continuous).stroke(lineWidth: 2.4)
                RoundedRectangle(cornerRadius: 6, style: .continuous).stroke(lineWidth: 1).padding(3.6)
            }
        }
        .foregroundStyle(ink)
        // Ink is heavier where the stamp was pressed and thin at the far corner.
        .mask {
            LinearGradient(colors: [.black, .black, .black.opacity(0.62)], startPoint: .topLeading, endPoint: .bottomTrailing)
        }
        .modifier(Inked(seed: seed))
        .rotationEffect(.degrees(tilt))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(date.formatted(.dateTime.day().month(.wide).year()) + (age.isEmpty ? "" : ", at \(age)"))
    }
}

extension HandSketch {
    /// On for the fourth and fifth books only, so the third stays as it was.
    static let shapedSleeves = ["crayon4", "crayon5"].contains(UserDefaults.standard.string(forKey: "debugBookStyle") ?? "")

    /// A sleeve from shoulder to wrist: coloured in and given its own thin outline, so it shows against the dress.
    mutating func sleeve(_ pencil: inout Pencil, from shoulder: CGPoint, to wrist: CGPoint, s: CGFloat) {
        let length = max(1, hypot(wrist.x - shoulder.x, wrist.y - shoulder.y))
        let across = CGPoint(x: -(wrist.y - shoulder.y) / length, y: (wrist.x - shoulder.x) / length)
        let wide = 5.2 * s, narrow = 4.2 * s
        let corners = [CGPoint(x: shoulder.x + across.x * wide, y: shoulder.y + across.y * wide),
                       CGPoint(x: wrist.x + across.x * narrow, y: wrist.y + across.y * narrow),
                       CGPoint(x: wrist.x - across.x * narrow, y: wrist.y - across.y * narrow),
                       CGPoint(x: shoulder.x - across.x * wide, y: shoulder.y - across.y * wide)]
        var shape = Path()
        shape.addLines(corners)
        shape.closeSubpath()
        hatches.append((shape, Crayon.blue))
        var edge = Path()
        edge.addLines((corners + [corners[0]]).map { pencil.point($0.x, $0.y, 0.5) })
        lines.append((edge, Crayon.blue, 1.6 * s))
    }
}

/// The shapes a stamp can carry.
enum CutMark { case face, sun, star, spiral, apple, foot, bubble, drop, diamond, flower, moon, bubbles }

/// A cut shape, drawn in a unit square and fitted to the frame.
struct CutMarkShape: Shape {
    let mark: CutMark

    func path(in rect: CGRect) -> Path {
        var path = Path()
        func circle(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) { path.addEllipse(in: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)) }
        func ring(_ count: Int, _ outer: CGFloat, _ inner: CGFloat, turn: Double = -.pi / 2) {
            var points: [CGPoint] = []
            for index in 0..<(count * 2) {
                let angle = turn + Double(index) / Double(count * 2) * 2 * .pi
                let reach = index.isMultiple(of: 2) ? outer : inner
                points.append(CGPoint(x: 0.5 + CGFloat(cos(angle)) * reach, y: 0.5 + CGFloat(sin(angle)) * reach))
            }
            path.addLines(points)
            path.closeSubpath()
        }
        switch mark {
        case .face:
            // A happy face, as on any child's stamp. (Not Puggle: she has no mouth.)
            var smile = Path()
            smile.addArc(center: CGPoint(x: 0.5, y: 0.47), radius: 0.27, startAngle: .degrees(22), endAngle: .degrees(158), clockwise: false)
            var holes = smile.strokedPath(StrokeStyle(lineWidth: 0.085, lineCap: .round))
            holes.addEllipse(in: CGRect(x: 0.27, y: 0.27, width: 0.13, height: 0.17))
            holes.addEllipse(in: CGRect(x: 0.60, y: 0.27, width: 0.13, height: 0.17))
            path = Path(ellipseIn: CGRect(x: 0.02, y: 0.02, width: 0.96, height: 0.96)).subtracting(holes)
        case .sun:
            circle(0.5, 0.5, 0.24)
            for ray in 0..<8 {
                let angle = Double(ray) / 8 * 2 * .pi
                var beam = Path(roundedRect: CGRect(x: 0.34, y: -0.045, width: 0.15, height: 0.09), cornerRadius: 0.045)
                beam = beam.applying(CGAffineTransform(rotationAngle: angle)).applying(CGAffineTransform(translationX: 0.5, y: 0.5))
                path.addPath(beam)
            }
        case .star:
            ring(5, 0.5, 0.23)
        case .diamond:
            ring(4, 0.5, 0.17)
        case .flower:
            for petal in 0..<5 {
                let angle = Double(petal) / 5 * 2 * .pi - .pi / 2
                circle(0.5 + CGFloat(cos(angle)) * 0.27, 0.5 + CGFloat(sin(angle)) * 0.27, 0.2)
            }
        case .spiral:
            var line = Path()
            for step in 0...60 {
                let part = Double(step) / 60
                let angle = part * 2.4 * 2 * .pi
                let point = CGPoint(x: 0.5 + CGFloat(cos(angle) * part) * 0.42, y: 0.5 + CGFloat(sin(angle) * part) * 0.42)
                if step == 0 { line.move(to: point) } else { line.addLine(to: point) }
            }
            path = line.strokedPath(StrokeStyle(lineWidth: 0.11, lineCap: .round, lineJoin: .round))
        case .apple:
            path.move(to: CGPoint(x: 0.5, y: 0.31))
            path.addCurve(to: CGPoint(x: 0.92, y: 0.5), control1: CGPoint(x: 0.62, y: 0.2), control2: CGPoint(x: 0.92, y: 0.22))
            path.addCurve(to: CGPoint(x: 0.63, y: 0.98), control1: CGPoint(x: 0.92, y: 0.76), control2: CGPoint(x: 0.78, y: 0.98))
            path.addCurve(to: CGPoint(x: 0.5, y: 0.93), control1: CGPoint(x: 0.57, y: 0.98), control2: CGPoint(x: 0.55, y: 0.93))
            path.addCurve(to: CGPoint(x: 0.37, y: 0.98), control1: CGPoint(x: 0.45, y: 0.93), control2: CGPoint(x: 0.43, y: 0.98))
            path.addCurve(to: CGPoint(x: 0.08, y: 0.5), control1: CGPoint(x: 0.22, y: 0.98), control2: CGPoint(x: 0.08, y: 0.76))
            path.addCurve(to: CGPoint(x: 0.5, y: 0.31), control1: CGPoint(x: 0.08, y: 0.22), control2: CGPoint(x: 0.38, y: 0.2))
            var stem = Path()
            stem.move(to: CGPoint(x: 0.5, y: 0.34))
            stem.addQuadCurve(to: CGPoint(x: 0.44, y: 0.05), control: CGPoint(x: 0.5, y: 0.16))
            path.addPath(stem.strokedPath(StrokeStyle(lineWidth: 0.07, lineCap: .round)))
            path.move(to: CGPoint(x: 0.56, y: 0.2))
            path.addQuadCurve(to: CGPoint(x: 0.9, y: 0.04), control: CGPoint(x: 0.62, y: 0.0))
            path.addQuadCurve(to: CGPoint(x: 0.56, y: 0.2), control: CGPoint(x: 0.84, y: 0.24))
        case .foot:
            // A baby's footprint: a wide ball, a narrow heel, the big toe on the inside.
            path.move(to: CGPoint(x: 0.42, y: 0.99))
            path.addCurve(to: CGPoint(x: 0.24, y: 0.72), control1: CGPoint(x: 0.28, y: 0.99), control2: CGPoint(x: 0.22, y: 0.87))
            path.addCurve(to: CGPoint(x: 0.19, y: 0.44), control1: CGPoint(x: 0.26, y: 0.6), control2: CGPoint(x: 0.16, y: 0.55))
            path.addCurve(to: CGPoint(x: 0.5, y: 0.3), control1: CGPoint(x: 0.22, y: 0.31), control2: CGPoint(x: 0.38, y: 0.27))
            path.addCurve(to: CGPoint(x: 0.74, y: 0.48), control1: CGPoint(x: 0.65, y: 0.33), control2: CGPoint(x: 0.76, y: 0.38))
            path.addCurve(to: CGPoint(x: 0.61, y: 0.76), control1: CGPoint(x: 0.72, y: 0.6), control2: CGPoint(x: 0.61, y: 0.64))
            path.addCurve(to: CGPoint(x: 0.42, y: 0.99), control1: CGPoint(x: 0.61, y: 0.9), control2: CGPoint(x: 0.55, y: 0.99))
            circle(0.72, 0.18, 0.105)
            circle(0.53, 0.11, 0.075)
            circle(0.38, 0.12, 0.064)
            circle(0.25, 0.18, 0.056)
            circle(0.14, 0.27, 0.05)
        case .bubble:
            path.addRoundedRect(in: CGRect(x: 0.04, y: 0.1, width: 0.92, height: 0.6), cornerSize: CGSize(width: 0.24, height: 0.24))
            path.addLines([CGPoint(x: 0.24, y: 0.66), CGPoint(x: 0.2, y: 0.96), CGPoint(x: 0.5, y: 0.68)])
            path.closeSubpath()
        case .drop:
            path.move(to: CGPoint(x: 0.5, y: 0.02))
            path.addCurve(to: CGPoint(x: 0.5, y: 0.98), control1: CGPoint(x: 0.5, y: 0.3), control2: CGPoint(x: 0.94, y: 0.98))
            path.addCurve(to: CGPoint(x: 0.5, y: 0.02), control1: CGPoint(x: 0.06, y: 0.98), control2: CGPoint(x: 0.5, y: 0.3))
        case .moon:
            let full = Path(ellipseIn: CGRect(x: 0.06, y: 0.06, width: 0.88, height: 0.88))
            let bite = Path(ellipseIn: CGRect(x: 0.34, y: 0.0, width: 0.74, height: 0.74))
            path = full.subtracting(bite)
        case .bubbles:
            circle(0.34, 0.64, 0.3)
            circle(0.74, 0.34, 0.2)
            circle(0.3, 0.16, 0.12)
        }
        return path.applying(CGAffineTransform(scaleX: rect.width, y: rect.height)).offsetBy(dx: rect.minX, dy: rect.minY)
    }
}
