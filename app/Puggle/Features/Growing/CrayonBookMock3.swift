import CoreData
import SwiftUI

// Mock-ups, not features (30 November 2026). Three things tried on top of the second crayon book:
//   1. A more accurate wax crayon (WaxStroke, with the crayonWax shader in Design/Paper.metal).
//   2. Puggle herself in the drawings, with her bill, in place of a child's face.
//   3. A choice of book: taped, spiral, stitched, composition, scrapbook or leather (BookCoverGallery).
// "-debugBookStyle crayon3" shows the pages; "crayoncompare" the two crayons side by side; "covers" the books.

// MARK: Wax crayon

/// One crayon stroke, made the way wax goes onto paper, and matched to photographs of real crayon marks
/// (Tom's references, 30 November 2026). What those show, and what this does:
///   - The mark is streaked along its length, because the tip is never flat. So the stroke is laid down as a bundle
///     of thin lines running side by side, each pressed a little differently and each fading out in places.
///   - Wax piles up at the edges of a stroke, so the outer lines are a touch heavier.
///   - A stroke starts firmly and trails off, ragged, at the end.
///   - Paper has a tooth. The shader lets wax land only where the pressure beats the paper's height at that point, so
///     light marks are grainy and firm ones nearly solid.
///   - A second colour sits on top of the first and mostly hides it; it does not turn black.
struct WaxStroke: View {
    let path: Path
    /// How much of the stroke has been drawn, 0 to 1.
    var progress: Double = 1
    let colour: Color
    let width: CGFloat
    /// 0 to 1: about 0.5 for colouring in, 0.9 for a firm line.
    var pressure: Double = 0.9
    var seed: Double = 0
    /// How fine the paper's grain is drawn. Higher where the drawing is scaled up afterwards.
    var tooth: Double = 2.3
    /// An outline, pressed hard: nearly solid, with only a little crumble at its edges, so shapes read clearly.
    var firm = false

    /// Points along the path, broken where it lifts off the paper and starts somewhere else.
    private func runs() -> [[CGPoint]] {
        let box = path.boundingRect
        let count = min(70, max(10, Int(hypot(box.width, box.height) / 2.2)))
        var all: [CGPoint] = []
        for step in 0...count {
            let part = Double(step) / Double(count)
            guard part <= progress + 0.0001 else { break }
            if let point = path.trimmedPath(from: 0, to: max(0.0005, part)).currentPoint { all.append(point) }
        }
        guard all.count > 1 else { return [] }
        let gaps = zip(all, all.dropFirst()).map { hypot($1.x - $0.x, $1.y - $0.y) }
        let usual = gaps.sorted()[gaps.count / 2]
        var result: [[CGPoint]] = [[all[0]]]
        for (index, gap) in gaps.enumerated() {
            if gap > max(3, usual * 3.5) { result.append([]) }
            result[result.count - 1].append(all[index + 1])
        }
        return result.filter { $0.count > 1 }
    }

    var body: some View {
        Canvas { context, _ in
            var state = UInt64(abs(seed) * 977 + 13) &* 2_654_435_761 | 1
            func chance() -> Double {
                state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
                return Double(state >> 11) / Double(1 << 53)
            }
            // Two more strands than fit the width: the outermost pair lie just outside it, faint and broken, so the
            // edge of a stroke crumbles into the paper and is never a clean line.
            let inner = max(3, Int(width / 1.15))
            let strands = inner + 2
            let thin = width / CGFloat(inner)
            for run in runs() {
                // Which way is sideways at each point.
                let normals: [CGPoint] = run.indices.map { index in
                    let before = run[max(0, index - 1)], after = run[min(run.count - 1, index + 1)]
                    let dx = after.x - before.x, dy = after.y - before.y
                    let length = max(0.001, hypot(dx, dy))
                    return CGPoint(x: -dy / length, y: dx / length)
                }
                for strand in 0..<strands {
                    let across = (CGFloat(strand) - 0.5) / CGFloat(inner) - 0.5
                    let fringe = strand == 0 || strand == strands - 1
                    let edge = abs(across) > 0.3
                    // Each strand has its own weight. Wax builds up just inside the edge and thins to nothing beyond it.
                    let weight = fringe ? (firm ? 0.22 : 0.3) + 0.2 * chance() : ((firm ? 0.85 : 0.55) + (firm ? 0.15 : 0.45) * chance() + (edge ? 0.08 : 0))
                    // The strands do not all begin and end together, so the ends of a stroke are ragged.
                    // Small marks, such as her eyes, keep their middle whole so they still read.
                    let small = width < 6.5 || firm
                    let late = Int(chance() * (fringe ? 4 : (small ? 0.9 : 2))), early = Int(chance() * (fringe ? 5 : (small ? 0.9 : 3)))
                    var index = late
                    let finish = run.count - 1 - early
                    while index < finish {
                        // A stretch of a few points pressed the same, then it changes. Now and then the strand skips.
                        let stretch = 2 + Int(chance() * 5)
                        let last = min(finish, index + stretch)
                        // It wanders sideways as it goes, a different amount on each stretch.
                        let drift = CGFloat(chance() - 0.5) * thin * (fringe ? 1.6 : 0.9)
                        let along = Double(index) / Double(max(1, run.count - 1))
                        // Firm at the start, trailing off over the last tenth.
                        let taper = firm ? (0.84 + 0.16 * sin(along * 9 + seed * 2.1)) * min(1, max(0.6, (1 - along) * 12)) : min(1, 0.75 + along * 4) * min(1, max(0.35, (1 - along) * 9))
                        let skip = chance() < (fringe ? (firm ? 0.6 : 0.42) : (small ? 0.02 : (edge ? 0.16 : 0.08))) + (1 - pressure) * 0.22
                        let alpha = skip ? 0 : pressure * weight * taper * (0.8 + 0.2 * chance())
                        if alpha > 0.03 {
                            var piece = Path()
                            for step in index...last {
                                let offset = across * width + drift
                                let point = CGPoint(x: run[step].x + normals[step].x * offset, y: run[step].y + normals[step].y * offset)
                                if step == index { piece.move(to: point) } else { piece.addLine(to: point) }
                            }
                            context.stroke(piece, with: .color(colour.opacity(min(1, alpha))),
                                           style: StrokeStyle(lineWidth: thin * (fringe ? 1.5 : 1.3), lineCap: .butt, lineJoin: .round))
                        }
                        index = last
                    }
                }
            }
        }
        .blur(radius: 0.75)
        .colorEffect(ShaderLibrary.crayonWax(.float(tooth), .float(seed)))
        .accessibilityHidden(true)
    }
}

