import CoreData
import SwiftUI

/// A mock-up, not a feature: the child's book as a real spiral-bound book, with each first drawn in crayon
/// (30 November 2026). Ideas taken from children's television that uses crayon, not its drawings: a notebook
/// where a few thick strokes are drawn on one at a time; a line that wobbles a little, as if redrawn; and
/// colouring that goes outside the lines.
/// Shown with "-debugBook Ollie -debugBookStyle crayon"; "-debugBookPage 0" is the cover, 1 and up are pages.
struct CrayonBookMock: View {
    @EnvironmentObject private var store: FamilyStore
    @ObservedObject var child: Child
    private let page = UserDefaults.standard.integer(forKey: "debugBookPage")

    private static let perPage = 2

    var body: some View {
        let firsts = store.milestones(for: child)
        let pages = max(1, Int((Double(firsts.count) / Double(Self.perPage)).rounded(.up)))
        ZStack {
            Palette.sand.ignoresSafeArea()
            VStack(spacing: 14) {
                if page == 0 {
                    cover
                } else {
                    let start = (min(page, pages) - 1) * Self.perPage
                    sheet(Array(firsts.dropFirst(start).prefix(Self.perPage)), number: min(page, pages), of: pages, startIndex: start)
                }
            }
            .padding(.horizontal, 14)
            .padding(.top, 70)
            .padding(.bottom, 30)
        }
        .foregroundStyle(Palette.ink)
    }

    // MARK: Cover

    private var cover: some View {
        let theme = CardTheme.beach
        return ZStack {
            RoundedRectangle(cornerRadius: 22, style: .continuous).fill(theme.paper)
            Image(uiImage: Grain.image).resizable(resizingMode: .tile)
                .foregroundStyle(Color(light: 0x5A4320, dark: 0x1A140D)).opacity(0.13)
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            VStack(spacing: 18) {
                // A paper label, stuck on a little crooked.
                VStack(spacing: 2) {
                    Text("\(child.displayName)'s book").displayFont(40)
                    Text("Firsts, stamps and stickers").font(.subheadline.weight(.medium)).foregroundStyle(Palette.muted)
                }
                .padding(.horizontal, 22)
                .padding(.vertical, 14)
                .background(Palette.scrap, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .shadow(color: .black.opacity(0.15), radius: 2, y: 1)
                .rotationEffect(.degrees(-2))
                // Puggle, as a child draws her: the drawing already on the back of the stamp cards.
                CardCanvas {
                    ForEach(Array(CardBack(theme: theme).strokes.enumerated()), id: \.offset) { _, stroke in
                        CrayonStroke(path: stroke.0, colour: stroke.1, width: stroke.2 + 1, paper: theme.paper)
                    }
                }
                .scaleEffect(1.05)
                .padding(.vertical, 26)
                HStack(spacing: -10) {
                    StickerView(style: .card(0), size: 76).rotationEffect(.degrees(-10))
                    StickerView(style: StickerStyle(shape: "shape-blossom", foil: .sunset, emblem: "icon-milestone"), size: 70)
                        .rotationEffect(.degrees(8))
                    StickerView(style: StickerStyle(shape: "shape-soft-hexagon", foil: .gold, emblem: "icon-solids"), size: 66)
                        .rotationEffect(.degrees(-4))
                }
            }
            .padding(.leading, 30)
        }
        .overlay(alignment: .leading) { Binding() }
        .shadow(color: .black.opacity(0.22), radius: 8, y: 5)
    }

    // MARK: A page

    private func sheet(_ firsts: [Event], number: Int, of pages: Int, startIndex: Int) -> some View {
        ZStack {
            // The pages underneath, showing at the edge.
            RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Palette.scrap).offset(x: 5, y: 5).opacity(0.6)
            RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Palette.scrap)
            Image(uiImage: Grain.image).resizable(resizingMode: .tile)
                .foregroundStyle(Color(light: 0x5A4320, dark: 0xFFFFFF)).opacity(0.06)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(firsts.enumerated()), id: \.offset) { index, event in
                    entry(event, index: startIndex + index)
                    if index < firsts.count - 1 { SquiggleLabel().padding(.vertical, 10) }
                }
                Spacer(minLength: 0)
                Text("\(number) of \(pages)")
                    .font(.footnote).monospacedDigit().foregroundStyle(Palette.muted)
                    .frame(maxWidth: .infinity)
            }
            .padding(.leading, 44)
            .padding(.trailing, 18)
            .padding(.vertical, 22)
        }
        .overlay(alignment: .leading) { Binding() }
        .shadow(color: .black.opacity(0.16), radius: 6, y: 4)
    }

    private func entry(_ event: Event, index: Int) -> some View {
        let title = event.detail ?? "A first"
        return VStack(alignment: .leading, spacing: 10) {
            CrayonSketch(sketch: .forFirst(title), delay: Double(index % Self.perPage) * 1.3)
                .frame(maxWidth: .infinity)
                .aspectRatio(160 / 110, contentMode: .fit)
                .overlay(alignment: .topTrailing) {
                    StickerView(style: StickerStyle(shape: "shape-blossom", foil: .sunset, emblem: "icon-milestone"), size: 64)
                        .rotationEffect(.degrees(index.isMultiple(of: 2) ? 9 : -8))
                        .offset(x: 4, y: -6)
                }
            VStack(alignment: .leading, spacing: 2) {
                Text(title).displayFont(26)
                if let at = event.startedAt {
                    let age = child.ageText(at: at)
                    Text(at.formatted(.dateTime.day().month(.wide).year()) + (age.isEmpty ? "" : ", at \(age)"))
                        .font(.subheadline).foregroundStyle(Palette.muted)
                }
            }
        }
    }
}

