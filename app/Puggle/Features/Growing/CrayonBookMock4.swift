import SwiftUI
import CoreMotion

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
        // The first set of shapes (commit 4f957f11) is kept: "-debugStampFrames first".
        if UserDefaults.standard.string(forKey: "debugStampFrames") == "first" {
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
        // Pushed further (Tom, 30 November 2026): each shape belongs to its first.
        if has("smile") { return (.face, .red, .cell) }
        if has("laugh", "giggle") { return (.star, .pink, .burst) }
        if has("roll", "tummy", "crawl", "sat", "sit") { return (.ball, .purple, .stub) }
        if has("food", "solid") { return (.apple, .green, .cookie) }
        if has("step", "walk", "stood", "stand") { return (.foot, .blue, .postmark) }
        if has("word", "talk") { return (.heart, .teal, .bubble) }
        if has("potty", "wee", "poo") { return (.drop, .blue, .ribbon) }
        if has("tooth", "teeth") { return (.tooth, .teal, .oval) }
        if has("haircut", "hair cut") { return (.flower, .purple, .pinked) }
        if has("sleep", "night") { return (.moon, .purple, .cloud) }
        if has("bath", "swim") { return (.bubbles, .teal, .waves) }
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
    /// The name of the first, for a stamp that stands alone on a passport page (PassportPage). Nil leaves it off.
    var title: String?
    /// A second ink for the date, as a real passport stamp often has (Tom's references, 3 December 2026).
    var dateInk: Color?
    /// Whether VoiceOver reads the stamp. Off where the same date is written out in words beside it.
    var spoken = true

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

    /// Letters set round the rim, as the potty stamps set their date. They are drawn as one picture: as a view
    /// each, VoiceOver found every letter by itself, "5", "D", "E", "C", whatever was hidden (review 2A2,
    /// 5 December 2026). The stamp says its date once, from the clear element over it.
    private func rim(_ words: String, size: CGFloat, step: Double, top: Bool) -> some View {
        let letters = Array(words)
        let colour = ink.colour
        return Canvas { context, area in
            let reach: CGFloat = top ? 53 : 54
            for (index, letter) in letters.enumerated() {
                let angle = (Double(index) - Double(letters.count - 1) / 2) * step
                let radians = angle * .pi / 180
                var turned = context
                turned.translateBy(x: area.width / 2 + CGFloat(sin(radians)) * reach,
                                   y: area.height / 2 + CGFloat(cos(radians)) * reach * (top ? -1 : 1))
                turned.rotate(by: .degrees(top ? angle : -angle))
                turned.draw(Text(String(letter)).font(.system(size: size, weight: .heavy, design: .rounded)).foregroundStyle(colour),
                            at: .zero)
            }
        }
        .frame(width: 150, height: 150)
        .accessibilityHidden(true)
    }

    var body: some View {
        let wear = StampWear(seed: UInt64(abs(seed)) &* 2_654_435_761 &+ 11, gentle: true)
        let day = date.formatted(.dateTime.day().month(.abbreviated).year()).uppercased()
        // The words are left whole: wear that bit into the letters made the date hard to read.
        Group {
            switch frame.layout {
            case .rim:
                // A postmark: the date round the top, the age round the bottom, the picture large in the middle.
                ZStack {
                    if let title {
                        VStack(spacing: 1) {
                            picture.scaleEffect(0.8).frame(height: 27).mask { StampWearMask(wear: wear) }
                            Text(day).font(.system(size: 10.5, weight: .heavy, design: .rounded)).tracking(0.3)
                                .foregroundStyle(dateInk ?? ink.colour)
                        }
                        rim(title.uppercased(), size: 12.5, step: 9.6, top: true)
                    } else {
                        // Worn first, then made larger. The other way round the wear's edge stayed the picture's old size and
                        // cut the heel off the foot (Tom, 5 December 2026).
                        picture.mask { StampWearMask(wear: wear) }.scaleEffect(1.25)
                        rim(day, size: 12.5, step: 9.6, top: true)
                    }
                    if !age.isEmpty { rim("AT \(age.uppercased())", size: 9.5, step: 7.6, top: false) }
                }
                .frame(width: 126, height: 126)
            case .stacked:
                // A round stamp stacks: picture, date, age.
                VStack(spacing: 1) {
                    picture.scaleEffect(0.82).frame(height: 28).mask { StampWearMask(wear: wear) }
                    if let title {
                        Text(title.uppercased()).font(.system(.footnote, design: .rounded).weight(.heavy)).tracking(0.4)
                    }
                    Text(day).font(.system(title == nil ? .caption : .caption2, design: .rounded).weight(.heavy)).tracking(0.6)
                        .foregroundStyle(dateInk ?? ink.colour)
                    if !age.isEmpty {
                        Text("AT \(age.uppercased())").font(.system(.caption2, design: .rounded).weight(.bold)).tracking(1.0)
                    }
                }
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .padding(.horizontal, 14).frame(width: title == nil ? 122 : 138, height: title == nil ? 122 : 138)
            case .row:
                HStack(spacing: 9) {
                    picture.mask { StampWearMask(wear: wear) }
                    if let rule = frame.divider {
                        // A line between the picture and the words: a rule, or a ticket's perforation.
                        let tall = 34 + 2 * (8 + frame.extra.height) - 2 * frame.dividerInset
                        Path { $0.move(to: CGPoint(x: 0.5, y: 0)); $0.addLine(to: CGPoint(x: 0.5, y: tall)) }
                            .stroke(style: rule)
                            .frame(width: 1, height: tall)
                            .padding(.vertical, -(tall - 34) / 2)
                            .mask { StampWearMask(wear: wear).padding(-3) }
                    }
                    VStack(alignment: .leading, spacing: 1) {
                        if let title {
                            Text(title.uppercased()).font(.system(.callout, design: .rounded).weight(.heavy)).tracking(0.8)
                            Text(day + (age.isEmpty ? "" : "  ·  AT \(age.uppercased())"))
                                .font(.system(.caption2, design: .rounded).weight(.bold)).tracking(1.0)
                                .foregroundStyle(dateInk ?? ink.colour)
                        } else {
                            Text(day).font(.system(.callout, design: .rounded).weight(.heavy)).tracking(1.0)
                            if !age.isEmpty {
                                Text("AT \(age.uppercased())").font(.system(.caption2, design: .rounded).weight(.bold)).tracking(1.6)
                            }
                        }
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                }
                .padding(.leading, 10 + frame.extra.width)
                .padding(.trailing, 14 + frame.extra.width)
                .padding(.top, 8 + frame.extra.height + frame.lift)
                .padding(.bottom, 8 + frame.extra.height)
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
            .mask { StampWearMask(wear: wear).padding(-frame.reach) }
        }
        .foregroundStyle(ink.colour)
        .modifier(StampClear(shape: frame.outline, on: title != nil))
        // A stamp is one size, as a real one is. At large text sizes the date is written out under it (StampedDate).
        .dynamicTypeSize(.large)
        .rotationEffect(.degrees(tilt))
        // The drawing is kept from VoiceOver whole, and one clear element over it says the stamp once. Left to
        // "ignore the children", the letters round a postmark were still each read out: "5", "D", "E", "C"
        // (review 2A2, 5 December 2026).
        .accessibilityHidden(true)
        .overlay {
            if spoken {
            Color.clear
                .accessibilityElement()
                .accessibilityLabel((title.map { $0 + ", " } ?? "") + date.formatted(.dateTime.day().month(.wide).year()) + (age.isEmpty ? "" : ", at \(age)"))
            }
        }
    }
}

/// The shape of a stamp and the line round it.
enum StampFrame {
    /// The first set.
    case rect, oval, ticket, scallop, round, pill, banner
    /// Pushed further: a boxed picture, a starburst, a ticket stub, a biscuit, a postmark, a speech bubble,
    /// a ribbon, a pinked edge, a cloud, a wavy edge.
    case cell, burst, stub, cookie, postmark, bubble, ribbon, pinked, cloud, waves

    enum Layout { case row, stacked, rim }

    var layout: Layout {
        switch self {
        case .postmark: .rim
        case .round, .burst, .cookie: .stacked
        default: .row
        }
    }

    var outline: AnyShape {
        switch self {
        case .rect, .cell: AnyShape(RoundedRectangle(cornerRadius: self == .cell ? 4 : 9, style: .continuous))
        case .oval: AnyShape(Ellipse())
        case .ticket, .stub: AnyShape(TicketShape(notch: 9))
        case .scallop: AnyShape(ScallopEdge(bump: 8))
        case .round: AnyShape(Circle())
        case .pill: AnyShape(Capsule())
        case .banner: AnyShape(BannerShape())
        case .burst: AnyShape(RoundEdge(count: 20, reach: 8, pointed: true))
        case .cookie: AnyShape(RoundEdge(count: 14, reach: 7, pointed: false))
        case .postmark: AnyShape(PostmarkShape())
        case .bubble: AnyShape(SpeechBubbleShape())
        case .ribbon: AnyShape(RibbonShape())
        case .pinked: AnyShape(ScallopEdge(bump: 7, kind: .zigzag))
        case .cloud: AnyShape(StampCloudShape())
        case .waves: AnyShape(ScallopEdge(bump: 11, kind: .wave))
        }
    }

    /// The second line, inside the first.
    var inner: AnyShape {
        switch self {
        case .scallop, .pinked, .waves: AnyShape(RoundedRectangle(cornerRadius: 3, style: .continuous))
        case .ticket: AnyShape(TicketShape(notch: 7))
        case .burst, .cookie: AnyShape(Circle())
        case .postmark: AnyShape(Circle().inset(by: 19))
        case .ribbon: AnyShape(RibbonRules())
        default: outline
        }
    }

    /// How heavy the outer line is.
    var weight: CGFloat {
        switch self {
        case .oval, .pill, .bubble, .cloud: 3
        case .scallop, .pinked, .burst: 2
        case .cell: 3.2
        default: 2.4
        }
    }

    /// Solid, dashed, dotted, or none.
    var innerLine: StrokeStyle? {
        switch self {
        case .rect, .round, .banner, .scallop, .postmark, .ribbon, .burst: StrokeStyle(lineWidth: 1)
        case .cell: StrokeStyle(lineWidth: 0.9)
        case .oval, .waves: StrokeStyle(lineWidth: 1.2, lineCap: .round, dash: [0.1, 4.2])
        case .pill, .cookie: StrokeStyle(lineWidth: 1.1, lineCap: .round, dash: [5, 3.5])
        case .pinked: StrokeStyle(lineWidth: 1.1, lineCap: .round, dash: [2.5, 3])
        case .ticket, .stub, .bubble, .cloud: nil
        }
    }

    var gap: CGFloat {
        switch self {
        case .oval, .pill: 5
        case .scallop, .pinked, .waves: 5.5
        case .burst, .cookie: 4
        case .cell: 4.6
        case .postmark, .ribbon: 0
        default: 3.6
        }
    }

    /// More room round the words, for shapes that cut in at the corners or ends.
    var extra: CGSize {
        switch self {
        case .oval: CGSize(width: 16, height: 11)
        case .pill: CGSize(width: 9, height: 3)
        case .banner: CGSize(width: 15, height: 1)
        case .scallop, .pinked, .waves: CGSize(width: 4, height: 4)
        case .ticket, .stub: CGSize(width: 5, height: 2)
        case .ribbon: CGSize(width: 13, height: 2)
        case .bubble: CGSize(width: 3, height: 2)
        case .cloud: CGSize(width: 6, height: 1)
        case .cell: CGSize(width: 2, height: 2)
        default: .zero
        }
    }

    /// Room above the words for a shape that rises there (the cloud's bumps).
    var lift: CGFloat { self == .cloud ? 14 : 0 }

    /// How far the shape reaches outside its box, so the wear covers all of it.
    var reach: CGFloat {
        switch self {
        case .postmark: 64
        case .bubble: 18
        case .burst, .cookie, .waves: 10
        default: 4
        }
    }

    /// The line between the picture and the words.
    var divider: StrokeStyle? {
        switch self {
        case .cell: StrokeStyle(lineWidth: 1.6)
        case .stub: StrokeStyle(lineWidth: 1.6, lineCap: .round, dash: [0.1, 4.4])
        default: nil
        }
    }

    var dividerInset: CGFloat { self == .cell ? 5.5 : 3 }
}

/// A round stamp with points (a starburst) or bumps (a biscuit) all the way round. The dips touch the box.
struct RoundEdge: Shape {
    var count: Int
    var reach: CGFloat
    var pointed: Bool

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let centre = CGPoint(x: rect.midX, y: rect.midY), radius = min(rect.width, rect.height) / 2
        func at(_ turn: Double, _ r: CGFloat) -> CGPoint {
            CGPoint(x: centre.x + CGFloat(cos(turn)) * r, y: centre.y + CGFloat(sin(turn)) * r)
        }
        path.move(to: at(0, radius))
        for index in 0..<count {
            let middle = (Double(index) + 0.5) / Double(count) * 2 * .pi, end = Double(index + 1) / Double(count) * 2 * .pi
            if pointed {
                path.addLine(to: at(middle, radius + reach))
                path.addLine(to: at(end, radius))
            } else {
                path.addQuadCurve(to: at(end, radius), control: at(middle, radius + reach * 1.9))
            }
        }
        path.closeSubpath()
        return path
    }
}

/// A postmark: a ring, with the wavy lines that cancel the stamp running off to one side.
struct PostmarkShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path(ellipseIn: rect)
        for row in -2...2 {
            let y = rect.midY + CGFloat(row) * 11
            let inside = (pow(rect.width / 2, 2) - pow(CGFloat(row) * 11, 2)).squareRoot()
            var x = rect.midX + inside + 5
            path.move(to: CGPoint(x: x, y: y))
            for wave in 0..<4 {
                let up: CGFloat = wave.isMultiple(of: 2) ? -5 : 5
                path.addQuadCurve(to: CGPoint(x: x + 13, y: y), control: CGPoint(x: x + 6.5, y: y + up))
                x += 13
            }
        }
        return path
    }
}

/// A speech bubble: the tail hangs below the box.
struct SpeechBubbleShape: Shape {
    func path(in rect: CGRect) -> Path {
        let body = Path(roundedRect: rect, cornerRadius: min(20, rect.height / 2.4), style: .continuous)
        var tail = Path()
        tail.addLines([CGPoint(x: rect.minX + 26, y: rect.maxY - 3), CGPoint(x: rect.minX + 20, y: rect.maxY + 15),
                       CGPoint(x: rect.minX + 46, y: rect.maxY - 3)])
        tail.closeSubpath()
        return body.union(tail)
    }
}

/// A ribbon: a strip with a V cut out of each end.
struct RibbonShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let cut = rect.height * 0.3
        path.addLines([CGPoint(x: rect.minX, y: rect.minY), CGPoint(x: rect.maxX, y: rect.minY),
                       CGPoint(x: rect.maxX - cut, y: rect.midY), CGPoint(x: rect.maxX, y: rect.maxY),
                       CGPoint(x: rect.minX, y: rect.maxY), CGPoint(x: rect.minX + cut, y: rect.midY)])
        path.closeSubpath()
        return path
    }
}

/// The ribbon's second line: a rule along the top and one along the bottom.
struct RibbonRules: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let cut = rect.height * 0.3
        for y in [rect.minY + 4.5, rect.maxY - 4.5] {
            path.move(to: CGPoint(x: rect.minX + cut * 0.7, y: y))
            path.addLine(to: CGPoint(x: rect.maxX - cut * 0.7, y: y))
        }
        return path
    }
}