/// A shape coloured in the way an older child does it (Tom's second references, 30 November 2026): light strokes all
/// slanting the same way, close together, not pressed hard, so the paper shows through as grain. They stop a little
/// short of the outline in places and run a little over it in others. The outline goes on afterwards, firmly.
struct WaxHatch: View {
    /// The shape to colour. Holes are left alone (even-odd).
    let region: Path
    /// How far through the colouring the hand has got, 0 to 1.
    var progress: Double = 1
    let colour: Color
    var seed: Double = 0
    var tooth: Double = 2.3

    var body: some View {
        Canvas { context, _ in
            var state = UInt64(abs(seed) * 1543 + 29) &* 2_654_435_761 | 1
            func chance() -> Double {
                state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
                return Double(state >> 11) / Double(1 << 53)
            }
            let box = region.boundingRect
            guard box.width > 1, box.height > 1 else { return }
            // Mostly up and to the right, as a right hand colours, but never evenly. The hand works in a few patches
            // and shifts its angle for each; it goes back and forth without lifting, so strokes join at their ends;
            // the gaps between them vary; some are pressed hard and some hardly at all; and it goes back over a bit.
            let base = -1.02 + (chance() - 0.5) * 0.3
            let centre = CGPoint(x: box.midX, y: box.midY)
            let reach = hypot(box.width, box.height) / 2 + 2
            let patches = 2 + Int(chance() * 2)
            let turns = (0..<patches).map { _ in (chance() - 0.5) * 0.7 }
            let across = CGPoint(x: -sin(base), y: cos(base))
            // Where each stroke sits across the shape: uneven steps.
            var offsets: [CGFloat] = []
            var offset = -reach
            while offset < reach {
                offsets.append(offset)
                offset += CGFloat(2.0 + chance() * 3.2)
                // Now and then the hand goes back over where it has just been.
                if chance() < 0.14 { offset -= CGFloat(1.5 + chance() * 2) }
            }
            let shown = Int(Double(offsets.count) * progress)
            var previous: CGPoint?
            for row in 0..<max(0, shown) {
                let part = Double(row) / Double(max(1, offsets.count))
                let angle = base + turns[min(patches - 1, Int(part * Double(patches)))] + (chance() - 0.5) * 0.16
                let along = CGPoint(x: cos(angle), y: sin(angle))
                let origin = CGPoint(x: centre.x + across.x * offsets[row], y: centre.y + across.y * offsets[row])
                // Walk along the stroke's own direction and find where it is inside the shape.
                var start: CGFloat?
                var spans: [(CGFloat, CGFloat)] = []
                var t = -reach
                while t <= reach {
                    let point = CGPoint(x: origin.x + along.x * t, y: origin.y + along.y * t)
                    let inside = region.contains(point, eoFill: true)
                    if inside, start == nil { start = t }
                    if !inside, let from = start { spans.append((from, t)); start = nil }
                    t += 1.2
                }
                if let from = start { spans.append((from, reach)) }
                if spans.isEmpty { previous = nil }
                for span in spans {
                    // Short of the edge at one end, over it at the other; sometimes it gives up halfway.
                    var from = span.0 + CGFloat(chance() * 6 - 2), to = span.1 + CGFloat(chance() * 6 - 3.6)
                    if chance() < 0.12 { to = from + (to - from) * CGFloat(0.45 + chance() * 0.3) }
                    guard to - from > 1.5 else { continue }
                    // Back and forth: every other stroke runs the other way.
                    if !row.isMultiple(of: 2) { swap(&from, &to) }
                    let weight = 0.26 + 0.2 * chance() * chance() + 0.12 * chance()
                    let bow = CGFloat(chance() - 0.5) * 3.2
                    let a = CGPoint(x: origin.x + along.x * from, y: origin.y + along.y * from)
                    let b = CGPoint(x: origin.x + along.x * to, y: origin.y + along.y * to)
                    var piece = Path()
                    // Joined to the one before, where the hand did not lift.
                    if let last = previous, hypot(last.x - a.x, last.y - a.y) < 9, chance() < 0.6 {
                        piece.move(to: last)
                        piece.addLine(to: a)
                    } else {
                        piece.move(to: a)
                    }
                    piece.addQuadCurve(to: b, control: CGPoint(x: (a.x + b.x) / 2 - along.y * bow, y: (a.y + b.y) / 2 + along.x * bow))
                    context.stroke(piece, with: .color(colour.opacity(min(0.56, weight))),
                                   style: StrokeStyle(lineWidth: CGFloat(2.0 + chance() * 1.2), lineCap: .round, lineJoin: .round))
                    previous = b
                }
            }
        }
        .blur(radius: 0.45)
        .colorEffect(ShaderLibrary.crayonWax(.float(tooth), .float(seed)))
        .accessibilityHidden(true)
    }
}