/// The spiral down the spine: a hole in the page and a wire ring through each.
private struct Binding: View {
    var body: some View {
        GeometryReader { geometry in
            let count = max(6, Int(geometry.size.height / 34))
            VStack(spacing: 0) {
                ForEach(0..<count, id: \.self) { _ in
                    ZStack {
                        Circle().fill(.black.opacity(0.28)).frame(width: 9, height: 9).offset(x: 18)
                        Capsule().fill(Color(light: 0x8E8474, dark: 0xA79C8B))
                            .frame(width: 26, height: 5).offset(x: 4)
                            .shadow(color: .black.opacity(0.25), radius: 1, y: 1)
                    }
                    .frame(maxHeight: .infinity)
                }
            }
            .frame(width: 30)
            .padding(.vertical, 14)
        }
        .frame(width: 30)
        .accessibilityHidden(true)
    }
}

/// A small crayon drawing for a first, on a 160 by 110 sheet: a scribble of colour first, then the lines.
struct FirstSketch {
    /// Colouring in, drawn first and loosely, so it goes outside the lines.
    var fills: [(Path, Color, CGFloat)] = []
    var lines: [(Path, Color, CGFloat)]

    private static func oval(_ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: x - rx, y: y - ry, width: rx * 2, height: ry * 2))
    }

    private static func line(_ points: [(CGFloat, CGFloat)]) -> Path {
        var path = Path()
        path.addLines(points.map { CGPoint(x: $0.0, y: $0.1) })
        return path
    }

    /// Back and forth across a box, the way a child colours in.
    private static func scribble(x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat, rows: Int) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: x, y: y))
        for row in 0..<rows {
            let rowY = y + height * CGFloat(row) / CGFloat(rows - 1)
            path.addLine(to: CGPoint(x: row.isMultiple(of: 2) ? x + width + 5 : x - 4, y: rowY + (row.isMultiple(of: 3) ? 3 : -2)))
        }
        return path
    }

    private static func face(smile: Path) -> FirstSketch {
        var eyes = oval(64, 46, 3, 4)
        eyes.addPath(oval(96, 46, 3, 4))
        var cheeks = line([(48, 62), (56, 58), (52, 68), (60, 63)])
        cheeks.addPath(line([(100, 63), (108, 58), (104, 68), (112, 62)]))
        return FirstSketch(fills: [(scribble(x: 46, y: 26, width: 68, height: 62, rows: 9), CardTheme.yellow, 9)],
                      lines: [(oval(80, 56, 40, 38), CardTheme.brown, 5), (eyes, CardTheme.brown, 5),
                              (smile, CardTheme.red, 5), (cheeks, CardTheme.pink, 4)])
    }

    static func forFirst(_ title: String) -> FirstSketch {
        let name = title.lowercased()
        if name.contains("smile") {
            var smile = Path()
            smile.move(to: CGPoint(x: 60, y: 66))
            smile.addQuadCurve(to: CGPoint(x: 100, y: 66), control: CGPoint(x: 80, y: 88))
            return face(smile: smile)
        }
        if name.contains("laugh") {
            var smile = Path()
            smile.move(to: CGPoint(x: 58, y: 64))
            smile.addQuadCurve(to: CGPoint(x: 102, y: 64), control: CGPoint(x: 80, y: 96))
            smile.closeSubpath()
            var sketch = face(smile: smile)
            // Laugh lines either side.
            var ha = line([(22, 30), (32, 38)])
            ha.addPath(line([(16, 52), (30, 54)]))
            ha.addPath(line([(138, 30), (128, 38)]))
            ha.addPath(line([(144, 52), (130, 54)]))
            sketch.lines.append((ha, CardTheme.blue, 4))
            return sketch
        }
        if name.contains("roll") {
            // A round baby and the way round she went.
            var arrow = Path()
            arrow.move(to: CGPoint(x: 30, y: 44))
            arrow.addQuadCurve(to: CGPoint(x: 130, y: 44), control: CGPoint(x: 80, y: -6))
            arrow.addPath(line([(126, 26), (131, 45), (112, 44)]))
            var eyes = oval(70, 68, 3, 3.5)
            eyes.addPath(oval(90, 68, 3, 3.5))
            return FirstSketch(fills: [(scribble(x: 54, y: 52, width: 52, height: 40, rows: 7), CardTheme.pink, 8)],
                          lines: [(oval(80, 72, 30, 26), CardTheme.brown, 5), (eyes, CardTheme.brown, 5),
                                  (arrow, CardTheme.blue, 5), (line([(20, 100), (140, 100)]), CardTheme.green, 5)])
        }
        if name.contains("food") || name.contains("solid") {
            var bowl = Path()
            bowl.move(to: CGPoint(x: 36, y: 56))
            bowl.addQuadCurve(to: CGPoint(x: 116, y: 56), control: CGPoint(x: 76, y: 124))
            bowl.closeSubpath()
            var steam = Path()
            for x in [60.0, 78.0, 96.0] {
                steam.move(to: CGPoint(x: x, y: 44))
                steam.addQuadCurve(to: CGPoint(x: x + 2, y: 30), control: CGPoint(x: x - 7, y: 37))
                steam.addQuadCurve(to: CGPoint(x: x, y: 16), control: CGPoint(x: x + 9, y: 23))
            }
            var spoon = line([(118, 40), (144, 22)])
            spoon.addPath(oval(114, 44, 7, 5))
            return FirstSketch(fills: [(scribble(x: 46, y: 60, width: 60, height: 26, rows: 5), CardTheme.yellow, 9)],
                          lines: [(bowl, CardTheme.blue, 5), (steam, CardTheme.pink, 4), (spoon, CardTheme.brown, 5)])
        }
        if name.contains("step") || name.contains("walk") {
            var feet = oval(52, 70, 13, 20)
            feet.addPath(oval(104, 46, 13, 20))
            var toes = Path()
            for i in 0..<4 {
                toes.addPath(oval(40 + CGFloat(i) * 8, 42 - CGFloat(i % 2) * 3, 2, 2))
                toes.addPath(oval(92 + CGFloat(i) * 8, 18 - CGFloat(i % 2) * 3, 2, 2))
            }
            return FirstSketch(fills: [(scribble(x: 40, y: 54, width: 22, height: 32, rows: 6), CardTheme.pink, 7)],
                          lines: [(feet, CardTheme.brown, 5), (toes, CardTheme.brown, 2.5),
                                  (line([(16, 102), (144, 102)]), CardTheme.green, 5)])
        }
        if name.contains("word") || name.contains("talk") {
            // A speech bubble with a few scribbled words in it.
            var bubble = Path()
            bubble.addRoundedRect(in: CGRect(x: 26, y: 14, width: 108, height: 62), cornerSize: CGSize(width: 26, height: 26))
            let tail = line([(58, 76), (48, 98), (78, 76)])
            var words = line([(46, 36), (58, 30), (70, 38), (82, 30), (94, 38), (112, 32)])
            words.addPath(line([(46, 56), (60, 50), (72, 58), (88, 52)]))
            return FirstSketch(fills: [(scribble(x: 36, y: 22, width: 88, height: 46, rows: 7), CardTheme.blue, 8)],
                               lines: [(bubble, CardTheme.blue, 5), (tail, CardTheme.blue, 5), (words, CardTheme.red, 4)])
        }
        // Anything else: a star.
        var star = Path()
        for i in 0..<10 {
            let a = Double(i) / 10 * 2 * .pi - .pi / 2
            let r: CGFloat = i.isMultiple(of: 2) ? 42 : 18
            let point = CGPoint(x: 80 + CGFloat(cos(a)) * r, y: 56 + CGFloat(sin(a)) * r)
            if i == 0 { star.move(to: point) } else { star.addLine(to: point) }
        }
        star.closeSubpath()
        return FirstSketch(fills: [(scribble(x: 54, y: 34, width: 52, height: 44, rows: 7), CardTheme.yellow, 9)],
                      lines: [(star, CardTheme.red, 5)])
    }
}