/// A cloud: a flat-bottomed body with three bumps along the top.
struct StampCloudShape: Shape {
    func path(in rect: CGRect) -> Path {
        let top = rect.minY + 16
        var path = Path(roundedRect: CGRect(x: rect.minX, y: top, width: rect.width, height: rect.maxY - top),
                        cornerRadius: (rect.maxY - top) / 2, style: .continuous)
        for (x, r) in [(0.27, 0.2), (0.55, 0.27), (0.8, 0.17)] as [(CGFloat, CGFloat)] {
            let radius = rect.width * r * 0.62
            path = path.union(Path(ellipseIn: CGRect(x: rect.minX + rect.width * x - radius, y: top + 8 - radius * 0.86,
                                                     width: radius * 2, height: radius * 1.72)))
        }
        return path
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
    enum Kind { case scallop, zigzag, wave }

    var bump: CGFloat
    /// Round bumps, the points pinking shears leave, or a wave that goes in as well as out.
    var kind = Kind.scallop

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
                switch kind {
                case .scallop: path.addQuadCurve(to: end, control: middle)
                case .zigzag: path.addLine(to: middle); path.addLine(to: end)
                case .wave:
                    let turn: CGFloat = step.isMultiple(of: 2) ? -0.9 : 1.6
                    path.addQuadCurve(to: end, control: CGPoint(x: from.x + (to.x - from.x) * m + outward[side].x * bump * 0.62 * turn,
                                                                y: from.y + (to.y - from.y) * m + outward[side].y * bump * 0.62 * turn))
                }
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
    static let shapedSleeves = ["crayon4", "crayon5", "passport"].contains(UserDefaults.standard.string(forKey: "debugBookStyle") ?? "")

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
    case face, sun, star, spiral, ball, apple, foot, bubble, drop, diamond, tooth, flower, moon, bubbles, heart

    /// The potty stamps' own art, where they already have this picture.
    var art: String? {
        switch self {
        case .star: "stamp-star"
        case .moon: "stamp-moon"
        case .sun: "stamp-sun"
        case .heart: "stamp-heart"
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
            // A ball: solid, with one wide band cut across it and a spot on top.
            var seams = Path()
            seams.move(to: CGPoint(x: 0.0, y: 0.5))
            seams.addQuadCurve(to: CGPoint(x: 1.0, y: 0.42), control: CGPoint(x: 0.5, y: 0.78))
            seams.move(to: CGPoint(x: 0.04, y: 0.22))
            seams.addQuadCurve(to: CGPoint(x: 0.92, y: 0.16), control: CGPoint(x: 0.5, y: 0.5))
            path = Path(ellipseIn: CGRect(x: 0.02, y: 0.02, width: 0.96, height: 0.96))
                .subtracting(seams.strokedPath(StrokeStyle(lineWidth: 0.07, lineCap: .round)))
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
        case .heart:
            break
        case .bubbles:
            circle(0.34, 0.64, 0.3)
            circle(0.74, 0.34, 0.2)
            circle(0.3, 0.16, 0.12)
        }
        return path.applying(CGAffineTransform(scaleX: rect.width, y: rect.height)).offsetBy(dx: rect.minX, dy: rect.minY)
    }
}

/// Every stamp on one sheet, to look them over: "-debugBookStyle stamps".
struct StampSheetMock: View {
    private let firsts = ["First smile", "First laugh", "Rolled over", "First food", "First steps", "First word",
                          "First wee on the potty", "First tooth", "First haircut", "Slept all night", "First bath", "Something else"]

    var body: some View {
        let day = Calendar.current.date(from: DateComponents(year: 2026, month: 9, day: 14)) ?? .now
        ScrollView {
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                ForEach(Array(firsts.enumerated()), id: \.offset) { index, title in
                    let look = FirstStamp.look(for: title)
                    VStack(spacing: 6) {
                        FirstStamp(mark: look.mark, ink: look.ink, frame: look.frame, date: day, age: "5 months",
                                   tilt: index.isMultiple(of: 2) ? -5 : 4, seed: Double(index * 37 + 5))
                            .fixedSize()
                            .scaleEffect(look.frame.layout == .row ? 0.8 : 0.7)
                            .frame(width: 180, height: 92)
                        Text(title).font(.caption).foregroundStyle(Palette.muted)
                    }
                }
            }
            .padding(.vertical, 8)
        }
        .background(Color(light: 0xFFFDF6, dark: 0x3A322B).ignoresSafeArea())
    }
}

/// Keeping a passport stamp readable over the page's line work (Tom, 4 December 2026: the "First smile" stamp
/// "blends into the background too much" where it lies on the child's medallion in the dark look). Tom chose the
/// soft patch of the page's colour under the stamp, of three trials. The others are kept: "-debugStampClear halo"
/// puts a thin edge of it round the ink, "faint" draws the page's line work fainter instead (PassportBackdrop),
/// and "off" is the stamp as it was.
struct StampClear<Outline: Shape>: ViewModifier {
    static var style: String { UserDefaults.standard.string(forKey: "debugStampClear") ?? "patch" }
    static var page: Color { Color(light: 0xFBF6E9, dark: 0x15141B) }
    let shape: Outline
    let on: Bool

    func body(content: Content) -> some View {
        switch on ? Self.style : "" {
        case "patch":
            content.background { shape.fill(Self.page.opacity(0.62)).padding(-4).blur(radius: 7) }
        case "halo":
            content.compositingGroup()
                .shadow(color: Self.page, radius: 1.2)
                .shadow(color: Self.page.opacity(0.9), radius: 2.5)
        default:
            content
        }
    }
}

/// A first's stamp on its page. The stamp does not grow with the text size, so past the ordinary sizes the date and
/// age are also written in plain text under it (Tom, 30 November 2026).
struct StampedDate: View {
    @Environment(\.dynamicTypeSize) private var textSize
    let title: String
    let date: Date
    var age = ""
    var tilt: Double = -6
    var seed: Double = 41
    /// How far the stamp sits to one side.
    var shift: CGFloat = 0

    var body: some View {
        let look = FirstStamp.look(for: title)
        // At the very largest sizes the stamp gives up some room to the words.
        let small = textSize.isAccessibilitySize
        VStack(spacing: small ? 2 : 12) {
            FirstStamp(mark: look.mark, ink: look.ink, frame: look.frame, date: date, age: age, tilt: tilt, seed: seed,
                       spoken: textSize <= .xLarge)
                .scaleEffect(small ? 0.7 : 1)
                .padding(.vertical, small ? -4 : 0)
                .offset(x: shift)
            if textSize > .xLarge {
                VStack(spacing: 0) {
                    Text(date.formatted(.dateTime.day().month(.wide).year()))
                    if !age.isEmpty { Text("At \(age)") }
                }
                .font(.subheadline)
                .foregroundStyle(Palette.muted)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.7)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 16)
                .accessibilityElement(children: .combine)
            }
        }
    }
}

/// The book as a passport (Tom, 3 December 2026): the contents page holds only stamps. Each first is one stamp that
/// carries its name, date, age and picture, pressed at its own angle, and the page fills as the child grows.
/// The stamps run in date order down the page, stepping from side to side and overlapping a little; only the angle
/// and the overlap vary, so the order stays readable. Tapping a stamp opens that first's drawn page.
/// "-debugBookStyle passport"; "-debugBookFull 1" adds made-up firsts; "-debugBookOpen 2" opens the second first.
struct PassportPage: View {
    struct Entry { let title: String; let date: Date; let age: String }

    let entries: [Entry]
    var open: (Int) -> Void = { _ in }

    /// A stamp has room for about twenty letters. A longer name is cut at a word and ends in an ellipsis; one
    /// long name ran right round its postmark and read out of order (review, 4 December 2026).
    static func short(_ title: String) -> String {
        guard title.count > 20 else { return title }
        let head = title.prefix(20)
        let cut = head.lastIndex(of: " ").map { head[..<$0] } ?? head.prefix(19)
        return cut.trimmingCharacters(in: .whitespaces) + "\u{2026}"
    }

    var body: some View {
        GeometryReader { area in
            let count = max(entries.count, 1)
            let slot = area.size.height / CGFloat(count)
            let scale: CGFloat = count > 6 ? 0.74 : (count > 4 ? 0.82 : 0.95)
            ForEach(Array(entries.enumerated()), id: \.offset) { index, entry in
                let look = FirstStamp.look(for: entry.title)
                let seed = entry.title.unicodeScalars.reduce(UInt64(7)) { ($0 &* 31) &+ UInt64($1.value) }
                var random = SeededRandom(seed)
                let tilt = random.range(3, 11) * (random.unit() < 0.5 ? -1 : 1)
                // A postmark keeps to the left, so its wavy lines stay on the page.
                let left = index.isMultiple(of: 2) || look.frame == .postmark
                let inset = CGFloat(random.range(0, 16))
                // The date in a second ink: red, or blue where the stamp itself is a red.
                let second = [Ink.red, .pink, .orange].contains(look.ink) ? Ink.blue.colour : Ink.red.colour
                Button { open(index) } label: {
                    FirstStamp(mark: look.mark, ink: look.ink, frame: look.frame, date: entry.date, age: entry.age,
                               tilt: tilt, seed: Double(seed % 8999), title: Self.short(entry.title), dateInk: second)
                        // Read out whole, though a long name is cut short on the stamp.
                        .accessibilityLabel(entry.title + ", " + entry.date.formatted(.dateTime.day().month(.wide).year()) + (entry.age.isEmpty ? "" : ", at \(entry.age)"))
                        .frame(maxWidth: (area.size.width - 24) / scale)
                        .fixedSize(horizontal: false, vertical: true)
                        .fixedSize()
                        .scaleEffect(scale)
                }
                .buttonStyle(.plain)
                .frame(width: area.size.width - 8 - inset, alignment: left ? .leading : .trailing)
                .position(x: area.size.width / 2 + (left ? -1 : 1) * inset / 2, y: slot * (CGFloat(index) + 0.5))
            }
        }
    }
}

/// The picture printed faintly under the stamps, as a passport's visa pages have (the Australian R series shows a
/// landscape that turns to a night sky with a hidden animal under ultraviolet light). Ours is a pale crayon
/// landscape; in the dark look the sun becomes a moon and stars, and someone peeks over the hill.
struct PassportBackdropLines: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        GeometryReader { area in
            let w = area.size.width, h = area.size.height
            let night = scheme == .dark
            ZStack {
                // Two hills.
                CrayonStroke(path: Path { path in
                    path.move(to: CGPoint(x: -10, y: h * 0.80))
                    path.addQuadCurve(to: CGPoint(x: w * 0.62, y: h * 0.84), control: CGPoint(x: w * 0.26, y: h * 0.60))
                }, colour: Crayon.green, width: 7, paper: Palette.scrap)
                CrayonStroke(path: Path { path in
                    path.move(to: CGPoint(x: w * 0.38, y: h * 0.88))
                    path.addQuadCurve(to: CGPoint(x: w + 10, y: h * 0.78), control: CGPoint(x: w * 0.74, y: h * 0.62))
                }, colour: Crayon.green, width: 7, paper: Palette.scrap)
                if night {
                    // A moon, a few stars, and two ears and two eyes over the hill.
                    CrayonStroke(path: Path { path in
                        path.addArc(center: CGPoint(x: w * 0.76, y: h * 0.16), radius: 26, startAngle: .degrees(60), endAngle: .degrees(280), clockwise: false)
                        path.addQuadCurve(to: CGPoint(x: w * 0.76 + 13, y: h * 0.16 + 22.5), control: CGPoint(x: w * 0.76 - 6, y: h * 0.16 + 2))
                    }, colour: Crayon.yellow, width: 6, paper: Palette.scrap)
                    ForEach(0..<6, id: \.self) { star in
                        let x = w * [0.14, 0.34, 0.52, 0.9, 0.22, 0.62][star], y = h * [0.10, 0.22, 0.08, 0.34, 0.40, 0.30][star]
                        CrayonStroke(path: Path { path in
                            path.move(to: CGPoint(x: x - 5, y: y)); path.addLine(to: CGPoint(x: x + 5, y: y))
                            path.move(to: CGPoint(x: x, y: y - 5)); path.addLine(to: CGPoint(x: x, y: y + 5))
                        }, colour: Crayon.yellow, width: 3.5, paper: Palette.scrap)
                    }
                    CrayonStroke(path: Path { path in
                        let x = w * 0.27, y = h * 0.685
                        path.move(to: CGPoint(x: x - 20, y: y + 10)); path.addLine(to: CGPoint(x: x - 15, y: y - 12)); path.addLine(to: CGPoint(x: x - 6, y: y + 2))
                        path.move(to: CGPoint(x: x + 6, y: y + 2)); path.addLine(to: CGPoint(x: x + 15, y: y - 12)); path.addLine(to: CGPoint(x: x + 20, y: y + 10))
                        path.addEllipse(in: CGRect(x: x - 10, y: y + 8, width: 4, height: 4))
                        path.addEllipse(in: CGRect(x: x + 6, y: y + 8, width: 4, height: 4))
                    }, colour: Crayon.brown, width: 4, paper: Palette.scrap)
                } else {
                    // A sun with rays.
                    CrayonStroke(path: Path { path in
                        let centre = CGPoint(x: w * 0.76, y: h * 0.16)
                        path.addEllipse(in: CGRect(x: centre.x - 24, y: centre.y - 24, width: 48, height: 48))
                        for ray in 0..<8 {
                            let angle = Double(ray) / 8 * 2 * .pi
                            path.move(to: CGPoint(x: centre.x + CGFloat(cos(angle)) * 34, y: centre.y + CGFloat(sin(angle)) * 34))
                            path.addLine(to: CGPoint(x: centre.x + CGFloat(cos(angle)) * 46, y: centre.y + CGFloat(sin(angle)) * 46))
                        }
                    }, colour: Crayon.yellow, width: 6, paper: Palette.scrap)
                }
            }
            .opacity(night ? 0.2 : 0.13)
        }
        .accessibilityHidden(true)
    }
}

/// The printed page under the stamps, after the Australian R series passport Tom photographed (3 December 2026):
/// a pale landscape across the lower two thirds that fades out at the top and the bottom, a fine squiggle pattern
/// along the foot of the page, and a large pale page number in the corner. The ideas are taken, not the pictures:
/// ours are two made-up places, a bay and a round hill, in the crayon colours.
/// In the dark look the sky is a night sky with a moon, and someone peeks over the hill, as that passport's skies
/// turn to night under ultraviolet light. The first backdrop (PassportBackdropLines) is kept:
/// "-debugPassportBack lines".
struct PassportBackdrop: View {
    @Environment(\.colorScheme) private var scheme
    /// Which place: 0 the bay, 1 the round hill.
    var scene = 0
    var number = 1
    /// The child's birth date shapes the medallion in the sky, so each child's page has a pattern of its own.
    var mark = Guilloche.Medallion()
    /// The child's name, set very small round the frame in place of its hairline.
    var name = ""
    /// The child's colour, for the main band of their medallion. Nil draws it in the page's blue.
    var ink: Int16? = nil
    /// Room left at the fold for the stitching: the frame and its line work start this far in, while the
    /// picture behind them runs to the fold itself (Tom, 4 December 2026: "make sure the background, border,
    /// and guilloche covers the whole page").
    var gutter: CGFloat = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @StateObject private var tilt = TiltReader()
    private let style = UserDefaults.standard.string(forKey: "debugGuilloche") ?? ""
    private let sweep = UserDefaults.standard.string(forKey: "debugTilt") == "sweep"
    /// For a still picture with the light held in one place: "-debugLean -0.46,-0.35" puts it on the sky medallion.
    private let held: CGSize? = {
        let parts = (UserDefaults.standard.string(forKey: "debugLean") ?? "").split(separator: ",").compactMap { Double($0) }
        return parts.count == 2 ? CGSize(width: parts[0], height: parts[1]) : nil
    }()