/// The same drawing in the first crayon and the wax crayon, large, to compare.
struct CrayonCompareMock: View {
    private let title = UserDefaults.standard.string(forKey: "debugBookTitle") ?? "First food"

    var body: some View {
        ZStack {
            Palette.scrap.ignoresSafeArea()
            Image(uiImage: Grain.image).resizable(resizingMode: .tile)
                .foregroundStyle(Color(light: 0x5A4320, dark: 0xFFFFFF)).opacity(0.07).ignoresSafeArea()
            VStack(spacing: 6) {
                Text("Before").font(.subheadline.weight(.semibold)).foregroundStyle(Palette.muted)
                HandSketchView(title: title, seed: 11, startAfter: -100, puggle: true, wax: false)
                    .aspectRatio(160 / 120, contentMode: .fit)
                Text("Wax crayon").font(.subheadline.weight(.semibold)).foregroundStyle(Palette.muted).padding(.top, 10)
                HandSketchView(title: title, seed: 11, startAfter: -100, puggle: true, wax: true)
                    .aspectRatio(160 / 120, contentMode: .fit)
            }
            .padding(.horizontal, 20)
            .padding(.top, 50)
        }
        .foregroundStyle(Palette.ink)
    }
}

// MARK: Puggle in the drawings

extension Pencil {
    /// Her head: round, but left open along the bottom where the bill sits, so no line crosses the bill.
    /// (A line there would read as a mouth, and she has none.)
    mutating func openHead(_ cx: CGFloat, _ cy: CGFloat, _ rx: CGFloat, _ ry: CGFloat) -> Path {
        let from = 2.36, to = 2 * Double.pi + 0.78
        let steps = 16
        let points = (0...steps).map { step -> CGPoint in
            let angle = from + (to - from) * Double(step) / Double(steps)
            return point(cx + CGFloat(cos(angle)) * rx, cy + CGFloat(sin(angle)) * ry, min(1.6, rx * 0.06))
        }
        return Pencil.smooth(points)
    }
}

/// The book's own box of eight crayons: brighter than the stamp cards' colours, as wax crayons are.
enum Crayon {
    static let red = Color(light: 0xE8362A, dark: 0xFF8D76, night: 0xE07E6A)
    static let blue = Color(light: 0x1F63D6, dark: 0x8DBBFF, night: 0x7DA6E3)
    static let green = Color(light: 0x1FA256, dark: 0x7FE39C, night: 0x70C98A)
    static let yellow = Color(light: 0xF7B500, dark: 0xFFD666, night: 0xE3BE5B)
    static let pink = Color(light: 0xF2688C, dark: 0xFFA3C2, night: 0xE391AD)
    static let brown = Color(light: 0x8E4F28, dark: 0xD9A27A, night: 0xBF8E6B)
    /// Her bill.
    static let slate = Color(light: 0x5F7C99, dark: 0xA9C0D6, night: 0x93A8BC)
    static let orange = Color(light: 0xF27A1A, dark: 0xFFB070, night: 0xE39C63)
    /// Puggle's eyes in a crayon drawing. Dark on light paper; on the dark page they are pale, because the
    /// dark ones sank into her head there (Tom, 3 December 2026: "they blend in too much").
    static let eyes = Color(light: 0x3A2A20, dark: 0xF6ECDC, night: 0xE4D8C4)
}

extension HandSketch {
    enum Eyes { case open, happy }
    enum Arms { case down, up, out }

