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
    /// The picture cut into the stamp and the colour of its ink pad, by the kind of first (Tom, 30 November 2026).
    /// Anything not known keeps the quatrefoil in red.
    static func look(for title: String) -> (mark: String?, ink: Color) {
        let name = title.lowercased()
        func has(_ words: String...) -> Bool { words.contains { name.contains($0) } }
        let red = DateStamp.ink
        let blue = Color(light: 0x27407F, dark: 0xC6D4FF)
        let green = Color(light: 0x1F6B3A, dark: 0x8FE0A8)
        let purple = Color(light: 0x6A3A9A, dark: 0xD3B4F5)
        let teal = Color(light: 0x0F6670, dark: 0x86D8E0)
        let brown = Color(light: 0x8A4B14, dark: 0xEDB988)
        if has("smile") { return ("icon-milestone-plain", red) }
        if has("laugh", "giggle") { return ("icon-play-plain", purple) }
        if has("roll", "tummy", "crawl", "sat", "sit") { return ("icon-tummy-time-plain", teal) }
        if has("food", "solid") { return ("icon-solids-plain", brown) }
        if has("step", "walk", "stood", "stand") { return ("icon-walk-plain", green) }
        if has("word", "talk") { return ("icon-note-plain", blue) }
        if has("potty", "wee", "poo") { return ("icon-potty-plain", green) }
        if has("tooth", "teeth") { return ("icon-teeth-plain", teal) }
        if has("haircut", "hair cut") { return ("icon-scissors-plain", purple) }
        if has("sleep", "night") { return ("icon-sleep-plain", blue) }
        if has("bath", "swim") { return ("icon-bath-plain", teal) }
        return (nil, red)
    }

    var mark: String?
    var ink = DateStamp.ink
    let date: Date
    var age = ""
    var tilt: Double = -7
    var seed: Double = 41

    var body: some View {
        HStack(spacing: 9) {
            if let mark {
                Image(mark).resizable().scaledToFit().frame(width: 30, height: 30)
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