    var body: some View {
        let night = scheme == .dark
        let quiet = style == "quiet"
        ZStack(alignment: .bottomLeading) {
            Canvas { context, size in
                let w = size.width, h = size.height
                let horizon = h * 0.44
                func fill(_ path: Path, _ colour: Color, _ opacity: Double) { context.fill(path, with: .color(colour.opacity(opacity))) }
                // Guilloche (Tom, 3 December 2026): thin curved lines repeated by rule, as security printing has them.
                // Dark lines on the light page; light lines on the dark one. The lines themselves are in Guilloche.
                if !quiet {
                    let lettered = !name.isEmpty && style != "apart" && style != "strong"
                    let w = size.width - gutter
                    var context = context
                    context.translateBy(x: gutter, y: 0)
                    // Fainter line work, a trial for stamps that are hard to read over it (StampClear).
                    if StampClear<Rectangle>.style == "faint" { context.opacity = 0.5 }
                    Guilloche.draw(Guilloche.layers(CGSize(width: w, height: h), mark: mark, lettered: lettered, ink: MedallionInk.childs ? ink : nil), in: context, night: night)
                    context.opacity = 1
                    if lettered {
                        // Tiny lettering (Tom, 3 December 2026): the frame's inner line is the child's name, over and over,
                        // to be read only up close, as the fine lines on a passport page turn out to be words.
                        // The second pass (Tom, 4 December 2026: the words "need a second pass"): they have a
                        // channel of their own between the woven band and a hairline, clear of both; each side
                        // holds whole phrases only, set evenly from corner to corner, with a dot between; and
                        // no side runs into the next at a corner.
                        let word = context.resolve(Text("\(name.uppercased())\u{2019}S FIRSTS")
                            .font(.system(size: 4, weight: .semibold)).tracking(0.7)
                            .foregroundStyle(Crayon.slate.opacity(night ? 0.85 : 0.7)))
                        let dot = context.resolve(Text("\u{00B7}").font(.system(size: 4, weight: .bold))
                            .foregroundStyle(Crayon.slate.opacity(night ? 0.85 : 0.7)))
                        let wide = max(8, word.measure(in: CGSize(width: 1000, height: 20)).width)
                        let channel: CGFloat = 17, corner: CGFloat = 26
                        func run(from start: CGPoint, length: CGFloat, turned: Double) {
                            var line = context
                            line.translateBy(x: start.x, y: start.y)
                            line.rotate(by: .degrees(turned))
                            let count = max(1, Int((length + 10) / (wide + 10)))
                            let step = count > 1 ? (length - wide) / CGFloat(count - 1) : 0
                            for index in 0..<count {
                                let x = count > 1 ? CGFloat(index) * step : (length - wide) / 2
                                line.draw(word, at: CGPoint(x: x, y: 0), anchor: .leading)
                                if index > 0 { line.draw(dot, at: CGPoint(x: x - (step - wide) / 2, y: 0), anchor: .center) }
                            }
                        }
                        run(from: CGPoint(x: corner, y: channel), length: w - corner * 2, turned: 0)
                        run(from: CGPoint(x: w - channel, y: corner), length: h - corner * 2, turned: 90)
                        run(from: CGPoint(x: w - corner, y: h - channel), length: w - corner * 2, turned: 180)
                        run(from: CGPoint(x: channel, y: h - corner), length: h - corner * 2, turned: 270)
                    }
                }
                // Guilloche (Tom, 3 December 2026): the first, quieter line work, kept: "-debugGuilloche quiet".
                if quiet {
                    let fine = StrokeStyle(lineWidth: 0.6, lineCap: .round, lineJoin: .round)
                    func rosette(_ centre: CGPoint, _ radius: CGFloat, petals: Double, turns: Int, _ colour: Color, _ opacity: Double) {
                        var path = Path()
                        for turn in 0..<turns {
                            let phase = Double(turn) / Double(turns) * 2 * .pi / petals
                            for step in 0...240 {
                                let t = Double(step) / 240 * 2 * .pi
                                let r = radius * CGFloat(0.6 + 0.4 * cos(petals * (t + phase)))
                                let point = CGPoint(x: centre.x + r * CGFloat(cos(t)), y: centre.y + r * CGFloat(sin(t)))
                                if step == 0 { path.move(to: point) } else { path.addLine(to: point) }
                            }
                        }
                        context.stroke(path, with: .color(colour.opacity(opacity)), style: fine)
                    }
                    var waves = Path()
                    for line in 0..<22 {
                        let base = h * 0.08 + CGFloat(line) * 6.5
                        var x: CGFloat = 0
                        waves.move(to: CGPoint(x: 0, y: base + 7 * CGFloat(sin(Double(line) * 0.32))))
                        while x <= w {
                            x += 4
                            let y = base + 7 * CGFloat(sin(Double(x) / 34 + Double(line) * 0.32)) + 3 * CGFloat(sin(Double(x) / 11 - Double(line) * 0.5))
                            waves.addLine(to: CGPoint(x: x, y: y))
                        }
                    }
                    context.stroke(waves, with: .linearGradient(Gradient(colors: [Crayon.slate.opacity(night ? 0.34 : 0.3), Crayon.slate.opacity(0)]),
                                                                startPoint: CGPoint(x: 0, y: h * 0.06), endPoint: CGPoint(x: 0, y: h * 0.3)), style: fine)
                    rosette(CGPoint(x: w * 0.25, y: h * 0.25), 62, petals: 9, turns: 7, Crayon.blue, night ? 0.4 : 0.3)
                    rosette(CGPoint(x: w * 0.25, y: h * 0.25), 30, petals: 6, turns: 5, Crayon.pink, night ? 0.4 : 0.3)
                    rosette(CGPoint(x: 28, y: h - 30), 34, petals: 8, turns: 6, Crayon.orange, night ? 0.5 : 0.42)
                    var braid = Path()
                    for strand in 0..<3 {
                        let shift = Double(strand) / 3 * 2 * .pi
                        for edge in 0..<4 {
                            let length = edge.isMultiple(of: 2) ? w - 14 : h - 14
                            var along: CGFloat = 0
                            var first = true
                            while along <= length {
                                let out = 2.6 * CGFloat(sin(Double(along) / 5.2 + shift))
                                let point: CGPoint = switch edge {
                                case 0: CGPoint(x: 7 + along, y: 7 + out)
                                case 1: CGPoint(x: w - 7 + out, y: 7 + along)
                                case 2: CGPoint(x: w - 7 - along, y: h - 7 + out)
                                default: CGPoint(x: 7 + out, y: h - 7 - along)
                                }
                                if first { braid.move(to: point); first = false } else { braid.addLine(to: point) }
                                along += 1.6
                            }
                        }
                    }
                    context.stroke(braid, with: .color(Crayon.slate.opacity(night ? 0.45 : 0.38)), style: fine)
                }
                // Sky, down to the horizon.
                context.fill(Path(CGRect(x: 0, y: h * 0.16, width: w, height: horizon - h * 0.16)),
                             with: .linearGradient(Gradient(colors: [Crayon.blue.opacity(0), Crayon.blue.opacity(night ? 0.22 : 0.13)]),
                                                   startPoint: CGPoint(x: 0, y: h * 0.16), endPoint: CGPoint(x: 0, y: horizon)))
                if night {
                    var random = SeededRandom(UInt64(77 + scene))
                    for _ in 0..<22 {
                        let x = CGFloat(random.unit()) * w, y = h * 0.12 + CGFloat(random.unit()) * (horizon - h * 0.2), r = CGFloat(random.range(1, 2.2))
                        fill(Path(ellipseIn: CGRect(x: x, y: y, width: r * 2, height: r * 2)), Crayon.yellow, 0.5)
                    }
                    let moon = Path(ellipseIn: CGRect(x: w * 0.7, y: h * 0.2, width: 34, height: 34))
                        .subtracting(Path(ellipseIn: CGRect(x: w * 0.7 + 11, y: h * 0.2 - 5, width: 32, height: 32)))
                    fill(moon, Crayon.yellow, 0.5)
                }
                if scene == 0 {
                    // The sea, a far headland, a curve of sand, and green ground in front.
                    fill(Path(CGRect(x: 0, y: horizon, width: w, height: h * 0.34)), Crayon.blue, 0.2)
                    var headland = Path()
                    headland.move(to: CGPoint(x: 0, y: horizon + 4))
                    headland.addCurve(to: CGPoint(x: w * 0.62, y: horizon + 6), control1: CGPoint(x: w * 0.12, y: horizon - h * 0.11),
                                      control2: CGPoint(x: w * 0.38, y: horizon - h * 0.09))
                    headland.addLine(to: CGPoint(x: 0, y: horizon + h * 0.08))
                    headland.closeSubpath()
                    fill(headland, Crayon.green, 0.26)
                    var ground = Path()
                    ground.move(to: CGPoint(x: 0, y: h * 0.56))
                    ground.addCurve(to: CGPoint(x: w, y: h * 0.70), control1: CGPoint(x: w * 0.25, y: h * 0.80), control2: CGPoint(x: w * 0.72, y: h * 0.78))
                    ground.addLine(to: CGPoint(x: w, y: h)); ground.addLine(to: CGPoint(x: 0, y: h)); ground.closeSubpath()
                    fill(ground.offsetBy(dx: 0, dy: -9), Crayon.yellow, 0.22)
                    fill(ground, Crayon.green, 0.2)
                } else {
                    // A plain with one round hill on it, and scrub in front.
                    fill(Path(CGRect(x: 0, y: horizon, width: w, height: h * 0.56)), Crayon.orange, 0.13)
                    var hill = Path()
                    hill.move(to: CGPoint(x: w * 0.2, y: horizon + 2))
                    hill.addCurve(to: CGPoint(x: w * 0.92, y: horizon + 2), control1: CGPoint(x: w * 0.3, y: horizon - h * 0.2),
                                  control2: CGPoint(x: w * 0.84, y: horizon - h * 0.19))
                    hill.closeSubpath()
                    fill(hill, Crayon.orange, 0.3)
                    var random = SeededRandom(1203)
                    for _ in 0..<26 {
                        let x = CGFloat(random.unit()) * w, y = horizon + h * 0.06 + CGFloat(random.unit()) * h * 0.36
                        let r = 6 + (y - horizon) / h * 30
                        fill(Path(ellipseIn: CGRect(x: x - r, y: y - r * 0.5, width: r * 2, height: r)), Crayon.green, 0.16)
                    }
                }
                if night {
                    // Two ears and two eyes, over the land.
                    let x = scene == 0 ? w * 0.2 : w * 0.56, y = scene == 0 ? horizon - h * 0.055 : horizon - h * 0.145
                    var ears = Path()
                    ears.addLines([CGPoint(x: x - 13, y: y + 6), CGPoint(x: x - 9, y: y - 9), CGPoint(x: x - 2, y: y + 2),
                                   CGPoint(x: x + 2, y: y + 2), CGPoint(x: x + 9, y: y - 9), CGPoint(x: x + 13, y: y + 6)])
                    ears.addQuadCurve(to: CGPoint(x: x - 13, y: y + 6), control: CGPoint(x: x, y: y + 16))
                    fill(ears, Crayon.brown, 0.75)
                    fill(Path(ellipseIn: CGRect(x: x - 7, y: y + 3, width: 3.4, height: 3.4)), Crayon.yellow, 0.9)
                    fill(Path(ellipseIn: CGRect(x: x + 3.6, y: y + 3, width: 3.4, height: 3.4)), Crayon.yellow, 0.9)
                }
                // The squiggle pattern along the foot of the page.
                var random = SeededRandom(909)
                var squiggles = Path()
                var y = h * 0.8
                while y < h + 6 {
                    var x = CGFloat(random.range(-8, 0))
                    while x < w {
                        let length = CGFloat(random.range(7, 15)), bend = CGFloat(random.range(-7, 7))
                        squiggles.move(to: CGPoint(x: x, y: y + CGFloat(random.range(-2.5, 2.5))))
                        squiggles.addQuadCurve(to: CGPoint(x: x + length, y: y + CGFloat(random.range(-3, 3))),
                                               control: CGPoint(x: x + length / 2, y: y + bend))
                        x += length + CGFloat(random.range(3, 7))
                    }
                    y += 7.5
                }
                // Inside the frame, so the border and its words read all the way round.
                if !quiet && !name.isEmpty { context.clip(to: Path(CGRect(x: gutter + 22, y: 0, width: w - gutter - 44, height: h - 22))) }
                context.stroke(squiggles, with: .linearGradient(Gradient(colors: [Crayon.slate.opacity(0), Crayon.slate.opacity(0.85)]),
                                                                startPoint: CGPoint(x: 0, y: h * 0.8), endPoint: CGPoint(x: 0, y: h)),
                               style: StrokeStyle(lineWidth: 1.1, lineCap: .round))
            }
            // The page fades to plain paper at the foot, under the pattern.
            .mask {
                LinearGradient(stops: [.init(color: .black, location: 0), .init(color: .black, location: 0.66),
                                       .init(color: .black.opacity(0.8), location: 1)], startPoint: .top, endPoint: .bottom)
            }
            // The line work catches the light as the phone is tilted (Tom, 3 December 2026), as the shiny inks
            // on a passport page do. With Reduce Motion the band of light stays where it is.
            if !quiet && style != "matt" {
                if sweep && !reduceMotion {
                    TimelineView(.animation) { timeline in
                        let t = timeline.date.timeIntervalSinceReferenceDate
                        GuillocheShine(lean: CGSize(width: sin(t * 1.2), height: cos(t * 1.2) * 0.9), number: number, mark: mark)
                            .padding(.leading, gutter)
                    }
                } else {
                    GuillocheShine(lean: held ?? (reduceMotion ? .zero : tilt.lean), number: number, mark: mark)
                        .padding(.leading, gutter)
                }
            }
            Text("\(number)")
                .font(.system(size: 34, weight: .semibold, design: .rounded)).monospacedDigit()
                .foregroundStyle(Crayon.orange.opacity(night ? 0.75 : 0.7))
                .padding(.leading, name.isEmpty ? 18 + gutter : 45 + gutter).padding(.bottom, name.isEmpty ? 12 : 35)
        }
        .accessibilityHidden(true)
        .onAppear { if !reduceMotion && !sweep { tilt.start() } }
        .onDisappear { tilt.stop() }
    }
}

/// The guilloche on the passport page: every line is drawn by a rule, none by hand.
enum Guilloche {
    struct Layer {
        var path: Path
        var colour: Color
        var opacity: Double
        /// Full strength at the first height, gone by the second.
        var fade: (from: CGFloat, to: CGFloat)? = nil
        /// How much of the line is left below the fade: 0 is none.
        var floor: Double = 0
    }

    /// A rosette: one wavy ring, turned a little and drawn again, until the rings weave.
    /// `overtone` lays a second, smaller wave over the petals; `lean` draws each pass a little smaller than the
    /// last, so the weave winds inwards; `spin` turns the whole thing.
    static func rosette(_ centre: CGPoint, _ radius: CGFloat, petals: Double, turns: Int, depth: Double = 0.4,
                        overtone: (count: Double, amount: Double) = (0, 0), lean: Double = 0, spin: Double = 0) -> Path {
        var path = Path()
        for turn in 0..<turns {
            let phase = Double(turn) / Double(turns) * 2 * .pi / petals
            let size = (1 - lean * Double(turn) / Double(max(1, turns))) / (1 + overtone.amount)
            for step in 0...300 {
                let t = Double(step) / 300 * 2 * .pi
                let wave = 1 - depth + depth * cos(petals * (t + phase)) + overtone.amount * cos(overtone.count * (t - phase))
                let r = radius * CGFloat(wave * size)
                let point = CGPoint(x: centre.x + r * CGFloat(cos(t + spin)), y: centre.y + r * CGFloat(sin(t + spin)))
                if step == 0 { path.move(to: point) } else { path.addLine(to: point) }
            }
        }
        return path
    }

    /// A band of strands that cross one another, along a straight run.
    static func band(from start: CGPoint, length: CGFloat, strands: Int, swing: CGFloat, wave: Double, upright: Bool = false) -> Path {
        var path = Path()
        for strand in 0..<strands {
            let shift = Double(strand) / Double(strands) * 2 * .pi
            var along: CGFloat = 0
            while along <= length {
                let out = swing * CGFloat(sin(Double(along) / wave + shift))
                let point = upright ? CGPoint(x: start.x + out, y: start.y + along) : CGPoint(x: start.x + along, y: start.y + out)
                if along == 0 { path.move(to: point) } else { path.addLine(to: point) }
                along += 1.5
            }
        }
        return path
    }

    /// The second pass (Tom, 3 December 2026: "all connected, rather than multiple elements"). One field of
    /// lines runs from the band under the page's name to the foot, and ends on the frame. Where a medallion
    /// sits the lines part and flow round it, so the medallions lie in the field and not on top of it.
    /// One blue-grey ink throughout, with orange only where the page number is.
    /// The first pass is kept: "-debugGuilloche apart".
    /// The medallion, a child's own (Tom, 3 December 2026). The second go: every curve in it is an even one, the
    /// kind a toy with toothed wheels draws, the same all the way round (Tom: "more even with the
    /// rosette/spirograph shapes"; the first go laid a second wave over the petals and wound them inwards,
    /// which made them lopsided). And children's medallions differ in kind, not only in measure (Tom: Ollie's
    /// and Bea's "still feel somewhat similar").
    ///
    /// What goes into it:
    ///   - the birthday, which can be read back out: the day sets how many lobes the main band has (6 to 16),
    ///     the month how many the middle has (5 to 10), and the day how fine the outer ring is;
    ///   - the child's place among the family's children, by when they were added: it picks which of four
    ///     kinds of curve the main band is, so the first four children of a family never share a kind;
    ///   - the child's own record number, which no other child has, in this family or any other: it picks
    ///     the kind of the middle (always a different kind from the main band), how many times each curve
    ///     goes round before it closes, how open or tight its loops are, how the ring is woven, and which way
    ///     the whole thing is turned.
    /// A child's medallion is the same on every phone in the family, since all of this is stored and shared.
    /// With nothing given it is a plain one. The first go is kept: "-debugMedallionCurves first".
    struct Medallion: Equatable, Codable {
        /// The four kinds of even curve.
        enum Kind: Int, Codable { case weave, star, loops, circles }

        // The first go's measures, still used by "-debugMedallionCurves first".
        var ring = 27.0, petals = 9.0, turns = 7, middle = 6.0
        var depth = 0.4, overtone = 0.0, overtoneAmount = 0.0, lean = 0.0, spin = 0.0, ringDepth = 0.07, middleDepth = 0.4

        var mainKind = Kind.weave, mainLobes = 9, mainStep = 2, mainOpen = 0.5
        var middleKind = Kind.star, middleLobes = 6, middleStep = 1, middleOpen = 0.5
        var ringTurns = 3
        private var even = false

