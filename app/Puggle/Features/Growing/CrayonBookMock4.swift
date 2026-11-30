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
    /// It follows the rules the potty stamps already keep (Stamps.swift): a solid one-colour picture of something a
    /// toddler can name, with a clear outline and any detail cut out to the paper; ink from the app's own pads;
    /// drawn large; and worn the way a real impression is (StampWear). Where a potty stamp already has the picture
    /// (star, moon) the same art is used.
    static func look(for title: String) -> (mark: CutMark?, ink: Ink, frame: StampFrame) {
        let name = title.lowercased()
        func has(_ words: String...) -> Bool { words.contains { name.contains($0) } }
        if has("smile") { return (.face, .red, .rect) }
        if has("laugh", "giggle") { return (.star, .pink, .oval) }
        if has("roll", "tummy", "crawl", "sat", "sit") { return (.ball, .purple, .ticket) }
        if has("food", "solid") { return (.apple, .green, .scallop) }
        if has("step", "walk", "stood", "stand") { return (.foot, .blue, .round) }
        if has("word", "talk") { return (.bubble, .teal, .pill) }
        if has("potty", "wee", "poo") { return (.drop, .blue, .banner) }
        if has("tooth", "teeth") { return (.tooth, .teal, .oval) }
        if has("haircut", "hair cut") { return (.flower, .purple, .scallop) }
        if has("sleep", "night") { return (.moon, .purple, .round) }
        if has("bath", "swim") { return (.bubbles, .teal, .ticket) }
        return (nil, .red, .rect)
    }

    var mark: CutMark?
    var ink = Ink.red
    /// The shape of the stamp and the kind of line round it (Tom, 30 November 2026).
    var frame = StampFrame.rect
    let date: Date
    var age = ""
    var tilt: Double = -7
    var seed: Double = 41

    private var picture: some View {
        Group {
            if let art = mark?.art {
                Image(art).resizable().scaledToFit().frame(width: 34, height: 34)
            } else if let mark {
                CutMarkShape(mark: mark).frame(width: 33, height: 33)
            } else {
                ZStack {
                    Quatrefoil().frame(width: 30, height: 30)
                    Quatrefoil().fill(Palette.scrap).frame(width: 11, height: 11).blendMode(.destinationOut)
                }
                .compositingGroup()
            }
        }
    }

    var body: some View {
        let wear = StampWear(seed: UInt64(abs(seed)) &* 2_654_435_761 &+ 11, gentle: true)
        let day = date.formatted(.dateTime.day().month(.abbreviated).year()).uppercased()
        // The words are left whole: wear that bit into the letters made the date hard to read.
        Group {
            if frame == .round {
                // A round stamp stacks: picture, date, age.
                VStack(spacing: 1) {
                    picture.scaleEffect(0.82).frame(height: 28).mask { StampWearMask(wear: wear) }
                    Text(day).font(.system(.caption, design: .rounded).weight(.heavy)).tracking(0.6)
                    if !age.isEmpty {
                        Text("AT \(age.uppercased())").font(.system(.caption2, design: .rounded).weight(.bold)).tracking(1.0)
                    }
                }
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .padding(.horizontal, 14).frame(width: 122, height: 122)
            } else {
                HStack(spacing: 9) {
                    picture.mask { StampWearMask(wear: wear) }
                    VStack(alignment: .leading, spacing: 1) {
                        Text(day).font(.system(.callout, design: .rounded).weight(.heavy)).tracking(1.0)
                        if !age.isEmpty {
                            Text("AT \(age.uppercased())").font(.system(.caption2, design: .rounded).weight(.bold)).tracking(1.6)
                        }
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                }
                .padding(.leading, 10 + frame.extra.width)
                .padding(.trailing, 14 + frame.extra.width)
                .padding(.vertical, 8 + frame.extra.height)
            }
        }
        .background {
            // The frame is worn as the potty stamps are, in the gentle way.
            ZStack {
                frame.outline.stroke(style: StrokeStyle(lineWidth: frame.weight, lineCap: .round, lineJoin: .round))
                if let line = frame.innerLine {
                    frame.inner.stroke(style: line).padding(frame.gap)
                }
            }
            .mask { StampWearMask(wear: wear).padding(-4) }
        }
        .foregroundStyle(ink.colour)
        .rotationEffect(.degrees(tilt))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(date.formatted(.dateTime.day().month(.wide).year()) + (age.isEmpty ? "" : ", at \(age)"))
    }
}