    /// Puggle as she is drawn in crayon, checked against her model sheet (PuggleStill): a head wider than it is tall
    /// and about half her height, a slate bill two thirds the width of her head sitting on its bottom edge, eyes wide
    /// apart just above the bill, a curl of hair, her red clip, a blue dress with a pocket, sleeves ending in round
    /// brown hands, and a fat tail. No mouth, ever: she is happy with her eyes. `top` is the top of her head; she is
    /// about 92 tall at scale 1.
    mutating func puggle(_ pencil: inout Pencil, _ cx: CGFloat, _ top: CGFloat, _ s: CGFloat = 1,
                         eyes: Eyes = .open, arms: Arms = .down, legsApart: Bool = false) {
        let headY = top + 25 * s
        // Coloured in first, lightly: her brown head (leaving the bill), her bill and her dress.
        let bill = Path(ellipseIn: CGRect(x: cx - 20 * s, y: headY + 10 * s, width: 40 * s, height: 16 * s))
        var face = Path(ellipseIn: CGRect(x: cx - 30 * s, y: headY - 25 * s, width: 60 * s, height: 50 * s))
        face.addPath(bill)
        hatches.append((face, Crayon.brown))
        hatches.append((bill, Crayon.slate))
        var dress = Path()
        dress.addLines([CGPoint(x: cx - 11 * s, y: top + 49 * s), CGPoint(x: cx + 11 * s, y: top + 49 * s),
                        CGPoint(x: cx + 21 * s, y: top + 82 * s), CGPoint(x: cx - 21 * s, y: top + 82 * s)])
        dress.closeSubpath()
        hatches.append((dress, Crayon.blue))
        fills.append((pencil.scribble(cx - 26 * s, headY + 8 * s, 6 * s, 5 * s, rows: 3), Crayon.pink, 3.5 * s))
        fills.append((pencil.scribble(cx + 20 * s, headY + 8 * s, 6 * s, 5 * s, rows: 3), Crayon.pink, 3.5 * s))
        // Tail and legs go on before the dress, so the dress sits over them.
        lines.append((pencil.loop(cx + 28 * s, top + 75 * s, 10 * s, 5.5 * s), Crayon.brown, 4.5 * s))
        let spread: CGFloat = legsApart ? 7 * s : 0
        lines.append((pencil.line([(cx - 8 * s, top + 82 * s), (cx - 9 * s - spread, top + 92 * s)], wobble: 1.0), Crayon.brown, 5 * s))
        lines.append((pencil.line([(cx + 8 * s, top + 82 * s), (cx + 9 * s + spread, top + 92 * s)], wobble: 1.0), Crayon.brown, 5 * s))
        lines.append((pencil.line([(cx - 11 * s, top + 49 * s), (cx + 11 * s, top + 49 * s), (cx + 21 * s, top + 82 * s),
                                   (cx, top + 83 * s), (cx - 21 * s, top + 82 * s), (cx - 11 * s, top + 49 * s)], wobble: 1.2),
                      Crayon.blue, 5 * s))
        // Her pocket.
        lines.append((pencil.line([(cx - 6 * s, top + 63 * s), (cx - 6 * s, top + 70 * s), (cx - 3 * s, top + 73 * s), (cx + 3 * s, top + 73 * s),
                                   (cx + 6 * s, top + 70 * s), (cx + 6 * s, top + 63 * s)], wobble: 0.4), Crayon.blue, 1.8 * s))
        // Sleeves, each ending in a round brown hand.
        let hands: [(CGFloat, CGFloat)]
        switch arms {
        case .down: hands = Self.shapedSleeves ? [(-29, 69), (29, 69)] : [(-25, 68), (25, 68)]
        case .up: hands = [(-29, 41), (29, 41)]
        case .out: hands = [(-33, 55), (33, 53)]
        }
        for hand in hands {
            let side: CGFloat = hand.0 < 0 ? -1 : 1
            if Self.shapedSleeves {
                sleeve(&pencil, from: CGPoint(x: cx + side * 12 * s, y: top + 53 * s),
                       to: CGPoint(x: cx + hand.0 * 0.84 * s, y: top + (53 + (hand.1 - 53) * 0.84) * s), s: s)
                lines.append((pencil.dot(cx + hand.0 * s, top + hand.1 * s, 2.6 * s), Crayon.brown, 4 * s))
                continue
            }
            lines.append((pencil.line([(cx + side * 12 * s, top + 53 * s), (cx + hand.0 * 0.86 * s, top + (53 + (hand.1 - 53) * 0.86) * s)], wobble: 1.0),
                          Crayon.blue, 5.5 * s))
            lines.append((pencil.dot(cx + hand.0 * s, top + hand.1 * s, 2.6 * s), Crayon.brown, 4 * s))
        }
        lines.append((pencil.openHead(cx, headY, 30 * s, 25 * s), Crayon.brown, 5.5 * s))
        // The curl of hair on top.
        lines.append((pencil.line([(cx - 7 * s, top + 1 * s), (cx - 8 * s, top - 6 * s), (cx - 2 * s, top - 8 * s), (cx + 1 * s, top - 4 * s)], wobble: 0.7),
                      Crayon.brown, 3.6 * s))
        // The bill: wide and flat, sitting on the bottom edge of her head.
        lines.append((pencil.loop(cx, headY + 18 * s, 20 * s, 8 * s), Crayon.slate, 3.8 * s))
        // At this size she has no nostrils, as in the small version on her model sheet: they read as eyes.
        switch eyes {
        case .open:
            var dots = pencil.dot(cx - 13.5 * s, headY + 3 * s, 2.9 * s)
            dots.addPath(pencil.dot(cx + 13.5 * s, headY + 3 * s, 2.9 * s))
            lines.append((dots, Crayon.eyes, 3.4 * s))
        case .happy:
            // Closed in a smile: two little arches.
            var arches = pencil.line([(cx - 19 * s, headY + 5 * s), (cx - 17 * s, headY + 0.5 * s), (cx - 13.5 * s, headY - 1 * s),
                                      (cx - 10 * s, headY + 0.5 * s), (cx - 8 * s, headY + 5 * s)], wobble: 0.4)
            arches.addPath(pencil.line([(cx + 8 * s, headY + 5 * s), (cx + 10 * s, headY + 0.5 * s), (cx + 13.5 * s, headY - 1 * s),
                                        (cx + 17 * s, headY + 0.5 * s), (cx + 19 * s, headY + 5 * s)], wobble: 0.4))
            lines.append((arches, Crayon.eyes, 2.8 * s))
        }
        // Her clip: four red lobes and a yellow middle, up on one side.
        var clip = Path()
        for lobe in 0..<4 {
            let angle = Double(lobe) / 4 * 2 * .pi + .pi / 4
            clip.addPath(pencil.dot(cx + 19 * s + CGFloat(cos(angle)) * 5 * s, top + 3 * s + CGFloat(sin(angle)) * 5 * s, 3.4 * s))
        }
        lines.append((clip, Crayon.red, 4 * s))
        lines.append((pencil.dot(cx + 19 * s, top + 3 * s, 1.5 * s), Crayon.yellow, 3.5 * s))
    }