        init(born: Date? = nil, id: UUID? = nil, family: UUID? = nil, order: Int? = nil, name: String = "") {
            var day = 1, month = 1
            if let born {
                let parts = Calendar.current.dateComponents([.day, .month], from: born)
                day = parts.day ?? 1; month = parts.month ?? 1
                petals = Double(5 + day % 8)
                ring = Double(20 + day)
                turns = 4 + month % 4
                middle = Double(4 + month % 5)
                mainLobes = 6 + day % 11
                middleLobes = 5 + month % 6
            }
            guard let id else { return }
            let u = id.uuid
            let bytes = [u.0, u.1, u.2, u.3, u.10, u.11, u.12].map { Double($0) / 255 }
            depth = 0.3 + bytes[0] * 0.2
            overtone = [2.0, 3, 4, 5, 6, 7, 8, 10][Int(u.13) % 8] + petals
            overtoneAmount = 0.03 + bytes[1] * 0.11
            lean = bytes[2] * 0.22
            spin = bytes[3] * 2 * .pi
            ringDepth = 0.05 + bytes[4] * 0.06
            middleDepth = 0.28 + bytes[5] * 0.22
            guard UserDefaults.standard.string(forKey: "debugMedallionCurves") != "first" else { return }
            even = true
            // Siblings take the four kinds in turn, starting from a place that differs from family to family.
            let start = Int(family?.uuid.0 ?? u.4)
            mainKind = Kind(rawValue: (start + (order ?? Int(u.5))) % 4) ?? .weave
            middleKind = Kind(rawValue: (mainKind.rawValue + 1 + Int(u.10) % 3) % 4) ?? .star
            mainStep = Self.step(for: mainLobes, pick: Int(u.11))
            middleStep = Self.step(for: middleLobes, pick: Int(u.12))
            mainOpen = bytes[1]
            middleOpen = bytes[2]
            ringTurns = 2 + Int(u.14) % 3
            // The letters of the name, as one more thing no rule above uses (Tom, 3 December 2026). Capitals and
            // accents make no difference, so "Zoë" and "zoe" draw the same. How many letters there are sets how
            // many times the ring is woven; the letters added up set how open the main band's loops are; and the
            // letters in their order set how many times the main band goes round and nudge which way it is turned.
            // A child whose name is changed gets a changed medallion.
            let letters = name.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil).unicodeScalars
                .filter { CharacterSet.letters.contains($0) }.map { Int($0.value) }
            guard !letters.isEmpty else { return }
            ringTurns = 2 + letters.count % 3
            mainOpen = Double(letters.reduce(0, +) % 17) / 16
            let ordered = letters.reduce(UInt64(1469598103934665603)) { ($0 ^ UInt64($1)) &* 1099511628211 }
            mainStep = Self.step(for: mainLobes, pick: Int(u.11) &+ Int(ordered % 251))
            spin += Double(ordered % 360) / 360 * 2 * .pi
        }

        /// How many times a curve of this many lobes may go round before it closes: any number that shares no
        /// factor with the lobes, up to half of them. One of those, chosen by `pick`.
        private static func step(for lobes: Int, pick: Int) -> Int {
            func shared(_ a: Int, _ b: Int) -> Int { b == 0 ? a : shared(b, a % b) }
            let fits = (1...max(1, lobes / 2)).filter { shared($0, lobes) == 1 && $0 <= 5 }
            return fits[pick % fits.count]
        }

        /// One even curve, the same all the way round, inside a circle of this radius.
        private static func curve(_ kind: Kind, _ centre: CGPoint, _ radius: CGFloat, lobes: Int, step: Int, open: Double, spin: Double) -> Path {
            var path = Path()
            let k = Double(lobes), m = Double(step)
            func trace(_ point: (Double) -> (Double, Double), samples: Int) {
                for index in 0...samples {
                    let t = Double(index) / Double(samples) * 2 * .pi
                    let (x, y) = point(t)
                    let turned = CGPoint(x: centre.x + radius * CGFloat(x * cos(spin) - y * sin(spin)),
                                         y: centre.y + radius * CGFloat(x * sin(spin) + y * cos(spin)))
                    if index == 0 { path.move(to: turned) } else { path.addLine(to: turned) }
                }
            }
            switch kind {
            case .weave:
                // One wavy ring drawn again and again, each a little turned: the lace of a banknote.
                let depth = 0.26 + open * 0.2, passes = 3 + step
                for pass in 0..<passes {
                    let shift = Double(pass) / Double(passes) * 2 * .pi / k
                    trace({ t in let r = 1 - depth + depth * cos(k * (t + shift)); return (r * cos(t), r * sin(t)) }, samples: 300)
                }
            case .star:
                // A small wheel rolling inside a big one: points that cross through the middle.
                let b = 0.36 + open * 0.2, a = 1 - b
                // A curve with few lobes is drawn twice, the second half a lobe round, so none comes out thin.
                for pass in 0..<(lobes * step < 12 ? 2 : 1) {
                    let turn = Double(pass) * .pi / k
                    trace({ t in
                        let x = a * cos(m * t) + b * cos((k - m) * t), y = a * sin(m * t) - b * sin((k - m) * t)
                        return (x * cos(turn) - y * sin(turn), x * sin(turn) + y * cos(turn))
                    }, samples: 60 * lobes)
                }
            case .loops:
                // A small wheel rolling round the outside of a big one: a chain of loops facing outwards.
                let b = 0.2 + open * 0.16, a = 1 - b
                for pass in 0..<(lobes * step < 12 ? 2 : 1) {
                    let turn = Double(pass) * .pi / k
                    trace({ t in
                        let x = a * cos(m * t) + b * cos((k + m) * t), y = a * sin(m * t) + b * sin((k + m) * t)
                        return (x * cos(turn) - y * sin(turn), x * sin(turn) + y * cos(turn))
                    }, samples: 60 * lobes)
                }
            case .circles:
                // A ring of circles, each overlapping the next.
                let small = 0.34 + open * 0.14, count = lobes * (step > 2 ? 1 : 2)
                for index in 0..<count {
                    let turn = Double(index) / Double(count) * 2 * .pi
                    trace({ t in ((1 - small) * cos(turn) + small * cos(t), (1 - small) * sin(turn) + small * sin(t)) }, samples: 72)
                }
            }
            return path
        }

        /// The three woven parts, at any size: the ring, the petals and the middle.
        func ring(_ centre: CGPoint, _ radius: CGFloat) -> Path {
            Guilloche.rosette(centre, radius, petals: ring, turns: even ? ringTurns : 3, depth: even ? 0.07 : ringDepth, spin: spin)
        }
        func petals(_ centre: CGPoint, _ radius: CGFloat) -> Path {
            guard even else {
                return Guilloche.rosette(centre, radius, petals: petals, turns: turns, depth: depth, overtone: (overtone, overtoneAmount), lean: lean, spin: spin)
            }
            return Self.curve(mainKind, centre, radius, lobes: mainLobes, step: mainStep, open: mainOpen, spin: spin)
        }
        func middle(_ centre: CGPoint, _ radius: CGFloat) -> Path {
            guard even else { return Guilloche.rosette(centre, radius, petals: middle, turns: 5, depth: middleDepth, spin: -spin) }
            return Self.curve(middleKind, centre, radius, lobes: middleLobes, step: middleStep, open: middleOpen, spin: -spin)
        }
    }

    /// Where the sky medallion sits on a page of this size.
    static func sky(_ size: CGSize) -> CGPoint { CGPoint(x: size.width * 0.27, y: size.height * 0.26) }

    /// `hollow` leaves the inside of the sky medallion empty: the shine has Puggle there instead.
    static func layers(_ size: CGSize, mark: Medallion = Medallion(), lettered: Bool = false, hollow: Bool = false, ink: Int16? = nil) -> [Layer] {
        if UserDefaults.standard.string(forKey: "debugGuilloche") == "apart" || UserDefaults.standard.string(forKey: "debugGuilloche") == "strong" {
            return apart(size)
        }
        let w = size.width, h = size.height
        // With the words round the frame, the lines stop at a hairline inside them and not in among them.
        let inset: CGFloat = lettered ? 22 : 14
        // With the words there, the corner medallion sits inside the frame and not across it.
        let sky = Self.sky(size), low = CGPoint(x: w * 0.8, y: h * 0.63), corner = lettered ? CGPoint(x: 56, y: h - 56) : CGPoint(x: 30, y: h - 32)
        let skyRadius: CGFloat = 70, lowRadius: CGFloat = 48, cornerRadius: CGFloat = lettered ? 31 : 36
        let wells: [(CGPoint, CGFloat)] = [(sky, skyRadius + 5), (low, lowRadius + 4), (corner, cornerRadius + 3)]
        /// Pushes a point out of each medallion's circle, less the further away it is.
        func parted(_ point: CGPoint) -> CGPoint {
            var moved = point
            for (centre, radius) in wells {
                let dx = point.x - centre.x, dy = point.y - centre.y
                let distance = max(0.001, (dx * dx + dy * dy).squareRoot())
                let push = (distance * distance + radius * radius).squareRoot() - distance
                moved.x += dx / distance * push
                moved.y += dy / distance * push
            }
            return CGPoint(x: min(max(moved.x, inset), w - inset), y: min(max(moved.y, inset), h - inset))
        }
        func field(top: CGFloat, bottom: CGFloat, gap: CGFloat, _ height: (Double, Double) -> Double) -> Path {
            var path = Path()
            var line = 0
            var base = top
            while base < bottom {
                var x = inset
                var first = true
                var last = CGPoint.zero, lastX = inset
                func place(_ x: CGFloat) -> CGPoint { parted(CGPoint(x: x, y: base + CGFloat(height(Double(x), Double(line))))) }
                /// Where a line is carried round a medallion a short step along it becomes a long one round
                /// the circle, which drew as straight chords (Tom, 4 December 2026: "The guilloche pattern
                /// around the rosette could also be smoothed out"). Such a step is halved until it is short.
                func join(from a: CGFloat, _ start: CGPoint, to b: CGFloat, _ end: CGPoint, depth: Int) {
                    if depth < 7, abs(end.x - start.x) + abs(end.y - start.y) > 2.5 {
                        let middle = (a + b) / 2, point = place(middle)
                        join(from: a, start, to: middle, point, depth: depth + 1)
                        join(from: middle, point, to: b, end, depth: depth + 1)
                    } else {
                        path.addLine(to: end)
                    }
                }
                while x <= w - inset {
                    let point = place(x)
                    if first { path.move(to: point); first = false } else { join(from: lastX, last, to: x, point, depth: 0) }
                    last = point; lastX = x
                    x += 3
                }
                base += gap
                line += 1
            }
            return path
        }
        var layers: [Layer] = []
        let waves = field(top: 66, bottom: h - inset - 3, gap: 7) { x, line in 6 * sin(x / 34 + line * 0.32) + 2.5 * sin(x / 11 - line * 0.5) }
        let counter = field(top: 70, bottom: h * 0.45, gap: 14) { x, line in 9 * sin(-x / 26 + line * 0.6) }
        layers.append(Layer(path: waves, colour: Crayon.slate, opacity: 0.55, fade: (66, h * 0.5), floor: 0.22))
        layers.append(Layer(path: counter, colour: Crayon.blue, opacity: 0.3, fade: (66, h * 0.44)))
        layers.append(Layer(path: mark.ring(sky, skyRadius), colour: Crayon.slate, opacity: 0.55))
        if !hollow {
            let main = mark.petals(sky, skyRadius - 13)
            if let ink {
                // The child's own colour (Tom chose it, 3 December 2026), in its line ink (see `MedallionInk`).
                layers.append(Layer(path: main, colour: MedallionInk.line(ink), opacity: 1.1))
            } else {
                layers.append(Layer(path: main, colour: Crayon.blue, opacity: 0.45))
            }
            layers.append(Layer(path: mark.middle(sky, 27), colour: Crayon.slate, opacity: 0.5))
        }
        layers.append(Layer(path: rosette(low, lowRadius, petals: 21, turns: 3, depth: 0.08), colour: Crayon.slate, opacity: 0.4))
        layers.append(Layer(path: rosette(low, lowRadius - 10, petals: 7, turns: 6), colour: Crayon.blue, opacity: 0.36))
        layers.append(Layer(path: rosette(corner, cornerRadius, petals: 8, turns: 6), colour: Crayon.orange, opacity: 0.55))
        // The frame, and the woven band under the page's name, which runs from one side of it to the other.
        var frame = Path()
        frame.addPath(band(from: CGPoint(x: 8, y: 8), length: w - 16, strands: 4, swing: 3.2, wave: 5.2))
        frame.addPath(band(from: CGPoint(x: 8, y: h - 8), length: w - 16, strands: 4, swing: 3.2, wave: 5.2))
        frame.addPath(band(from: CGPoint(x: 8, y: 8), length: h - 16, strands: 4, swing: 3.2, wave: 5.2, upright: true))
        frame.addPath(band(from: CGPoint(x: w - 8, y: 8), length: h - 16, strands: 4, swing: 3.2, wave: 5.2, upright: true))
        frame.addPath(Path(CGRect(x: inset, y: inset, width: w - inset * 2, height: h - inset * 2)))
        frame.addPath(band(from: CGPoint(x: inset, y: 59), length: w - inset * 2, strands: 5, swing: 4.5, wave: 6.5))
        layers.append(Layer(path: frame, colour: Crayon.slate, opacity: 0.6))
        return layers
    }

    /// The first pass: waves, medallions, a band and a border, each its own piece.
    static func apart(_ size: CGSize) -> [Layer] {
        let w = size.width, h = size.height
        var layers: [Layer] = []
        // Two families of waves across the sky, running against each other.
        var waves = Path(), counter = Path()
        for line in 0..<30 {
            let base = 70 + CGFloat(line) * 6.5
            var x: CGFloat = 0
            waves.move(to: CGPoint(x: 0, y: base + 7 * CGFloat(sin(Double(line) * 0.32))))
            while x <= w {
                x += 4
                let y = base + 7 * CGFloat(sin(Double(x) / 34 + Double(line) * 0.32)) + 3 * CGFloat(sin(Double(x) / 11 - Double(line) * 0.5))
                waves.addLine(to: CGPoint(x: x, y: y))
            }
        }
        for line in 0..<15 {
            let base = 74 + CGFloat(line) * 13
            var x: CGFloat = 0
            counter.move(to: CGPoint(x: 0, y: base + 10 * CGFloat(sin(Double(line) * 0.6))))
            while x <= w {
                x += 4
                counter.addLine(to: CGPoint(x: x, y: base + 10 * CGFloat(sin(-Double(x) / 26 + Double(line) * 0.6))))
            }
        }
        layers.append(Layer(path: waves, colour: Crayon.slate, opacity: 0.55, fade: (60, h * 0.42)))
        layers.append(Layer(path: counter, colour: Crayon.blue, opacity: 0.34, fade: (60, h * 0.42)))
        // The medallion in the sky: a rosette in a rosette, in a fine ring.
        let sky = CGPoint(x: w * 0.25, y: h * 0.25)
        layers.append(Layer(path: rosette(sky, 80, petals: 27, turns: 3, depth: 0.07), colour: Crayon.slate, opacity: 0.5))
        layers.append(Layer(path: rosette(sky, 64, petals: 9, turns: 7), colour: Crayon.blue, opacity: 0.5))
        layers.append(Layer(path: rosette(sky, 31, petals: 6, turns: 5), colour: Crayon.pink, opacity: 0.55))
        // A second one low on the far side, and the one the page number sits on.
        let low = CGPoint(x: w * 0.84, y: h * 0.62)
        layers.append(Layer(path: rosette(low, 56, petals: 21, turns: 3, depth: 0.08), colour: Crayon.slate, opacity: 0.36))
        layers.append(Layer(path: rosette(low, 44, petals: 7, turns: 6), colour: Crayon.green, opacity: 0.4))
        layers.append(Layer(path: rosette(CGPoint(x: 28, y: h - 30), 37, petals: 8, turns: 6), colour: Crayon.orange, opacity: 0.6))
        // A woven band under the page's name.
        layers.append(Layer(path: band(from: CGPoint(x: w * 0.3, y: 60), length: w * 0.7 - 16, strands: 5, swing: 4.5, wave: 6.5),
                            colour: Crayon.slate, opacity: 0.5))
        // The border: a braid round the page with a hairline inside it.
        var border = Path()
        border.addPath(band(from: CGPoint(x: 8, y: 8), length: w - 16, strands: 4, swing: 3.2, wave: 5.2))
        border.addPath(band(from: CGPoint(x: 8, y: h - 8), length: w - 16, strands: 4, swing: 3.2, wave: 5.2))
        border.addPath(band(from: CGPoint(x: 8, y: 8), length: h - 16, strands: 4, swing: 3.2, wave: 5.2, upright: true))
        border.addPath(band(from: CGPoint(x: w - 8, y: 8), length: h - 16, strands: 4, swing: 3.2, wave: 5.2, upright: true))
        border.addPath(Path(CGRect(x: 14, y: 14, width: w - 28, height: h - 28)))
        layers.append(Layer(path: border, colour: Crayon.slate, opacity: 0.6))
        return layers
    }

    /// On the light page the lines are printed paler (Tom, 3 December 2026: the first strong page was too much
    /// in light). That page is kept: "-debugGuilloche strong".
    static let lightStrength = UserDefaults.standard.string(forKey: "debugGuilloche") == "strong" ? 1.0 : 0.6

    /// Drawn in each layer's own colour, or all in white when `plain` (for the shine to show through).
    static func draw(_ layers: [Layer], in context: GraphicsContext, night: Bool, plain: Bool = false) {
        let style = StrokeStyle(lineWidth: plain ? 1 : 0.75, lineCap: .round, lineJoin: .round)
        for layer in layers {
            let colour = plain ? Color.white : layer.colour.opacity(min(1, layer.opacity * (night ? 1.15 : lightStrength)))
            if let fade = layer.fade {
                context.stroke(layer.path, with: .linearGradient(Gradient(colors: [colour, colour.opacity(layer.floor)]),
                                                                 startPoint: CGPoint(x: 0, y: fade.from), endPoint: CGPoint(x: 0, y: fade.to)), style: style)
            } else {
                context.stroke(layer.path, with: .color(colour), style: style)
            }
        }
    }
}