/// The shape of a stamp and the line round it.
enum StampFrame {
    case rect, oval, ticket, scallop, round, pill, banner

    var outline: AnyShape {
        switch self {
        case .rect: AnyShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
        case .oval: AnyShape(Ellipse())
        case .ticket: AnyShape(TicketShape(notch: 9))
        case .scallop: AnyShape(ScallopEdge(bump: 8))
        case .round: AnyShape(Circle())
        case .pill: AnyShape(Capsule())
        case .banner: AnyShape(BannerShape())
        }
    }

    /// The second line, inside the first.
    var inner: AnyShape {
        switch self {
        case .scallop: AnyShape(RoundedRectangle(cornerRadius: 3, style: .continuous))
        case .ticket: AnyShape(TicketShape(notch: 7))
        default: outline
        }
    }

    /// How heavy the outer line is.
    var weight: CGFloat {
        switch self {
        case .oval, .pill: 3
        case .scallop: 2
        default: 2.4
        }
    }

    /// Solid, dashed, dotted, or none.
    var innerLine: StrokeStyle? {
        switch self {
        case .rect, .round, .banner: StrokeStyle(lineWidth: 1)
        case .oval: StrokeStyle(lineWidth: 1.2, lineCap: .round, dash: [0.1, 4.2])
        case .pill: StrokeStyle(lineWidth: 1.1, lineCap: .round, dash: [5, 3.5])
        case .scallop: StrokeStyle(lineWidth: 1)
        case .ticket: nil
        }
    }

    var gap: CGFloat {
        switch self {
        case .oval, .pill: 5
        case .scallop: 5.5
        default: 3.6
        }
    }

    /// More room round the words, for shapes that cut in at the corners or ends.
    var extra: CGSize {
        switch self {
        case .oval: CGSize(width: 16, height: 11)
        case .pill: CGSize(width: 9, height: 3)
        case .banner: CGSize(width: 15, height: 1)
        case .scallop: CGSize(width: 4, height: 4)
        case .ticket: CGSize(width: 5, height: 2)
        default: .zero
        }
    }
}

/// A ticket: a rectangle with its corners bitten out.
struct TicketShape: Shape {
    var notch: CGFloat

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let r = min(notch, rect.height / 3)
        path.move(to: CGPoint(x: rect.minX + r, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX - r, y: rect.minY))
        path.addArc(center: CGPoint(x: rect.maxX, y: rect.minY), radius: r, startAngle: .degrees(180), endAngle: .degrees(90), clockwise: true)
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - r))
        path.addArc(center: CGPoint(x: rect.maxX, y: rect.maxY), radius: r, startAngle: .degrees(270), endAngle: .degrees(180), clockwise: true)
        path.addLine(to: CGPoint(x: rect.minX + r, y: rect.maxY))
        path.addArc(center: CGPoint(x: rect.minX, y: rect.maxY), radius: r, startAngle: .degrees(360), endAngle: .degrees(270), clockwise: true)
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY + r))
        path.addArc(center: CGPoint(x: rect.minX, y: rect.minY), radius: r, startAngle: .degrees(90), endAngle: .degrees(0), clockwise: true)
        path.closeSubpath()
        return path
    }
}