    mutating func brightGround(_ pencil: inout Pencil, _ y: CGFloat) {
        lines.append((pencil.line([(12, y), (56, y + 2), (104, y - 1), (148, y + 1)]), Crayon.green, 5))
    }

    mutating func brightStar(_ pencil: inout Pencil, _ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat) {
        fills.append((pencil.scribble(cx - r * 0.55, cy - r * 0.4, r * 1.1, r * 0.9, rows: 5), Crayon.yellow, max(5, r * 0.2)))
        var path = Path()
        for index in 0...10 {
            let angle = Double(index) / 10 * 2 * .pi - .pi / 2
            let reach: CGFloat = index.isMultiple(of: 2) ? r : r * 0.44
            let point = pencil.point(cx + CGFloat(cos(angle)) * reach, cy + CGFloat(sin(angle)) * reach, min(1.8, r * 0.06))
            if index == 0 { path.move(to: point) } else { path.addLine(to: point) }
        }
        lines.append((path, Crayon.red, 5))
    }

    /// A little four-pointed sparkle: one of her floating marks.
    mutating func sparkle(_ pencil: inout Pencil, _ x: CGFloat, _ y: CGFloat, _ r: CGFloat) {
        var mark = pencil.line([(x - r, y), (x + r, y)], wobble: 0.8)
        mark.addPath(pencil.line([(x, y - r), (x, y + r)], wobble: 0.8))
        lines.append((mark, CardTheme.yellow, 4))
    }