/// The guilloche lines, in white, for the shine to show through. It takes no tilt,
/// so it is drawn once and not again as the phone moves.
/// Hidden in the sky medallion is Puggle (Tom, 3 December 2026), ruled in fine lines that are not printed
/// on the page at all: she shows only where the light falls on her, as a passport's hidden picture does.
/// Off for now: on the pages tried, the first stamp sits over the medallion and her lines are lost among the
/// rosette's printed ones, so she cannot be made out. "-debugHidden on" shows the attempt.
private struct GuillocheLines: View {
    var number: Int
    var mark: Guilloche.Medallion
    private let hidden = UserDefaults.standard.string(forKey: "debugHidden") == "on"
    var body: some View {
        GeometryReader { geometry in
            let sky = Guilloche.sky(geometry.size)
            ZStack(alignment: .topLeading) {
                Canvas { context, size in
                    Guilloche.draw(Guilloche.layers(size, mark: mark, lettered: true, hollow: hidden), in: context, night: false, plain: true)
                }
                if hidden {
                    // Her face in line work: head, curl, flower, eyes and bill. No mouth, and the bill as it always is.
                    Canvas { context, size in
                        let c = CGPoint(x: size.width / 2, y: size.height / 2 + 3)
                        func oval(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> Path {
                            Path(ellipseIn: CGRect(x: c.x + x - w / 2, y: c.y + y - h / 2, width: w, height: h))
                        }
                        var lines = Path()
                        for step in 0..<3 { lines.addPath(oval(0, 0, 70 - CGFloat(step) * 5, 58 - CGFloat(step) * 5)) }
                        // The curl on top, and the flower beside it.
                        lines.move(to: CGPoint(x: c.x - 4, y: c.y - 28))
                        lines.addQuadCurve(to: CGPoint(x: c.x + 5, y: c.y - 37), control: CGPoint(x: c.x - 9, y: c.y - 41))
                        for petal in 0..<5 {
                            let turn = Double(petal) / 5 * 2 * .pi
                            lines.addPath(oval(22 + 5 * CGFloat(cos(turn)), -27 + 5 * CGFloat(sin(turn)), 7, 7))
                        }
                        context.stroke(lines, with: .color(.white), style: StrokeStyle(lineWidth: 1.1, lineCap: .round))
                        context.fill(oval(-13, -4, 6, 6), with: .color(.white))
                        context.fill(oval(13, -4, 6, 6), with: .color(.white))
                        // The bill, ruled across.
                        let bill = oval(0, 13, 40, 17)
                        var ruled = context
                        ruled.clip(to: bill)
                        var rules = Path()
                        var y = c.y + 4
                        while y < c.y + 24 {
                            rules.move(to: CGPoint(x: c.x - 22, y: y)); rules.addLine(to: CGPoint(x: c.x + 22, y: y))
                            y += 2.2
                        }
                        ruled.stroke(rules, with: .color(.white), lineWidth: 1.1)
                        context.stroke(bill, with: .color(.white), lineWidth: 1.2)
                    }
                    .frame(width: 96, height: 96)
                    .position(sky)
                }
            }
        }
    }
}

/// Light on the line work, which moves over it as the phone leans. The second pass (Tom, 3 December 2026):
/// a soft pool of pale light that goes whichever way the phone tips, up and down as well as side to side,
/// in place of a rainbow band that slid one way. The band is kept: "-debugShine band".
struct GuillocheShine: View {
    @Environment(\.colorScheme) private var scheme
    /// How far the phone leans from where it was held, each way, from -1 to 1.
    var lean: CGSize
    var number: Int
    var mark = Guilloche.Medallion()

    var body: some View {
        let night = scheme == .dark
        Group {
            if UserDefaults.standard.string(forKey: "debugShine") == "band" {
                let middle = 0.42 + lean.width * 0.62, rise = lean.height * 0.35
                let strength = night ? 1.0 : (Guilloche.lightStrength < 1 ? 0.7 : 0.95)
                LinearGradient(stops: [.init(color: .clear, location: 0.39),
                                       .init(color: (night ? Color(hex: 0x8FF2E3) : Color(hex: 0x00A7A0)).opacity(strength), location: 0.45),
                                       .init(color: (night ? Color(hex: 0xFFF1A8) : Color(hex: 0xE8A200)).opacity(strength), location: 0.5),
                                       .init(color: (night ? Color(hex: 0xFFB3D9) : Color(hex: 0xE0368A)).opacity(strength), location: 0.55),
                                       .init(color: .clear, location: 0.61)],
                               startPoint: UnitPoint(x: middle - 0.9, y: 0.25 + rise), endPoint: UnitPoint(x: middle + 0.9, y: 0.75 + rise))
            } else {
                // Pale gold at the middle, cooling to a sea green before it goes.
                let core = night ? Color(hex: 0xFFF3D2).opacity(0.8) : Color(hex: 0xB98A2E).opacity(0.6)
                let rim = night ? Color(hex: 0xBDE9E2).opacity(0.4) : Color(hex: 0x3F9A96).opacity(0.3)
                RadialGradient(stops: [.init(color: core, location: 0), .init(color: rim, location: 0.6), .init(color: rim.opacity(0), location: 1)],
                               center: UnitPoint(x: 0.5 + lean.width * 0.5, y: 0.42 + lean.height * 0.46), startRadius: 0, endRadius: 200)
            }
        }
        .mask { GuillocheLines(number: number, mark: mark) }
        .allowsHitTesting(false)
    }
}

/// Reads how the phone is leaning, from the pull of gravity, measured from the way it is being held.
/// What counts as "held" drifts slowly to the present lean, so any way of holding the phone works.
@MainActor
final class TiltReader: ObservableObject {
    @Published var lean = CGSize.zero
    private let manager = CMMotionManager()
    private var rest: (x: Double, y: Double)?

    func start() {
        guard manager.isDeviceMotionAvailable, !manager.isDeviceMotionActive else { return }
        manager.deviceMotionUpdateInterval = 1.0 / 30
        manager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let gravity = motion?.gravity else { return }
            let x = gravity.x, y = gravity.y
            MainActor.assumeIsolated { self?.took(x, y) }
        }
    }

    func stop() {
        manager.stopDeviceMotionUpdates()
        rest = nil
    }

    private func took(_ x: Double, _ y: Double) {
        var held = rest ?? (x, y)
        held.x += (x - held.x) * 0.004
        held.y += (y - held.y) * 0.004
        rest = held
        lean = CGSize(width: max(-1, min(1, (x - held.x) / 0.35)), height: max(-1, min(1, (held.y - y) / 0.35)))
    }
}

/// A mock-up for the moment a child is added (Tom, 3 December 2026), after the way a watch is paired with a
/// phone, where lines wind themselves into a rosette with words round it. The idea is taken, not the picture.
/// Ours is the child's own medallion, the one printed on their page of firsts: its lines are drawn one pass
/// after another, as a pen on a wheel draws them, the name and birthday are set round the rim a letter at a
/// time, and the child's initial lands in the middle.
/// The first version began as a cloud of dots that gathered into the lines. Tom: the watch has dots because
/// the phone reads them to pair, and we have nothing to pair, so they are gone ("-debugMedallionDots 1" shows them).
/// Shown with "-debugBook Ollie -debugBookStyle medallion". Tap to play it again. With Reduce Motion it is
/// simply there, finished.
struct MedallionWelcomeMock: View {
    @ObservedObject var child: Child
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var scheme
    @State private var started = Date()
    /// Set where the mark is shown for real, after a child is added (Tom, 3 December 2026): a button with this
    /// label sits at the foot and calls `onDone`. Without it this is the mock-up, with no way on.
    var doneLabel = "Continue"
    var onDone: (() -> Void)? = nil
    /// For a still picture: "-debugMedallionAt 2.2" holds the animation at that many seconds.
    private let heldAt = UserDefaults.standard.string(forKey: "debugMedallionAt").flatMap(Double.init)

    private struct Dot { var home: CGPoint; var from: CGPoint; var wait: Double }
    /// The mark and its three curves, worked out once when the page appears: doing it on every frame cost enough
    /// to drop frames (Tom, 3 December 2026: the drawing wanted to be faster, or 60 frames a second).
    @State private var kept: (mark: Guilloche.Medallion, lines: [Path])?
    private let dotted = UserDefaults.standard.string(forKey: "debugMedallionDots") == "1"
    /// Where the child's initial goes (Tom, 3 December 2026: the disc in the middle covers some of the shapes).
    /// "disc" is the first way, in the middle; "small" a smaller disc there; "heading" beside the words
    /// under the mark; "none" nowhere, the name being on the rim already.
    /// Tom chose "heading" (3 December 2026); the others are kept.
    private let initialPlace = UserDefaults.standard.string(forKey: "debugMedallionInitial") ?? "heading"
    /// Light and sound as the mark is finished (Tom, 3 December 2026, after the way a level ends in Monument
    /// Valley: the idea only). A soft note and a light tap as each line closes, then one pass of light out
    /// through the whole rosette with a chord and a soft swell under the hand. The silent way is kept:
    /// "-debugMedallionGlow off".
    private let glows = UserDefaults.standard.string(forKey: "debugMedallionGlow") != "off"
    /// A mock-up of the mark going to where it lives (Tom, 3 December 2026: "Yes please"): on Done a small
    /// book in the child's colour comes up from the foot, the mark shrinks and settles on its cover as a
    /// seal, and the book slips away again. The book has no home in the app yet (it is a trial under
    /// Settings), so the book shown here stands for it. Tom turned it on (3 December 2026: "Yes, but it still
    /// needs work"); closing at once is kept: "-debugMedallionFly off".
    /// "-debugMedallionFlyAt 0.8" holds it that many seconds in, for a still.
    private let flies = UserDefaults.standard.string(forKey: "debugMedallionFly") != "off"
    /// How it goes (Tom, 3 December 2026): "The passport book should slide in underneath the mark and it
    /// presses (think letterpress) into the page ... the bottom bar could slide up and then the passport could
    /// shrink down in below the 'passport' tab". A passport page with its own paper comes up under the mark,
    /// the mark is pressed into it, a bar with a Passport tab comes up, and the book shrinks away under that
    /// tab. The bar is drawn here: the app has no Passport tab yet. The first try, a small book the mark
    /// drops on to, is kept: "-debugMedallionFly book".
    private let smallBook = UserDefaults.standard.string(forKey: "debugMedallionFly") == "book"
    @State private var barUp = false
    @State private var tabLit = false
    /// Where the mark is pressed (Tom, 3 December 2026: "on a page within the passport, or on the front
    /// leather(?) cover instead?"). A mock-up of the cover: the closed book slides under, and the mark turns
    /// from ink to a stamping in the leather, as a passport's crest is. "-debugMedallionFly cover", with
    /// "-debugMedallionFoil gold" (foil in the stamping, the default) or "bare" (pressed in and left).
    /// Tom liked both the foil and the bare pressing (3 December 2026) and may let parents change their
    /// cover later. Until then the cover in gold foil is what plays; the page is kept: "-debugMedallionFly page".
    private let onCover = UserDefaults.standard.string(forKey: "debugMedallionFly") != "page"
    private let bareStamp = UserDefaults.standard.string(forKey: "debugMedallionFoil") == "bare"
    private let flyHeldAt = UserDefaults.standard.string(forKey: "debugMedallionFlyAt").flatMap(Double.init)
    @State private var leaving: Date?
    /// When the light sets out, in seconds from the start: everything on the rim is in place by then.
    private static let glowAt = 3.6

    /// Set to show only the finished mark as a stamping, with nothing moving and no sound: for the cover of
    /// the book where it is kept. True leaves it bare; false fills it with foil.
    var stampedBare: Bool? = nil

    var body: some View {
        if let stampedBare { stamping(bare: stampedBare) } else { whole }
    }