/// Draws a sketch on, a stroke at a time, then lets the line wobble a little as if it were redrawn.
/// With Reduce Motion it is simply there.
struct CrayonSketch: View {
    let sketch: FirstSketch
    var delay: Double = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var began = Date.now

    private static let perStroke = 0.42

    var body: some View {
        TimelineView(.periodic(from: began, by: 1.0 / 30)) { context in
            let time = reduceMotion ? 100 : context.date.timeIntervalSince(began) - 0.5 - delay
            let strokes = sketch.fills + sketch.lines
            // Three slightly different placings, changed six times a second.
            let boil = reduceMotion ? 0 : Int(max(0, time) * 6) % 3
            GeometryReader { geometry in
                ZStack(alignment: .topLeading) {
                    ForEach(Array(strokes.enumerated()), id: \.offset) { index, stroke in
                        let progress = min(1, max(0, (time - Double(index) * Self.perStroke * 0.8) / Self.perStroke))
                        if progress > 0 {
                            let wobble = CGFloat((index + boil) % 3 - 1) * 0.7
                            CrayonStroke(path: stroke.0.trimmedPath(from: 0, to: progress), colour: stroke.1.opacity(index < sketch.fills.count ? 0.55 : 1),
                                         width: stroke.2, paper: Palette.scrap)
                                .offset(x: wobble, y: -wobble * 0.6)
                                .rotationEffect(.degrees(Double(wobble) * 0.5))
                        }
                    }
                }
                .frame(width: 160, height: 110, alignment: .topLeading)
                .scaleEffect(geometry.size.width / 160, anchor: .topLeading)
            }
        }
        .accessibilityHidden(true)
    }
}