    static func makeWithPuggle(_ title: String, seed: UInt64, trace: Int) -> HandSketch {
        var pencil = Pencil(seed: seed, trace: trace)
        var sketch = HandSketch()
        let name = title.lowercased()
        if name.contains("smile") {
            sketch.puggle(&pencil, 80, 10, 1.14, eyes: .happy)
            sketch.sparkle(&pencil, 26, 30, 8)
            sketch.sparkle(&pencil, 138, 52, 6)
            sketch.sparkle(&pencil, 24, 82, 5)
        } else if name.contains("laugh") {
            sketch.puggle(&pencil, 80, 11, 1.12, eyes: .happy, arms: .up)
            var ha = pencil.line([(18, 24), (28, 33)])
            ha.addPath(pencil.line([(10, 48), (25, 49)]))
            ha.addPath(pencil.line([(142, 24), (132, 33)]))
            ha.addPath(pencil.line([(150, 48), (135, 49)]))
            sketch.lines.append((ha, Crayon.blue, 4))
        } else if name.contains("roll") {
            // On her tummy on a blanket, tail in the air, with the way round she went.
            sketch.fills.append((pencil.scribble(24, 94, 116, 14, rows: 4), Crayon.yellow, 8))
            let lyingBill = Path(ellipseIn: CGRect(x: 26, y: 78, width: 34, height: 14))
            var lyingFace = Path(ellipseIn: CGRect(x: 18, y: 46, width: 52, height: 44))
            lyingFace.addPath(lyingBill)
            sketch.hatches.append((lyingFace, Crayon.brown))
            sketch.hatches.append((lyingBill, Crayon.slate))
            sketch.hatches.append((Path(ellipseIn: CGRect(x: 66, y: 70, width: 58, height: 26)), Crayon.blue))
            sketch.lines.append((pencil.loop(132, 70, 10, 5.5), Crayon.brown, 4.5))
            sketch.lines.append((pencil.line([(112, 93), (128, 98)], wobble: 1.2), Crayon.brown, 5))
            sketch.lines.append((pencil.loop(95, 83, 29, 13), Crayon.blue, 5))
            sketch.lines.append((pencil.line([(72, 90), (64, 100)], wobble: 1.0), Crayon.blue, 5.5))
            sketch.lines.append((pencil.dot(62, 102, 2.6), Crayon.brown, 4))
            sketch.fills.append((pencil.scribble(20, 76, 6, 5, rows: 3), Crayon.pink, 3.5))
            sketch.lines.append((pencil.openHead(44, 68, 26, 22), Crayon.brown, 5.5))
            sketch.lines.append((pencil.loop(43, 85, 17, 7), Crayon.slate, 3.8))
            var eyes = pencil.dot(32, 71, 2.7)
            eyes.addPath(pencil.dot(55, 71, 2.7))
            sketch.lines.append((eyes, Crayon.eyes, 3.2))
            var clip = Path()
            for lobe in 0..<4 {
                let angle = Double(lobe) / 4 * 2 * .pi + .pi / 4
                clip.addPath(pencil.dot(61 + CGFloat(cos(angle)) * 4.6, 49 + CGFloat(sin(angle)) * 4.6, 3.2))
            }
            sketch.lines.append((clip, Crayon.red, 4))
            sketch.lines.append((pencil.dot(61, 49, 1.4), Crayon.yellow, 3.5))
            sketch.lines.append((pencil.line([(48, 36), (74, 16), (104, 14), (128, 30)]), Crayon.blue, 5))
            sketch.lines.append((pencil.line([(121, 17), (130, 32), (114, 35)], wobble: 1.2), Crayon.blue, 5))
            sketch.brightGround(&pencil, 111)
        } else if name.contains("food") || name.contains("solid") {
            sketch.fills.append((pencil.scribble(102, 86, 34, 12, rows: 4), Crayon.yellow, 8))
            sketch.puggle(&pencil, 48, 18, 0.98, eyes: .happy, arms: .down)
            sketch.lines.append((pencil.line([(94, 80), (101, 104), (136, 104), (144, 80), (118, 78), (94, 80)], wobble: 1.5), Crayon.blue, 5))
            // Some of it went on her bill and the table.
            var splats = pencil.dot(26, 62, 2)
            splats.addPath(pencil.dot(150, 108, 2.4))
            splats.addPath(pencil.dot(90, 108, 2))
            sketch.lines.append((splats, Crayon.yellow, 5))
            sketch.lines.append((pencil.line([(110, 68), (106, 58), (114, 50), (110, 40)]), Crayon.pink, 4))
            sketch.lines.append((pencil.line([(128, 68), (124, 58), (132, 50), (128, 40)]), Crayon.pink, 4))
        } else if name.contains("step") || name.contains("walk") {
            sketch.puggle(&pencil, 86, 12, 1.04, eyes: .open, arms: .out, legsApart: true)
            var prints = pencil.loop(20, 100, 5, 3)
            prints.addPath(pencil.loop(38, 104, 5, 3))
            sketch.lines.append((prints, Crayon.pink, 3))
            sketch.brightGround(&pencil, 112)
        } else if name.contains("word") || name.contains("talk") {
            sketch.puggle(&pencil, 46, 26, 0.95, eyes: .open)
            sketch.lines.append((pencil.loop(118, 34, 32, 23), Crayon.blue, 5))
            sketch.lines.append((pencil.line([(96, 50), (86, 60), (102, 55)], wobble: 1.2), Crayon.blue, 5))
            sketch.lines.append((pencil.line([(100, 28), (108, 23), (116, 32), (124, 24), (134, 30)], wobble: 1.4), Crayon.red, 4))
            sketch.lines.append((pencil.line([(102, 42), (112, 37), (122, 44)], wobble: 1.4), Crayon.red, 4))
        } else if name.contains("potty") || name.contains("wee") || name.contains("poo") {
            // A potty with a high back, and Puggle beside it, pleased.
            sketch.fills.append((pencil.scribble(98, 74, 34, 22, rows: 5), Crayon.green, 7))
            sketch.lines.append((pencil.line([(92, 66), (98, 102), (134, 102), (140, 66)], wobble: 1.5), Crayon.green, 6))
            sketch.lines.append((pencil.loop(116, 66, 25, 7), Crayon.green, 5))
            sketch.lines.append((pencil.line([(126, 62), (130, 42), (142, 44), (140, 66)], wobble: 1.3), Crayon.green, 5))
            sketch.puggle(&pencil, 44, 22, 0.9, eyes: .happy, arms: .up)
            sketch.sparkle(&pencil, 104, 34, 7)
            sketch.sparkle(&pencil, 86, 52, 5)
            sketch.brightGround(&pencil, 112)
        } else {
            sketch.puggle(&pencil, 52, 20, 0.95, eyes: .happy, arms: .up)
            sketch.brightStar(&pencil, 120, 44, 22)
        }
        return sketch
    }
}

// MARK: A choice of book

/// The kinds of book a family could pick. The inside is the same paper in all of them.
enum BookKind: String, CaseIterable, Identifiable {
    case taped, spiral, stitched, composition, scrapbook, leather

    var id: String { rawValue }
    var name: String {
        switch self {
        case .taped: "Taped"
        case .spiral: "Spiral"
        case .stitched: "Stitched"
        case .composition: "Composition"
        case .scrapbook: "Scrapbook"
        case .leather: "Leather"
        }
    }
}

/// Six covers on one screen, to choose between.
struct BookCoverGallery: View {
    @ObservedObject var child: Child

    var body: some View {
        ZStack {
            Palette.sand.ignoresSafeArea()
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)], spacing: 16) {
                ForEach(BookKind.allCases) { kind in
                    VStack(spacing: 8) {
                        BookCover(kind: kind, title: "\(child.displayName)'s book", colour: Palette.childColour(child.colourIndex))
                        Text(kind.name).font(.footnote.weight(.semibold))
                    }
                }
            }
            .padding(.horizontal, 14)
            .padding(.top, 40)
        }
        .foregroundStyle(Palette.ink)
    }
}

/// One cover, drawn on a 200 by 280 board and scaled to the width it is given.
struct BookCover: View {
    let kind: BookKind
    let title: String
    let colour: Color