    /// The finished mark cut out of foil, or of the darkened leather, with the shadow and lit edge of a pressing.
    private func stamping(bare: Bool) -> some View {
        let mark = child.medallion
        return ZStack {
            Color.black.opacity(0.55)
                .mask { Canvas { context, size in draw(in: context, size: size, mark: mark, time: 99) } }
                .offset(x: -0.5, y: -0.8)
            if bare {
                Color.white.opacity(0.35)
                    .mask { Canvas { context, size in draw(in: context, size: size, mark: mark, time: 99) } }
                    .offset(x: 0.5, y: 0.8)
            }
            Group {
                if bare { Color.black.opacity(0.5) } else {
                    LinearGradient(colors: [Color(hex: 0xF6E3A4), Color(hex: 0xD2A640), Color(hex: 0xFBEFC4), Color(hex: 0xC9972E)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                }
            }
            .mask { Canvas { context, size in draw(in: context, size: size, mark: mark, time: 99) } }
        }
        .frame(width: 330, height: 330)
        .accessibilityHidden(true)
    }

    private var whole: some View {
        let mark = kept?.mark ?? child.medallion
        let name = child.displayName
        return GeometryReader { page in
        ZStack {
            Palette.sand.ignoresSafeArea()
            TimelineView(.animation(minimumInterval: 1.0 / 120, paused: (reduceMotion || heldAt != nil) && leaving == nil)) { timeline in
                // Once it is leaving the mark is whole, however far the drawing had got.
                let going = flyHeldAt ?? leaving.map { timeline.date.timeIntervalSince($0) }
                let time = going != nil ? 99 : heldAt ?? (reduceMotion ? 99 : timeline.date.timeIntervalSince(started))
                let fly = going ?? 0
                // The book comes up, the mark travels, lands, and the book slips away.
                let risen = ease(fly / 0.45) - ease((fly - 1.15) / 0.4)
                let travel = ease((fly - 0.12) / 0.8)
                let landed = swell((fly - 0.86) / 0.3)
                let bookY = page.size.height - 150 + (1 - risen) * 320
                let drop = (page.size.height - 172) - (page.size.height / 2 - 62)
                // The newer way: the page slides under, the mark is pressed in, and both shrink to the tab.
                let slid = ease(fly / 0.55)
                let pressed = ease((fly - 0.62) / 0.14)
                let dip = pressed - 0.55 * ease((fly - 0.85) / 0.3)
                let shrink = ease((fly - 1.6) / 0.7)
                let small = 1 - 0.93 * shrink
                let toTab = CGSize(width: (page.size.width - 48) * 0.4, height: page.size.height / 2 + 62 + 34)
                let gone = 1 - ease((fly - 2.15) / 0.15)
                // On the cover the ink gives way to the stamping as the leather comes under it.
                let stamped = onCover ? ease((fly - 0.3) / 0.35) : 0
                ZStack {
                if going != nil, smallBook {
                    PassportCoverMock(name: name, colour: MedallionInk.line(child.colourIndex))
                        .frame(width: 132, height: 184)
                        .scaleEffect(1 - 0.04 * landed)
                        .position(x: page.size.width / 2, y: bookY)
                }
                VStack(spacing: 30) {
                    ZStack {
                        Canvas { context, size in draw(in: context, size: size, mark: mark, time: time) }
                            .opacity(1 - stamped)
                        if stamped > 0 {
                            // The same drawing used as a cut-out: a shadow where the leather falls away, a
                            // lit edge below, and foil (or the darkened leather itself) in the pressing.
                            Group {
                                Color.black.opacity(0.55)
                                    .mask { Canvas { context, size in draw(in: context, size: size, mark: mark, time: time) } }
                                    .offset(x: -0.5, y: -0.8)
                                if bareStamp {
                                    Color.white.opacity(0.35)
                                        .mask { Canvas { context, size in draw(in: context, size: size, mark: mark, time: time) } }
                                        .offset(x: 0.5, y: 0.8)
                                }
                                Group {
                                    if bareStamp { Color.black.opacity(0.5) } else {
                                        LinearGradient(colors: [Color(hex: 0xF6E3A4), Color(hex: 0xD2A640), Color(hex: 0xFBEFC4), Color(hex: 0xC9972E)],
                                                       startPoint: .topLeading, endPoint: .bottomTrailing)
                                    }
                                }
                                .mask { Canvas { context, size in draw(in: context, size: size, mark: mark, time: time) } }
                            }
                            .opacity(stamped)
                        }
                    }
                        .frame(width: 330, height: 330)
                        // It comes up out of the page, a touch small, and grows to its size as it is drawn.
                        .scaleEffect(0.93 + 0.07 * ease(time / 3.4) + (glows ? 0.02 * swell((time - Self.glowAt) / 1.5) : 0))
                        .opacity(ease(time / 0.9))
                        // Leaving: it shrinks to a seal and goes down with the book.
                        .scaleEffect(smallBook ? 1 - 0.74 * travel : 1 - 0.03 * dip)
                        .background {
                            if going != nil, !smallBook {
                                ZStack {
                                    Group {
                                        if onCover {
                                            PassportLeatherMock(name: name, colour: MedallionInk.line(child.colourIndex), bare: bareStamp)
                                        } else {
                                            PassportPageMock(name: name, colour: MedallionInk.line(child.colourIndex))
                                        }
                                    }
                                        .frame(width: 356, height: 470)
                                        .offset(y: 24 + (1 - slid) * page.size.height)
                                    // The impression: the paper gives under the mark, darker at the upper edge
                                    // where it falls away from the light and brighter at the lower.
                                    Circle().fill(.black.opacity(0.03)).frame(width: 308, height: 308).opacity(pressed)
                                    Circle().strokeBorder(LinearGradient(colors: [.black.opacity(onCover ? 0.45 : 0.28), .clear, .white.opacity(onCover ? 0.3 : 0.9)],
                                                                         startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 2.5)
                                        .frame(width: 310, height: 310).blur(radius: 1.2).opacity(pressed)
                                }
                            }
                        }
                        .scaleEffect(smallBook ? 1 : small)
                        .offset(x: smallBook ? 0 : toTab.width * shrink,
                                y: smallBook ? drop * travel + (1 - (ease(fly / 0.45) - ease((fly - 1.15) / 0.4))) * (fly > 1 ? 320 : 0) : toTab.height * shrink)
                        .opacity(smallBook ? 1 : gone)
                        .accessibilityHidden(true)
                    VStack(spacing: 8) {
                        HStack(spacing: 10) {
                            // The initial beside the heading, as the child is shown everywhere else, so it need
                            // not sit on the mark: "-debugMedallionInitial heading".
                            if initialPlace == "heading" {
                                Text(String(name.prefix(1)).uppercased())
                                    .font(.system(size: 17, weight: .bold, design: .rounded))
                                    .foregroundStyle(Color(hex: 0x3A2A20))
                                    .frame(width: 34, height: 34)
                                    .background(Palette.childColours[Int(child.colourIndex) % Palette.childColours.count], in: Circle())
                                    .environment(\.colorScheme, .light)
                            }
                            Text("\(name)\u{2019}s mark").font(.title2.weight(.semibold))
                        }
                        Text("Made from \(name)\u{2019}s name and birthday. It is printed in \(name)\u{2019}s book of firsts.")
                            .font(.subheadline).foregroundStyle(Palette.muted).multilineTextAlignment(.center)
                    }
                    .padding(.horizontal, 40)
                    .opacity(ease((time - (dotted ? 5.2 : 3.3)) / 0.8) * (1 - ease(fly / 0.3)))
                    .offset(y: 8 * (1 - ease((time - (dotted ? 5.2 : 3.3)) / 0.8)))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
        }
        }
        .foregroundStyle(Palette.ink)
        .contentShape(Rectangle())
        .onTapGesture { if leaving == nil { started = Date() } }
        .task(id: started) {
            // The notes are one piece of sound, begun with the drawing; the taps are timed beside it.
            guard glows, !reduceMotion, heldAt == nil, !dotted else { return }
            Sounds.mark()
            for (at, feel) in [(1.7, Haptics.tap), (2.6, Haptics.tap), (Self.glowAt, Haptics.swell)] as [(Double, @MainActor () -> Void)] {
                let wait = at - Date().timeIntervalSince(started)
                if wait > 0 { try? await Task.sleep(for: .seconds(wait)) }
                if Task.isCancelled { return }
                feel()
            }
        }
        .onDisappear { Sounds.stop() }
        .onAppear {
            let mark = child.medallion, centre = CGPoint(x: 165, y: 165)
            kept = (mark, [mark.ring(centre, 112), mark.petals(centre, 94), mark.middle(centre, 44)])
        }
        .safeAreaInset(edge: .bottom) {
            // There from the start, so nobody has to wait for the drawing to finish.
            if let onDone {
                Button(doneLabel) {
                    guard flies, !reduceMotion else { return onDone() }
                    guard leaving == nil else { return }
                    Sounds.stop()
                    leaving = Date()
                    Task {
                        if smallBook {
                            try? await Task.sleep(for: .seconds(0.9))
                            Haptics.thud()
                            try? await Task.sleep(for: .seconds(0.65))
                        } else {
                            try? await Task.sleep(for: .seconds(0.68))
                            Haptics.thud()
                            try? await Task.sleep(for: .seconds(0.5))
                            withAnimation(.spring(duration: 0.45, bounce: 0.15)) { barUp = true }
                            try? await Task.sleep(for: .seconds(1.0))
                            Haptics.tap()
                            withAnimation(.spring(duration: 0.3, bounce: 0.4)) { tabLit = true }
                            try? await Task.sleep(for: .seconds(0.65))
                        }
                        onDone()
                    }
                }
                    .buttonStyle(PillButtonStyle())
                    .padding(.horizontal, 24)
                    .padding(.bottom, 12)
                    .opacity(leaving == nil ? 1 : 0)
                    .animation(.easeOut(duration: 0.2), value: leaving)
                    .overlay {
                        TabBarMock(lit: tabLit, colour: MedallionInk.line(child.colourIndex))
                            .padding(.horizontal, 24)
                            .padding(.bottom, 12)
                            .offset(y: barUp ? 0 : 140)
                            .opacity(barUp ? 1 : 0)
                    }
            }
        }
    }

    private func ease(_ x: Double) -> Double { let c = min(1, max(0, x)); return c * c * (3 - 2 * c) }
    /// Up from nothing and back to nothing, once, over 0 to 1.
    private func swell(_ x: Double) -> Double { x <= 0 || x >= 1 ? 0 : sin(x * .pi) * sin(x * .pi) }

    private func draw(in context: GraphicsContext, size: CGSize, mark: Guilloche.Medallion, time: Double) {
        let night = scheme == .dark
        let centre = CGPoint(x: size.width / 2, y: size.height / 2)
        let lines = kept?.lines ?? [mark.ring(centre, 112), mark.petals(centre, 94), mark.middle(centre, 44)]
        let ring = lines[0], petals = lines[1], middle = lines[2]
        let clock = time
        // Without the dots everything starts sooner.
        var time = dotted ? time : time + 2.2

        // 1. The dots: they drift in a loose cloud, then each swirls in to its place on a line.
        var random = SeededRandom(4242)
        var dots: [Dot] = []
        func place(_ radius: Double, _ count: Double, _ turns: Int, _ depth: Double, every: Int) {
            for turn in 0..<turns {
                let phase = Double(turn) / Double(turns) * 2 * .pi / count
                for step in stride(from: 0, to: 300, by: every) {
                    let t = Double(step) / 300 * 2 * .pi
                    let r = radius * (1 - depth + depth * cos(count * (t + phase)))
                    let far = random.range(20, 150), turnFar = random.range(0, 2 * .pi)
                    dots.append(Dot(home: CGPoint(x: r * cos(t), y: r * sin(t)),
                                    from: CGPoint(x: far * cos(turnFar), y: far * sin(turnFar)), wait: random.range(0, 0.7)))
                }
            }
        }
        place(112, mark.ring, 3, 0.07, every: 3)
        place(94, mark.petals, mark.turns, 0.4, every: 5)
        place(44, mark.middle, 5, 0.4, every: 10)
        let dotsGo = dotted ? 1 - ease((time - 3.0) / 1.0) : 0
        if dotsGo > 0 {
            let appear = ease(time / 0.6)
            for dot in dots {
                let gather = ease((time - 0.9 - dot.wait) / 1.7)
                // The cloud turns slowly; a dot's own swirl unwinds as it comes home.
                let swing = (1 - gather) * (1.6 + time * 0.35)
                let fromX = dot.from.x * cos(swing) - dot.from.y * sin(swing), fromY = dot.from.x * sin(swing) + dot.from.y * cos(swing)
                let x = fromX + (dot.home.x - fromX) * gather, y = fromY + (dot.home.y - fromY) * gather
                let r = 0.9 + 0.5 * (1 - gather)
                context.fill(Path(ellipseIn: CGRect(x: centre.x + x - r, y: centre.y + y - r, width: r * 2, height: r * 2)),
                             with: .color(Crayon.slate.opacity((night ? 0.9 : 0.75) * appear * dotsGo)))
            }
        }

        // 2. The lines are drawn: the ring, the petals and the middle, each starting before the last has finished
        // (Tom, 3 December 2026: "smooth out the animation, it also maybe shouldn't have hard edges"). The pen has
        // a soft tip: the newest stretch of each line fades out to nothing. And the whole rosette turns a little
        // as it is drawn and comes to rest, as a wound thing does.
        let fine = StrokeStyle(lineWidth: 0.9, lineCap: .round, lineJoin: .round)
        let tip = StrokeStyle(lineWidth: 0.9, lineCap: .butt, lineJoin: .round)
        var wound = context
        let settle = 1 - ease((time - 2.2) / 3.8)
        wound.translateBy(x: centre.x, y: centre.y)
        wound.rotate(by: .radians(-0.55 * settle * settle))
        wound.translateBy(x: -centre.x, y: -centre.y)
        func line(_ path: Path, _ colour: Color, _ opacity: Double, from start: Double, taking length: Double, soft: Double = 0.07) {
            let drawn = ease((time - start) / length)
            guard drawn > 0 else { return }
            // The soft stretch shrinks to nothing as the line closes, so the finished line is whole.
            let fade = min(soft, drawn, (1 - drawn) * 2)
            let firm = drawn - fade
            if firm > 0 { wound.stroke(path.trimmedPath(from: 0, to: firm), with: .color(colour.opacity(opacity)), style: fine) }
            let steps = 6
            for step in 0..<steps where fade > 0.0005 {
                let from = firm + fade * Double(step) / Double(steps), to = firm + fade * Double(step + 1) / Double(steps)
                wound.stroke(path.trimmedPath(from: from, to: to), with: .color(colour.opacity(opacity * (1 - (Double(step) + 0.5) / Double(steps)))), style: tip)
            }
        }
        line(ring, Crayon.slate, night ? 0.95 : 0.8, from: 2.4, taking: dotted ? 1.4 : 1.5, soft: 0.05)
        let band = MedallionInk.childs ? MedallionInk.line(child.colourIndex) : Crayon.blue
        line(petals, band, MedallionInk.childs ? 0.85 : (night ? 0.85 : 0.7), from: 2.7, taking: dotted ? 1.6 : 2.1)
        line(middle, Crayon.slate, night ? 0.9 : 0.75, from: dotted ? 3.1 : 3.3, taking: dotted ? 1.2 : 1.5)
        if !dotted { time -= 1.7 }

        // 3. The rim, set as a seal is (Tom, 3 December 2026: one line of letters spread round the whole rim was
        // too widely spaced). The name sits across the top at its natural spacing; the day of the week and the
        // date read left to right across the foot; a row of beads joins them at each side; and two fine circles
        // hold the lettering in. The day of the week is the extra thing to read: it is in the date already.
        // The first rim is kept: "-debugMedallionRim spread".
        if UserDefaults.standard.string(forKey: "debugMedallionRim") == "spread" {
            var words = child.displayName.uppercased()
            if let born = child.birthDate { words += "  \u{00B7}  BORN " + born.formatted(.dateTime.day().month(.wide).year()).uppercased() }
            words += "  \u{00B7}  "
            let letters = Array(words)
            for (index, letter) in letters.enumerated() {
                let shown = ease((time - 4.0 - Double(index) * 0.03) / 0.18)
                guard shown > 0 else { continue }
                var turned = context
                turned.translateBy(x: centre.x, y: centre.y)
                turned.rotate(by: .radians(Double(index) / Double(letters.count) * 2 * .pi))
                turned.opacity = shown
                turned.draw(Text(String(letter)).font(.system(size: 13, weight: .semibold, design: .rounded)).foregroundStyle(Palette.ink),
                            at: CGPoint(x: 0, y: -134 - (1 - shown) * 4))
            }
        } else {
            let rim: CGFloat = 133
            // The rim's circles come up out of nothing, the inner one first, as they are drawn round.
            for (index, radius) in ([rim - 13, rim + 13, rim + 15.5] as [CGFloat]).enumerated() {
                let held = ease((time - 1.0 - Double(index) * 0.2) / 1.6)
                guard held > 0 else { continue }
                let circle = Path { $0.addArc(center: centre, radius: radius, startAngle: .degrees(-90), endAngle: .degrees(270), clockwise: false) }
                let fade = min(0.12, held, (1 - held) * 2), firm = held - fade
                let ink = Crayon.slate.opacity(night ? 0.9 : 0.7)
                if firm > 0 { context.stroke(circle.trimmedPath(from: 0, to: firm), with: .color(ink), lineWidth: 0.8) }
                for step in 0..<10 where fade > 0.0005 {
                    context.stroke(circle.trimmedPath(from: firm + fade * Double(step) / 10, to: firm + fade * Double(step + 1) / 10),
                                   with: .color(ink.opacity(1 - (Double(step) + 0.5) / 10)), lineWidth: 0.8)
                }
            }
            /// Sets a line of letters on the rim, centred on the top or the foot, and returns how much of the circle it took.
            func set(_ words: String, size: CGFloat, gap: CGFloat, foot: Bool, from start: Double) -> Double {
                let glyphs = Array(words).map { context.resolve(Text(String($0)).font(.system(size: size, weight: .semibold, design: .rounded)).foregroundStyle(Palette.ink)) }
                let widths = glyphs.map { $0.measure(in: CGSize(width: 100, height: 100)).width + gap }
                let whole = Double(widths.reduce(0, +) / rim)
                var along = -whole / 2
                for (index, glyph) in glyphs.enumerated() {
                    let half = Double(widths[index] / rim) / 2
                    let shown = ease((time - start - Double(index) * 0.035) / 0.45)
                    if shown > 0 {
                        var turned = context
                        turned.translateBy(x: centre.x, y: centre.y)
                        // Across the foot the letters stand the other way up, so they read from the left.
                        turned.rotate(by: .radians(foot ? -(along + half) : along + half))
                        turned.opacity = shown
                        // Each letter settles on to the rim from a little outside it.
                        turned.draw(glyph, at: CGPoint(x: 0, y: (foot ? rim : -rim) * (1 + 0.035 * (1 - shown))))
                    }
                    along += half * 2
                }
                return whole
            }
            let top = set(child.displayName.uppercased(), size: 15, gap: 5, foot: false, from: 2.6)
            var foot = 0.0
            // More to read, if a parent chooses to give it (Tom, 3 December 2026: "allow those other options for
            // the rim, but should make them optional"): the time, the place and the weight at birth. None is
            // stored yet, so here they come from launch settings: "-debugRimTime 7.42am", "-debugRimPlace
            // Melbourne", "-debugRimWeight 3.4kg". The time joins the date; the place and the weight take
            // the two sides, in place of the beads there.
            // What the parent gave under the child's details; a launch setting stands in where there is none.
            let extra = { (key: String) in UserDefaults.standard.string(forKey: key)?.uppercased() }
            let timeBorn = child.birthMinutes.flatMap { minutes in
                Calendar.current.date(bySettingHour: minutes.intValue / 60, minute: minutes.intValue % 60, second: 0, of: child.birthDate ?? .now)
            }?.formatted(date: .omitted, time: .shortened).uppercased() ?? extra("debugRimTime")
            let placeBorn = child.birthPlace?.uppercased() ?? extra("debugRimPlace")
            let weightBorn = child.birthWeight.map { Units.birthWeight($0.doubleValue).uppercased() } ?? extra("debugRimWeight")
            if let born = child.birthDate {
                let day = born.formatted(.dateTime.weekday(.wide)).uppercased()
                let date = born.formatted(.dateTime.day().month(.wide).year()).uppercased()
                let time = timeBorn.map { " \u{00B7} \($0)" } ?? ""
                foot = set("BORN \(day) \(date)\(time)", size: 11.5, gap: 2.4, foot: true, from: 2.8)
            }
            let sides = [placeBorn, weightBorn]
            // The beads, from the end of the name round to the start of the date, on each side.
            let beads = ease((time - 3.3) / 0.8)
            if beads > 0 {
                let from = top / 2 + 0.16, to = Double.pi - foot / 2 - 0.16
                if to > from {
                    let count = max(1, Int((to - from) / 0.075))
                    for (which, side) in [-1.0, 1.0].enumerated() {
                        // A side with words on it: they run down it, with beads above and below.
                        var taken = 0.0
                        if let words = sides[which] {
                            // A long place is set smaller, so it stays on its side of the rim.
                            let glyphs = Array(words).map { context.resolve(Text(String($0)).font(.system(size: words.count > 14 ? 9 : 11.5, weight: .semibold, design: .rounded)).foregroundStyle(Palette.ink)) }
                            let widths = glyphs.map { Double(($0.measure(in: CGSize(width: 100, height: 100)).width + 2.4) / rim) }
                            taken = widths.reduce(0, +)
                            let middle = (from + to) / 2
                            // On the left the words climb, on the right they come down, so both read from the left.
                            var along = side < 0 ? -(middle + taken / 2) : middle - taken / 2
                            for (index, glyph) in glyphs.enumerated() {
                                var turned = context
                                turned.translateBy(x: centre.x, y: centre.y)
                                turned.rotate(by: .radians(along + widths[index] / 2))
                                turned.opacity = beads
                                turned.draw(glyph, at: CGPoint(x: 0, y: -rim))
                                along += widths[index]
                            }
                        }
                        for bead in 0...count {
                            let reach = from + (to - from) * Double(bead) / Double(count)
                            if taken > 0, abs(reach - (from + to) / 2) < taken / 2 + 0.07 { continue }
                            let angle = side * reach
                            let big = bead == count / 2 && taken == 0
                            let r: CGFloat = big ? 2.6 : 1.1
                            let x = centre.x + rim * CGFloat(sin(angle)), y = centre.y - rim * CGFloat(cos(angle))
                            context.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)),
                                         with: .color((big ? Palette.childColour(child.colourIndex) : Crayon.slate).opacity((big ? 1 : 0.8) * beads)))
                        }
                    }
                }
            }
        }

        // 3½. The light: once everything is in place a band of light sets out from the middle and passes out
        // through the lines to the rim, once. Each line brightens to the child's colour as the band crosses it
        // and is left as it was.
        let passing = glows && !dotted ? (clock - Self.glowAt) / 1.5 : 0
        if passing > 0, passing < 1 {
            let reach = 165 * (0.05 + 1.1 * ease(passing)), wide = 46.0
            let strength = min(1, passing / 0.15) * min(1, (1 - passing) / 0.3)
            // What colour the light is (Tom, 3 December 2026: "Should the glow be orange?" It was Bea's colour).
            // "child": the child's colour throughout. "gold": a warm gold for every child. "both": a gold
            // bloom behind, the lines lit in the child's colour. "-debugMedallionGlowColour".
            // Tom chose "both" (3 December 2026); the others are kept.
            let colouring = UserDefaults.standard.string(forKey: "debugMedallionGlowColour") ?? "both"
            let gold = Color(hex: night ? 0xFFD98A : 0xE8B23C)
            let light = colouring == "gold" ? Color(hex: night ? 0xFFE7B0 : 0xC9942A) : MedallionInk.line(child.colourIndex)
            let bloom = colouring == "child" ? light : gold
            func band(_ colour: Color) -> GraphicsContext.Shading {
                let stops: [Gradient.Stop] = [
                    .init(color: colour.opacity(0), location: max(0, (reach - wide) / 220)),
                    .init(color: colour, location: min(1, max(0.001, reach / 220))),
                    .init(color: colour.opacity(0), location: min(1, (reach + wide * 0.6) / 220)),
                ]
                return .radialGradient(Gradient(stops: stops), center: centre, startRadius: 0, endRadius: 220)
            }
            let rims = ([120, 146, 148.5] as [CGFloat]).map { Path(ellipseIn: CGRect(x: centre.x - $0, y: centre.y - $0, width: $0 * 2, height: $0 * 2)) }
            // A second way (Tom, 3 December 2026: "a glow or shine/shimmer", which is sleeker?): no bloom, only a
            // narrow glint that crosses the mark on a slant, as light crosses foil, with a thinner one behind
            // it. The lines it crosses turn gold for a moment. "-debugMedallionLight shine".
            // Tom chose the shine (3 December 2026: "I think the shine is better"); the glow is kept:
            // "-debugMedallionLight glow".
            if UserDefaults.standard.string(forKey: "debugMedallionLight") != "glow" {
                let slant = CGVector(dx: cos(0.35), dy: sin(0.35))
                func glint(_ along: Double, _ half: Double, _ colour: Color) -> GraphicsContext.Shading {
                    .linearGradient(Gradient(colors: [colour.opacity(0), colour, colour.opacity(0)]),
                                    startPoint: CGPoint(x: centre.x + slant.dx * (along - half), y: centre.y + slant.dy * (along - half)),
                                    endPoint: CGPoint(x: centre.x + slant.dx * (along + half), y: centre.y + slant.dy * (along + half)))
                }
                let along = -210 + 420 * ease(passing)
                // What colour the glint is (Tom, 3 December 2026: not sure it should be gold): "gold", the
                // child's colour ("child"), or plain light ("white"). "-debugMedallionShineColour".
                // Tom chose "white" (3 December 2026); the others are kept.
                let shineColour = UserDefaults.standard.string(forKey: "debugMedallionShineColour") ?? "white"
                let plain = shineColour == "white"
                let foil = plain ? Color.white
                    : shineColour == "child" ? (night ? Palette.childColour(child.colourIndex) : MedallionInk.line(child.colourIndex))
                    : Color(hex: night ? 0xFFF3D6 : 0xD9A531)
                context.drawLayer { lit in
                    if night { lit.blendMode = .plusLighter }
                    lit.opacity = min(1, passing / 0.1) * min(1, (1 - passing) / 0.1)
                    for path in lines + rims {
                        // Plain light by day has to cover the line to show, so it is drawn wider.
                        lit.stroke(path, with: glint(along, 26, foil), lineWidth: night ? 1.2 : (plain ? 2.4 : 1.6))
                        lit.stroke(path, with: glint(along - 46, 8, foil.opacity(0.75)), lineWidth: night ? 1.0 : (plain ? 2.0 : 1.3))
                    }
                }
            } else {
                // A soft halo round the lines, then the lines themselves lit.
                wound.drawLayer { halo in
                    halo.addFilter(.blur(radius: 5))
                    halo.opacity = (night ? 0.9 : 0.75) * strength
                    for path in lines + rims { halo.stroke(path, with: band(bloom), lineWidth: colouring == "child" ? 3.2 : 4.5) }
                }
                wound.drawLayer { lit in
                    lit.opacity = strength
                    if night { lit.blendMode = .plusLighter }
                    for path in lines + rims { lit.stroke(path, with: band(night ? .white : light), lineWidth: night ? 1.1 : 1.5) }
                }
            }
        }

        // 4. The child's initial lands in the middle, in their colour.
        let landed = initialPlace == "disc" || initialPlace == "small" ? ease((time - 3.4) / 0.8) : 0
        if landed > 0 {
            let small = initialPlace == "small"
            let r = (small ? 10 : 19) * (0.8 + 0.2 * landed)
            context.fill(Path(ellipseIn: CGRect(x: centre.x - r, y: centre.y - r, width: r * 2, height: r * 2)),
                         with: .color(Palette.childColour(child.colourIndex).opacity(landed)))
            var middleText = context
            middleText.opacity = landed
            middleText.draw(Text(String(child.displayName.prefix(1)).uppercased()).font(.system(size: small ? 11 : 19, weight: .bold, design: .rounded))
                .foregroundStyle(night ? Palette.ink : Color(hex: 0x3A2A20)), at: centre)
        }
    }
}

/// A passport page for the mark to be pressed into: the cover's edge in the child's colour behind, then a
/// page of its own paper, with grain, fine security lines, a hairline frame and the gutter's shadow.
struct PassportPageMock: View {
    let name: String
    let colour: Color

    var body: some View {
        ZStack {
            // The cover, showing round the page: the child's colour, deepened, with a leather grain.
            RoundedRectangle(cornerRadius: 16, style: .continuous).fill(colour)
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(.black.opacity(0.22)))
                .overlay(Image(uiImage: Grain.image).resizable(resizingMode: .tile).foregroundStyle(.black).opacity(0.16)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous)))
                .shadow(color: .black.opacity(0.25), radius: 14, y: 8)
            // The page.
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Palette.scrap)
                Canvas { context, size in
                    // Fine waves across the page, two sets crossing, as on the paper of a passport.
                    for set in 0..<2 {
                        for row in stride(from: -10.0, through: size.height + 10, by: 7) {
                            var wave = Path()
                            for x in stride(from: 0.0, through: size.width, by: 4) {
                                let y = row + 5 * sin(x / 26 + row / 40 + (set == 0 ? 0 : .pi)) * (set == 0 ? 1 : -1)
                                if x == 0 { wave.move(to: CGPoint(x: x, y: y)) } else { wave.addLine(to: CGPoint(x: x, y: y)) }
                            }
                            context.stroke(wave, with: .color((set == 0 ? Crayon.slate : colour).opacity(0.13)), lineWidth: 0.4)
                        }
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                Image(uiImage: Grain.image).resizable(resizingMode: .tile).foregroundStyle(Color(hex: 0x5A4320)).opacity(0.07)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                RoundedRectangle(cornerRadius: 6, style: .continuous).strokeBorder(Crayon.slate.opacity(0.35), lineWidth: 0.6).padding(10)
                RoundedRectangle(cornerRadius: 4, style: .continuous).strokeBorder(Crayon.slate.opacity(0.25), lineWidth: 0.4).padding(13)
                // The gutter: the page falls away into the spine on the left.
                LinearGradient(colors: [.black.opacity(0.16), .clear], startPoint: .leading, endPoint: .trailing)
                    .frame(width: 26).frame(maxWidth: .infinity, alignment: .leading)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                VStack {
                    Text("\(name.uppercased())\u{2019}S FIRSTS").font(.system(size: 9, weight: .semibold, design: .rounded)).tracking(2.2)
                    Spacer()
                    Text("1").font(.system(size: 9, weight: .semibold, design: .rounded))
                }
                .foregroundStyle(Crayon.slate.opacity(0.8))
                .padding(.vertical, 22)
            }
            .padding(.leading, 4).padding(.trailing, 9).padding(.vertical, 8)
        }
        .accessibilityHidden(true)
    }
}