/// A rectangle with a scalloped edge, like the edge of a postage stamp turned outwards.
struct ScallopEdge: Shape {
    var bump: CGFloat

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let across = max(3, Int((rect.width / bump).rounded())), down = max(2, Int((rect.height / bump).rounded()))
        let corners = [CGPoint(x: rect.minX, y: rect.minY), CGPoint(x: rect.maxX, y: rect.minY),
                       CGPoint(x: rect.maxX, y: rect.maxY), CGPoint(x: rect.minX, y: rect.maxY)]
        let outward = [CGPoint(x: 0, y: -1), CGPoint(x: 1, y: 0), CGPoint(x: 0, y: 1), CGPoint(x: -1, y: 0)]
        path.move(to: corners[0])
        for side in 0..<4 {
            let from = corners[side], to = corners[(side + 1) % 4]
            let count = side.isMultiple(of: 2) ? across : down
            for step in 1...count {
                let a = CGFloat(step - 1) / CGFloat(count), b = CGFloat(step) / CGFloat(count), m = (a + b) / 2
                let end = CGPoint(x: from.x + (to.x - from.x) * b, y: from.y + (to.y - from.y) * b)
                let middle = CGPoint(x: from.x + (to.x - from.x) * m + outward[side].x * bump * 0.62,
                                     y: from.y + (to.y - from.y) * m + outward[side].y * bump * 0.62)
                path.addQuadCurve(to: end, control: middle)
            }
        }
        path.closeSubpath()
        return path
    }
}

/// A label with pointed ends.
struct BannerShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let point = rect.height * 0.3
        path.addLines([CGPoint(x: rect.minX + point, y: rect.minY), CGPoint(x: rect.maxX - point, y: rect.minY),
                       CGPoint(x: rect.maxX, y: rect.midY), CGPoint(x: rect.maxX - point, y: rect.maxY),
                       CGPoint(x: rect.minX + point, y: rect.maxY), CGPoint(x: rect.minX, y: rect.midY)])
        path.closeSubpath()
        return path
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
enum CutMark {
    case face, sun, star, spiral, ball, apple, foot, bubble, drop, diamond, tooth, flower, moon, bubbles

    /// The potty stamps' own art, where they already have this picture.
    var art: String? {
        switch self {
        case .star: "stamp-star"
        case .moon: "stamp-moon"
        case .sun: "stamp-sun"
        default: nil
        }
    }
}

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
        case .ball:
            // A beach ball: solid, with its seams cut out.
            var seams = Path()
            for bend in [-0.34, 0.0, 0.34] as [CGFloat] {
                seams.move(to: CGPoint(x: 0.5, y: 0.02))
                seams.addQuadCurve(to: CGPoint(x: 0.5, y: 0.98), control: CGPoint(x: 0.5 + bend * 2, y: 0.5))
            }
            path = Path(ellipseIn: CGRect(x: 0.02, y: 0.02, width: 0.96, height: 0.96))
                .subtracting(seams.strokedPath(StrokeStyle(lineWidth: 0.06, lineCap: .round)))
        case .tooth:
            path.move(to: CGPoint(x: 0.5, y: 0.16))
            path.addCurve(to: CGPoint(x: 0.9, y: 0.3), control1: CGPoint(x: 0.64, y: 0.02), control2: CGPoint(x: 0.9, y: 0.04))
            path.addCurve(to: CGPoint(x: 0.7, y: 0.97), control1: CGPoint(x: 0.9, y: 0.56), control2: CGPoint(x: 0.82, y: 0.97))
            path.addCurve(to: CGPoint(x: 0.5, y: 0.62), control1: CGPoint(x: 0.6, y: 0.97), control2: CGPoint(x: 0.62, y: 0.62))
            path.addCurve(to: CGPoint(x: 0.3, y: 0.97), control1: CGPoint(x: 0.38, y: 0.62), control2: CGPoint(x: 0.4, y: 0.97))
            path.addCurve(to: CGPoint(x: 0.1, y: 0.3), control1: CGPoint(x: 0.18, y: 0.97), control2: CGPoint(x: 0.1, y: 0.56))
            path.addCurve(to: CGPoint(x: 0.5, y: 0.16), control1: CGPoint(x: 0.1, y: 0.04), control2: CGPoint(x: 0.36, y: 0.02))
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