    private static let size = CGSize(width: 200, height: 280)
    private static let kraft = Color(light: 0xD2BF92, dark: 0x3F3526, night: 0x2C251B)
    private static let label = Color(light: 0xFFFDF6, dark: 0xE9E1D2)
    private var board: RoundedRectangle { RoundedRectangle(cornerRadius: kind == .leather ? 14 : 8, style: .continuous) }

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                material
                decoration
                binding
            }
            .frame(width: Self.size.width, height: Self.size.height)
            .scaleEffect(geometry.size.width / Self.size.width, anchor: .topLeading)
        }
        .aspectRatio(Self.size.width / Self.size.height, contentMode: .fit)
        .shadow(color: .black.opacity(0.24), radius: 5, y: 4)
        .accessibilityElement()
        .accessibilityLabel("\(kind.name) book")
    }

    private func grain(_ opacity: Double, _ tint: Color = Color(hex: 0x5A4320)) -> some View {
        Image(uiImage: Grain.image).resizable(resizingMode: .tile).foregroundStyle(tint).opacity(opacity).clipShape(board)
    }

    // MARK: What it is made of

    @ViewBuilder private var material: some View {
        switch kind {
        case .taped, .spiral, .scrapbook:
            board.fill(Self.kraft)
            grain(0.14)
        case .stitched:
            // Soft card in the child's colour, folded down the spine.
            board.fill(colour)
            grain(0.10)
        case .composition:
            board.fill(Color(hex: 0x1F1D1B))
            Marble().fill(Color(hex: 0xF4F0E6)).clipShape(board)
        case .leather:
            board.fill(LinearGradient(colors: [Color(hex: 0x8A5632), Color(hex: 0x6E4024)], startPoint: .topLeading, endPoint: .bottomTrailing))
            grain(0.22, .black)
            // Stitching all the way round, a little in from the edge.
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .stroke(Color(hex: 0xE2C79A).opacity(0.85), style: StrokeStyle(lineWidth: 1.6, lineCap: .round, dash: [5, 4]))
                .padding(9)
        }
    }

    // MARK: What is on it

    @ViewBuilder private var decoration: some View {
        switch kind {
        case .leather:
            // Pressed into the leather, not stuck on.
            VStack(spacing: 14) {
                Text(title).font(.system(size: 19, weight: .bold, design: .rounded))
                    .foregroundStyle(Color(hex: 0x3E2212))
                    .shadow(color: Color(hex: 0xC8996A).opacity(0.7), radius: 0, y: 1)
                Image("shape-quatrefoil").resizable().scaledToFit().frame(width: 54, height: 54)
                    .foregroundStyle(Color(hex: 0x4A2A16).opacity(0.75))
                    .shadow(color: Color(hex: 0xC8996A).opacity(0.7), radius: 0, y: 1)
            }
            .padding(.trailing, 22)
            // An elastic to hold it shut.
            Rectangle().fill(Color(hex: 0x3A2416)).frame(width: 9, height: Self.size.height)
                .shadow(color: .black.opacity(0.3), radius: 1, x: -1)
                .position(x: Self.size.width - 26, y: Self.size.height / 2)
        case .composition:
            // The printed label every composition book has.
            VStack(spacing: 6) {
                Text(title).font(.system(size: 19, weight: .bold, design: .rounded)).foregroundStyle(Color(hex: 0x1F1D1B))
                ForEach(0..<2, id: \.self) { _ in Rectangle().fill(Color(hex: 0x1F1D1B).opacity(0.5)).frame(height: 1) }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .frame(width: 138)
            .background(Self.label, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).stroke(Color(hex: 0x1F1D1B), lineWidth: 2))
            .position(x: Self.size.width / 2 + 10, y: 104)
            StickerView(style: .card(0), size: 58).rotationEffect(.degrees(-9)).position(x: 150, y: 216)
        default:
            VStack(spacing: 10) {
                Text(title).font(.system(size: 20, weight: .bold, design: .rounded)).foregroundStyle(Color(hex: 0x3A2A20))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background { Rectangle().fill(Self.label).shadow(color: .black.opacity(0.18), radius: 1.5, y: 1) }
                    .rotationEffect(.degrees(-2))
                // Puggle in crayon, as on the back of the stamp cards.
                ZStack(alignment: .topLeading) {
                    ForEach(Array(CardBack(theme: .beach).strokes.enumerated()), id: \.offset) { _, stroke in
                        CrayonStroke(path: stroke.0, colour: stroke.1, width: stroke.2 + 2,
                                     paper: kind == .stitched ? colour : Self.kraft)
                    }
                }
                .frame(width: 360, height: 215, alignment: .topLeading)
                .scaleEffect(0.5)
                .frame(width: 180, height: 108)
                HStack(spacing: -8) {
                    StickerView(style: .card(0), size: 46).rotationEffect(.degrees(-10))
                    StickerView(style: StickerStyle(shape: "shape-blossom", foil: .sunset, emblem: "icon-milestone"), size: 42)
                        .rotationEffect(.degrees(8))
                }
            }
            .padding(.leading, kind == .scrapbook ? 26 : 16)
        }
    }

    // MARK: How it is held together

    @ViewBuilder private var binding: some View {
        switch kind {
        case .taped:
            Rectangle().fill(colour).frame(width: 22, height: Self.size.height + 8)
                .overlay(LinearGradient(colors: [.white.opacity(0.3), .clear, .black.opacity(0.1)], startPoint: .leading, endPoint: .trailing))
                .shadow(color: .black.opacity(0.2), radius: 1, x: 1)
                .position(x: 7, y: Self.size.height / 2)
        case .spiral:
            // A wire coil: each turn comes up through a punched hole and goes round the edge.
            ForEach(0..<13, id: \.self) { turn in
                let y = 20 + CGFloat(turn) * 20
                Circle().fill(.black.opacity(0.45)).frame(width: 8, height: 8).position(x: 17, y: y)
                Capsule()
                    .stroke(LinearGradient(colors: [Color(hex: 0xE8E4DC), Color(hex: 0x8C8880), Color(hex: 0xD6D2CA)], startPoint: .top, endPoint: .bottom),
                            lineWidth: 2.6)
                    .frame(width: 28, height: 9)
                    .rotationEffect(.degrees(-14))
                    .mask(Rectangle().frame(width: 30, height: 20).offset(x: -3, y: -3))
                    .shadow(color: .black.opacity(0.35), radius: 0.8, y: 1)
                    .position(x: 6, y: y + 1)
            }
        case .stitched:
            // Folded and sewn: the thread shows as long stitches down the fold, knotted in the middle.
            Rectangle().fill(.black.opacity(0.07)).frame(width: 12, height: Self.size.height).position(x: 6, y: Self.size.height / 2)
            Path { path in
                path.move(to: CGPoint(x: 11, y: 26))
                path.addLine(to: CGPoint(x: 11, y: Self.size.height - 26))
            }
            .stroke(Palette.waratahFill, style: StrokeStyle(lineWidth: 2.4, lineCap: .round, dash: [30, 9]))
            Path { path in
                path.move(to: CGPoint(x: 11, y: 138))
                path.addQuadCurve(to: CGPoint(x: 24, y: 152), control: CGPoint(x: 25, y: 134))
                path.move(to: CGPoint(x: 11, y: 140))
                path.addQuadCurve(to: CGPoint(x: 20, y: 162), control: CGPoint(x: 8, y: 156))
            }
            .stroke(Palette.waratahFill, style: StrokeStyle(lineWidth: 2, lineCap: .round))
        case .composition:
            // Black cloth tape down the spine.
            Rectangle().fill(Color(hex: 0x1F1D1B)).frame(width: 30, height: Self.size.height).position(x: 15, y: Self.size.height / 2)
            Image(uiImage: Grain.image).resizable(resizingMode: .tile).foregroundStyle(.white).opacity(0.10)
                .frame(width: 30, height: Self.size.height).position(x: 15, y: Self.size.height / 2)
        case .scrapbook:
            // A hinge creased into the board, two eyelets, and a ribbon through them tied in a bow.
            Rectangle().fill(.black.opacity(0.10)).frame(width: 1.5, height: Self.size.height).position(x: 34, y: Self.size.height / 2)
            Rectangle().fill(.white.opacity(0.18)).frame(width: 1, height: Self.size.height).position(x: 36, y: Self.size.height / 2)
            Path { path in
                path.move(to: CGPoint(x: 18, y: 84))
                path.addLine(to: CGPoint(x: 18, y: 196))
            }
            .stroke(colour, style: StrokeStyle(lineWidth: 7, lineCap: .round))
            .shadow(color: .black.opacity(0.2), radius: 0.8, y: 1)
            ForEach([84.0, 196.0], id: \.self) { y in
                Circle().fill(Color(hex: 0x2A2420)).frame(width: 9, height: 9).position(x: 18, y: y)
                Circle().stroke(Color(hex: 0xCDBB8E), lineWidth: 2.4).frame(width: 13, height: 13).position(x: 18, y: y)
            }
            // The bow.
            Path { path in
                path.move(to: CGPoint(x: 18, y: 140))
                path.addCurve(to: CGPoint(x: 18, y: 140), control1: CGPoint(x: 44, y: 112), control2: CGPoint(x: 52, y: 146))
                path.move(to: CGPoint(x: 18, y: 140))
                path.addCurve(to: CGPoint(x: 18, y: 140), control1: CGPoint(x: 44, y: 168), control2: CGPoint(x: 52, y: 134))
                path.move(to: CGPoint(x: 18, y: 140))
                path.addQuadCurve(to: CGPoint(x: 40, y: 174), control: CGPoint(x: 22, y: 164))
                path.move(to: CGPoint(x: 18, y: 140))
                path.addQuadCurve(to: CGPoint(x: 6, y: 172), control: CGPoint(x: 18, y: 160))
            }
            .stroke(colour, style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round))
            .shadow(color: .black.opacity(0.2), radius: 0.8, y: 1)
        case .leather:
            // The spine is rounded: darker where it turns away.
            LinearGradient(colors: [.black.opacity(0.38), .black.opacity(0)], startPoint: .leading, endPoint: .trailing)
                .frame(width: 22, height: Self.size.height).position(x: 11, y: Self.size.height / 2).clipShape(board)
        }
    }
}

/// The black-and-white mottle of a composition book: pale blobs of every size on black.
private struct Marble: Shape {
    func path(in rect: CGRect) -> Path {
        var state: UInt64 = 0x9E3779B97F4A7C15
        func next() -> CGFloat {
            state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
            return CGFloat(state >> 11) / CGFloat(1 << 53)
        }
        var path = Path()
        for _ in 0..<1500 {
            let x = rect.minX + next() * rect.width, y = rect.minY + next() * rect.height
            let w = 4 + next() * 14, h = 3 + next() * 9
            path.addPath(Path(ellipseIn: CGRect(x: x - w / 2, y: y - h / 2, width: w, height: h))
                .applying(CGAffineTransform(translationX: -x, y: -y).rotated(by: next() * .pi).concatenating(CGAffineTransform(translationX: x, y: y))))
        }
        return path
    }
}