/// The passport's front cover for the mark to be stamped into: leather in the child's colour, deepened, with
/// a grain, a pressed line round the edge, the spine on the left, and the child's name at the foot in the
/// same foil (or bare pressing) as the mark.
struct PassportLeatherMock: View {
    let name: String
    let colour: Color
    var bare = false

    var body: some View {
        let board = RoundedRectangle(cornerRadius: 16, style: .continuous)
        ZStack {
            board.fill(colour)
            board.fill(.black.opacity(0.34))
            // Light falls from the upper left.
            board.fill(LinearGradient(colors: [.white.opacity(0.10), .clear, .black.opacity(0.14)], startPoint: .topLeading, endPoint: .bottomTrailing))
            // The board's edge is rounded over: lit along the top and left, dark along the bottom and right.
            board.strokeBorder(LinearGradient(colors: [.white.opacity(0.30), .clear, .black.opacity(0.40)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 2.2)
                .blur(radius: 0.6).clipShape(board)
            Image(uiImage: Grain.image).resizable(resizingMode: .tile).foregroundStyle(.black).opacity(0.22).clipShape(board)
            Image(uiImage: Grain.image).resizable(resizingMode: .tile).foregroundStyle(.white).opacity(0.05).scaleEffect(x: -1).clipShape(board)
            // A line pressed in round the edge: dark, with a lit line just inside it.
            RoundedRectangle(cornerRadius: 9, style: .continuous).strokeBorder(.black.opacity(0.35), lineWidth: 1.2).padding(12)
            RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(.white.opacity(0.12), lineWidth: 0.8).padding(13.2)
            // The spine.
            LinearGradient(colors: [.black.opacity(0.35), .clear, .white.opacity(0.06), .clear], startPoint: .leading, endPoint: .trailing)
                .frame(width: 30).frame(maxWidth: .infinity, alignment: .leading).clipShape(board)
            // The hinge: a groove pressed in beside the spine where the board bends, dark with a lit lip
            // (Tom, 4 December 2026: the cover wants "the physical depth you would expect from a leather cover").
            // Off: on a soft passport cover it read as a crease (Tom, 4 December 2026: "What's the crease down
            // the left"). Kept: "-debugCoverHinge on".
            if UserDefaults.standard.string(forKey: "debugCoverHinge") == "on" {
            LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .black.opacity(0.34), location: 0.38),
                                   .init(color: .black.opacity(0.10), location: 0.62), .init(color: .white.opacity(0.16), location: 0.86),
                                   .init(color: .clear, location: 1)], startPoint: .leading, endPoint: .trailing)
                .frame(width: 9).padding(.leading, 21).frame(maxWidth: .infinity, alignment: .leading).clipShape(board)
            }
            // The padded board swells a little: lit across the upper left, falling off to the lower right.
            board.fill(RadialGradient(colors: [.white.opacity(0.09), .clear], center: UnitPoint(x: 0.36, y: 0.24), startRadius: 0, endRadius: 300))
            board.strokeBorder(LinearGradient(colors: [.white.opacity(0.16), .clear, .black.opacity(0.30)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 6)
                .blur(radius: 3).clipShape(board)
            VStack(spacing: 5) {
                Text(name.uppercased()).font(.system(size: 17, weight: .bold, design: .rounded)).tracking(5)
                Text("BOOK OF FIRSTS").font(.system(size: 9.5, weight: .semibold, design: .rounded)).tracking(3)
            }
            .foregroundStyle(bare ? AnyShapeStyle(.black.opacity(0.45))
                             : AnyShapeStyle(LinearGradient(colors: [Color(hex: 0xF6E3A4), Color(hex: 0xD2A640), Color(hex: 0xFBEFC4)], startPoint: .leading, endPoint: .trailing)))
            .shadow(color: .black.opacity(0.5), radius: 0, x: -0.4, y: -0.7)
            .frame(maxHeight: .infinity, alignment: .bottom)
            .padding(.bottom, 44)
        }
        .shadow(color: .black.opacity(0.28), radius: 14, y: 8)
        .accessibilityHidden(true)
    }
}

/// The passport's cover with the child's mark stamped into it, as it is left when the mark is made: the same
/// leather, pressing and foil as the ending of `MedallionWelcomeMock`. Drawn 356 by 470 and scaled to fit.
struct StampedPassportCover: View {
    @ObservedObject var child: Child
    /// True where the cover lies over the book's own pages and takes their size, whatever shape that is.
    var fills = false
    private let bare = UserDefaults.standard.string(forKey: "debugMedallionFoil") == "bare"

    var body: some View {
        GeometryReader { area in
            let scale = fills ? area.size.width / 356 : min(area.size.width / 356, area.size.height / 470)
            let tall = fills ? area.size.height / scale : 470
            ZStack {
                // The board has a thickness: its edge shows below and to the right.
                ForEach([5, 4, 3, 2, 1], id: \.self) { layer in
                    RoundedRectangle(cornerRadius: 16, style: .continuous).fill(MedallionInk.line(child.colourIndex))
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(.black.opacity(0.46 + 0.05 * Double(layer))))
                        .frame(width: 356, height: tall).offset(x: CGFloat(layer) * 0.9, y: CGFloat(layer) * 1.1)
                }
                PassportLeatherMock(name: child.displayName, colour: MedallionInk.line(child.colourIndex), bare: bare)
                    .frame(width: 356, height: tall)
                Group {
                    Circle().fill(.black.opacity(0.03)).frame(width: 308, height: 308)
                    Circle().strokeBorder(LinearGradient(colors: [.black.opacity(0.45), .clear, .white.opacity(0.3)],
                                                         startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 2.5)
                        .frame(width: 310, height: 310).blur(radius: 1.2)
                    MedallionWelcomeMock(child: child, stampedBare: bare)
                }
                .offset(y: -24)
            }
            .frame(width: 356, height: tall)
            .scaleEffect(scale)
            .frame(width: area.size.width, height: area.size.height)
        }
        .accessibilityElement()
        .accessibilityLabel("\(child.displayName)\u{2019}s passport, closed")
    }
}

/// The bar at the foot, drawn for the moment the mark goes to its book: the add-a-child sheet and first run
/// cover the real bar, so this stands in for it, with the same five pages.
struct TabBarMock: View {
    var lit: Bool
    let colour: Color

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array([("house", "Today"), ("calendar", "History"), ("chart.bar", "Insights"), ("person.2", "Family"), (PassportTab.symbol, PassportTab.name)].enumerated()), id: \.offset) { index, tab in
                VStack(spacing: 3) {
                    Image(systemName: index == 4 && lit ? "book.closed.fill" : tab.0).font(.system(size: 19, weight: .medium))
                    Text(tab.1).font(.system(size: 10, weight: .medium))
                }
                .foregroundStyle(index == 4 && lit ? colour : Palette.muted)
                .scaleEffect(index == 4 && lit ? 1.12 : 1)
                .frame(maxWidth: .infinity)
            }
        }
        .frame(height: 58)
        .background(.regularMaterial, in: Capsule())
        .overlay(Capsule().strokeBorder(.white.opacity(0.35), lineWidth: 0.6))
        .shadow(color: .black.opacity(0.12), radius: 10, y: 4)
        .accessibilityHidden(true)
    }
}

/// A small passport cover for the mark to land on: the child's colour, with a place for the seal and their
/// name under it. It stands for the book of firsts in the fly-to-book mock-up.
struct PassportCoverMock: View {
    let name: String
    let colour: Color

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12, style: .continuous).fill(colour)
            RoundedRectangle(cornerRadius: 12, style: .continuous).fill(.black.opacity(0.18))
            RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(.white.opacity(0.35), lineWidth: 1).padding(7)
            Circle().fill(Palette.sand).frame(width: 94, height: 94).offset(y: -22)
            VStack(spacing: 3) {
                Text(name.uppercased()).font(.system(size: 12, weight: .bold, design: .rounded)).tracking(2)
                Text("BOOK OF FIRSTS").font(.system(size: 7.5, weight: .semibold, design: .rounded)).tracking(1.4).opacity(0.85)
            }
            .foregroundStyle(.white)
            .offset(y: 56)
        }
        .shadow(color: .black.opacity(0.22), radius: 8, y: 5)
        .accessibilityHidden(true)
    }
}

extension Child {
    /// This child's medallion. Once it has been written down (`fixMedallion`) it is read back as it was, so a
    /// corrected name or birthday, or a phone in another time zone, never redraws it. Until then it is worked out.
    var medallion: Guilloche.Medallion {
        if let data = medallionRecipe?.data(using: .utf8), let fixed = try? JSONDecoder().decode(Guilloche.Medallion.self, from: data) {
            return fixed
        }
        return workedOutMedallion
    }

    /// From their birthday, their name, their own record number, and their place among the family's children
    /// by when they were added.
    var workedOutMedallion: Guilloche.Medallion {
        let siblings = (family?.children ?? []).sorted { ($0.createdAt ?? .distantPast, $0.id?.uuidString ?? "") < ($1.createdAt ?? .distantPast, $1.id?.uuidString ?? "") }
        return Guilloche.Medallion(born: birthDate, id: id, family: family?.id, order: siblings.firstIndex(of: self), name: name ?? "")
    }

    /// Writes the medallion down, once. Does nothing if it is already written.
    func fixMedallion() {
        guard medallionRecipe == nil, let data = try? JSONEncoder().encode(workedOutMedallion) else { return }
        medallionRecipe = String(data: data, encoding: .utf8)
    }
}

/// A sheet of medallions for made-up children, to see how names and birthdays come out (Tom, 3 December 2026).
/// Each row asks one question:
///   1. three children of one family, with different names and birthdays;
///   2. triplets: one family, one birthday, three names;
///   3. one name, three birthdays, in three families;
///   4. one name and one birthday, in three families: only the children's own numbers differ.
/// Each main band is in a child's colour; "-debugMedallionInk ink" draws them all in the one blue. "-debugMedallionSeed 2" deals other numbers.
/// The first sheet, twelve at random with no names, is kept: "-debugMedallionSheet random".
/// Shown with "-debugBook Ollie -debugBookStyle medallions".
struct MedallionSheetMock: View {
    private struct Entry { var name: String; var born: Date?; var mark: Guilloche.Medallion; var colour: Int16 }

    var body: some View {
        var random = SeededRandom(UInt64(UserDefaults.standard.integer(forKey: "debugMedallionSeed")) &+ 31)
        func number() -> UUID {
            var bytes = (0..<16).map { _ in UInt8(truncatingIfNeeded: random.next()) }
            bytes[6] = (bytes[6] & 0x0F) | 0x40; bytes[8] = (bytes[8] & 0x3F) | 0x80
            return UUID(uuid: (bytes[0], bytes[1], bytes[2], bytes[3], bytes[4], bytes[5], bytes[6], bytes[7],
                               bytes[8], bytes[9], bytes[10], bytes[11], bytes[12], bytes[13], bytes[14], bytes[15]))
        }
        func day(_ day: Int, _ month: Int, _ year: Int) -> Date? { Calendar.current.date(from: DateComponents(year: year, month: month, day: day)) }
        var entries: [Entry] = []
        let named = UserDefaults.standard.string(forKey: "debugMedallionSheet") != "random"
        if !named {
            for _ in 0..<4 {
                let family = number()
                for order in 0..<3 {
                    let born = day(Int(random.range(1, 29)), Int(random.range(1, 13)), 2024)
                    entries.append(Entry(name: "", born: born, mark: Guilloche.Medallion(born: born, id: number(), family: family, order: order), colour: Int16(order)))
                }
            }
        } else {
            // The sample family's names only.
            let rows: [[(String, Date?)]] = [
                [("Ollie", day(24, 6, 2026)), ("Bea", day(29, 4, 2024)), ("Kit", day(3, 1, 2025))],
                [("Alex", day(12, 9, 2025)), ("Robin", day(12, 9, 2025)), ("Nan", day(12, 9, 2025))],
                [("Kit", day(1, 3, 2025)), ("Kit", day(14, 8, 2025)), ("Kit", day(30, 12, 2025))],
                [("Bea", day(7, 5, 2025)), ("Bea", day(7, 5, 2025)), ("Bea", day(7, 5, 2025))],
            ]
            for (index, row) in rows.enumerated() {
                let together: UUID? = index < 2 ? number() : nil
                for (order, child) in row.enumerated() {
                    let mark = Guilloche.Medallion(born: child.1, id: number(), family: together ?? number(), order: together == nil ? 0 : order, name: child.0)
                    entries.append(Entry(name: child.0, born: child.1, mark: mark, colour: Int16((index * 3 + order) % 8)))
                }
            }
        }
        let inChildColour = MedallionInk.childs
        let titles = ["One family", "Triplets: one family, one birthday", "One name, three birthdays", "One name and birthday, three families"]
        return ZStack {
            Palette.sand.ignoresSafeArea()
            VStack(spacing: 8) {
                ForEach(0..<4, id: \.self) { row in
                    VStack(spacing: 3) {
                        if named {
                            Text(titles[row]).font(.caption.weight(.semibold)).foregroundStyle(Palette.muted)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        HStack(spacing: 8) {
                            ForEach(0..<3, id: \.self) { column in
                                let entry = entries[row * 3 + column]
                                VStack(spacing: 2) {
                                    Canvas { context, size in
                                        let centre = CGPoint(x: size.width / 2, y: size.height / 2), radius = min(size.width, size.height) / 2 - 2
                                        let fine = StrokeStyle(lineWidth: 0.7, lineCap: .round, lineJoin: .round)
                                        context.stroke(entry.mark.ring(centre, radius), with: .color(Crayon.slate.opacity(0.8)), style: fine)
                                        let main = entry.mark.petals(centre, radius * 0.84)
                                        if inChildColour {
                                            MedallionInk.stroke(main, in: context, colour: entry.colour, style: fine)
                                        } else {
                                            context.stroke(main, with: .color(Crayon.blue.opacity(0.7)), style: fine)
                                        }
                                        context.stroke(entry.mark.middle(centre, radius * 0.39), with: .color(Crayon.slate.opacity(0.75)), style: fine)
                                    }
                                    .aspectRatio(1, contentMode: .fit)
                                    if named {
                                        Text(entry.name + (entry.born.map { ", " + $0.formatted(.dateTime.day().month(.abbreviated)) } ?? ""))
                                            .font(.caption2).foregroundStyle(Palette.ink)
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.top, 50)
        }
        .accessibilityHidden(true)
    }
}

/// The main band in a child's own colour (Tom chose it over one ink for all, 3 December 2026; the one ink is
/// kept: "-debugMedallionInk ink"). The colours children are given
/// are pale, made to sit behind words, so a line in one alone is too faint: it is drawn in the colour, a little
/// wider, and then again thinly in ink, which deepens it and keeps it that child's.
enum MedallionInk {
    /// False only when the one ink is asked for.
    static var childs: Bool { UserDefaults.standard.string(forKey: "debugMedallionInk") != "ink" }

    /// The colours children are given are pale fields, made to sit behind words, and dark ones at night: a line
    /// in one is lost on the page. Each has a line ink here, the same hue at a strength a fine line can carry,
    /// lighter in the dark look. In the order of `Palette.childColours`.
    static let lines: [Color] = [
        Color(light: 0x4E86C6, dark: 0x8DB8EA), // Sky
        Color(light: 0xC77F5A, dark: 0xE5A988), // Shell
        Color(light: 0x4F9A68, dark: 0x86C79A), // Mint
        Color(light: 0xB8962A, dark: 0xDCC467), // Sun
        Color(light: 0x8A68BC, dark: 0xB79CE0), // Lilac
        Color(light: 0xC9607F, dark: 0xE894AE), // Rose
        Color(light: 0x3E9A96, dark: 0x7CCBC6), // Sea
        Color(light: 0x8A8279, dark: 0xB5AEA5), // Stone
    ]
    static func line(_ index: Int16) -> Color { lines[Int(index) % lines.count] }

    static func stroke(_ path: Path, in context: GraphicsContext, colour: Int16, style: StrokeStyle) {
        context.stroke(path, with: .color(line(colour).opacity(0.85)), style: style)
    }
}

// MARK: The notebook that fills in

/// A mock-up of the scrapbook adding to itself between visits (Tom, 3 December 2026, after the journal in
/// Red Dead Redemption II; the idea only): pages nobody asked for, drawn from what was logged. Three made-up
/// examples, none wired to real records: "-debugBook Ollie -debugBookStyle notebook -debugNotebookPage 0",
/// 1 or 2. Each carries a slip saying it is new, which would show once.
struct NotebookMock: View {
    @ObservedObject var child: Child
    private let page = UserDefaults.standard.integer(forKey: "debugNotebookPage")

    private struct Entry { let title: String; let note: String; let slip: String }

    var body: some View {
        let name = child.displayName
        let entries = [
            Entry(title: "Longest sleep yet", note: "6 hours 10 minutes, on Tuesday night.", slip: "New since Sunday"),
            Entry(title: "Five months old", note: "\(name) turned five months on 24 November.", slip: "New since Monday"),
            Entry(title: "A rainy week", note: "Rain on five days. \(name) went out on three of them.", slip: "New since last week"),
        ]
        let entry = entries[min(max(page, 0), entries.count - 1)]
        let colour = Palette.childColour(child.colourIndex)
        ZStack {
            Palette.sand.ignoresSafeArea()
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Palette.scrap)
                Image(uiImage: Grain.image).resizable(resizingMode: .tile)
                    .foregroundStyle(Color(light: 0x5A4320, dark: 0xFFFFFF)).opacity(0.07)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                LinearGradient(colors: [.black.opacity(0.13), .clear], startPoint: .leading, endPoint: .trailing)
                    .frame(width: 46).frame(maxWidth: .infinity, alignment: .leading)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                VStack(spacing: 0) {
                    // The slip that says the page is new: a scrap of the child's colour, held by tape.
                    Text(entry.slip.uppercased())
                        .font(.system(size: 11, weight: .bold, design: .rounded)).tracking(1.2)
                        .foregroundStyle(Color(hex: 0x3A2A20))
                        .padding(.horizontal, 12).padding(.vertical, 6)
                        .background(colour, in: RoundedRectangle(cornerRadius: 3))
                        .shadow(color: .black.opacity(0.14), radius: 1, y: 1)
                        .rotationEffect(.degrees(-4))
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .padding(.trailing, 18).padding(.top, 20)
                        .environment(\.colorScheme, .light)
                    Spacer(minLength: 0)
                    sketch(page).frame(width: 300, height: 210)
                    StampedWords(text: entry.title, size: 28, seed: UInt64(page + 11))
                        .padding(.horizontal, 20).padding(.vertical, 10)
                        .background {
                            Rectangle().fill(Color(light: 0xFFFDF6, dark: 0x3A322B)).shadow(color: .black.opacity(0.16), radius: 1.5, y: 1)
                        }
                        .rotationEffect(.degrees(page.isMultiple(of: 2) ? -1.8 : 1.6))
                        .padding(.top, 26)
                    Text(entry.note)
                        .font(.system(.body, design: .rounded)).foregroundStyle(Palette.muted)
                        .multilineTextAlignment(.center).padding(.horizontal, 36).padding(.top, 22)
                    Spacer(minLength: 0)
                    Text("The book added this page.").font(.footnote).foregroundStyle(Palette.muted.opacity(0.8)).padding(.bottom, 18)
                }
            }
            .padding(.leading, 12).padding(.trailing, 18).padding(.top, 66).padding(.bottom, 34)
        }
        .foregroundStyle(Palette.ink)
    }

    private func crayon(_ colour: Color, _ width: CGFloat, _ build: (inout Path) -> Void) -> CrayonStroke {
        var path = Path(); build(&path)
        return CrayonStroke(path: path, colour: colour, width: width, paper: Palette.scrap)
    }

    /// Each drawn on a board 300 wide and 210 tall.
    @ViewBuilder private func sketch(_ page: Int) -> some View {
        ZStack {
            if page == 0 {
                // A moon, three stars and some sleep rising from a cot rail.
                crayon(Crayon.yellow, 7) { path in
                    path.addArc(center: CGPoint(x: 205, y: 70), radius: 44, startAngle: .degrees(60), endAngle: .degrees(280), clockwise: false)
                    path.addQuadCurve(to: CGPoint(x: 227, y: 108), control: CGPoint(x: 196, y: 74))
                }
                crayon(Crayon.yellow, 4) { path in
                    for (x, y) in [(70.0, 40.0), (120.0, 86.0), (268.0, 150.0)] {
                        path.move(to: CGPoint(x: x - 8, y: y)); path.addLine(to: CGPoint(x: x + 8, y: y))
                        path.move(to: CGPoint(x: x, y: y - 8)); path.addLine(to: CGPoint(x: x, y: y + 8))
                    }
                }
                crayon(Crayon.blue, 4.5) { path in
                    for (x, y, size) in [(60.0, 160.0, 11.0), (88.0, 132.0, 15.0), (124.0, 150.0, 9.0)] {
                        path.move(to: CGPoint(x: x, y: y)); path.addLine(to: CGPoint(x: x + size, y: y))
                        path.addLine(to: CGPoint(x: x, y: y + size)); path.addLine(to: CGPoint(x: x + size, y: y + size))
                    }
                }
                crayon(Crayon.brown, 5) { path in
                    path.move(to: CGPoint(x: 30, y: 196)); path.addLine(to: CGPoint(x: 170, y: 196))
                    for x in stride(from: 40.0, through: 160, by: 24) { path.move(to: CGPoint(x: x, y: 196)); path.addLine(to: CGPoint(x: x, y: 178)) }
                }
            } else if page == 1 {
                // A cake with five candles.
                crayon(Crayon.pink, 8) { path in
                    path.addRoundedRect(in: CGRect(x: 70, y: 118, width: 160, height: 66), cornerSize: CGSize(width: 14, height: 14))
                    path.move(to: CGPoint(x: 78, y: 150))
                    for x in stride(from: 78.0, to: 222, by: 24) { path.addQuadCurve(to: CGPoint(x: x + 24, y: 150), control: CGPoint(x: x + 12, y: 166)) }
                }
                crayon(Crayon.blue, 5) { path in
                    for x in stride(from: 94.0, through: 206, by: 28) { path.move(to: CGPoint(x: x, y: 114)); path.addLine(to: CGPoint(x: x, y: 76)) }
                }
                crayon(Crayon.yellow, 5) { path in
                    for x in stride(from: 94.0, through: 206, by: 28) {
                        path.move(to: CGPoint(x: x, y: 66)); path.addQuadCurve(to: CGPoint(x: x, y: 46), control: CGPoint(x: x + 9, y: 58))
                        path.addQuadCurve(to: CGPoint(x: x, y: 66), control: CGPoint(x: x - 9, y: 58))
                    }
                }
                crayon(Crayon.brown, 5) { path in path.move(to: CGPoint(x: 46, y: 192)); path.addLine(to: CGPoint(x: 254, y: 192)) }
            } else {
                // A cloud, rain and a puddle.
                crayon(Crayon.slate, 7) { path in
                    path.move(to: CGPoint(x: 78, y: 96))
                    path.addQuadCurve(to: CGPoint(x: 118, y: 62), control: CGPoint(x: 70, y: 52))
                    path.addQuadCurve(to: CGPoint(x: 186, y: 56), control: CGPoint(x: 150, y: 18))
                    path.addQuadCurve(to: CGPoint(x: 226, y: 96), control: CGPoint(x: 246, y: 56))
                    path.addLine(to: CGPoint(x: 78, y: 96))
                }
                crayon(Crayon.blue, 4.5) { path in
                    for (x, y) in [(96.0, 116.0), (132.0, 124.0), (168.0, 114.0), (204.0, 126.0), (114.0, 150.0), (150.0, 156.0), (188.0, 150.0)] {
                        path.move(to: CGPoint(x: x, y: y)); path.addLine(to: CGPoint(x: x - 6, y: y + 16))
                    }
                }
                crayon(Crayon.blue, 5) { path in
                    path.addEllipse(in: CGRect(x: 92, y: 182, width: 116, height: 18))
                }
                crayon(Crayon.green, 4.5) { path in
                    for x in [52.0, 66.0, 236.0, 250.0] { path.move(to: CGPoint(x: x, y: 200)); path.addLine(to: CGPoint(x: x + 3, y: 184)) }
                }
            }
        }
        .accessibilityHidden(true)
    }
}
