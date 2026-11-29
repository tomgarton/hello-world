import SwiftUI

/// A short burst of small shapes for a happy moment: a few sparkles when an entry is saved, confetti for a
/// milestone (29 November 2026). Kept for moments only; nothing here runs while the app is at rest.
///
/// Every piece's path is worked out from the time since the burst began, so nothing is stored between frames.
/// Shows nothing with Reduce Motion. `quiet` (a child asleep, or the night look) gives fewer, fainter pieces.
struct ParticleBurst<Trigger: Equatable>: View {
    enum Kind {
        /// A few of the app's four-lobed sparkles, popping outward and fading.
        case sparkle
        /// Paper pieces thrown up in a fan, turning as they fall.
        case confetti
        /// The brand's own soft shapes (quatrefoil, pill, blossom, pebble, soft square), fewer and larger
        /// than confetti, tossed up and drifting down without the paper flip (30 November 2026).
        case softShapes
        /// The save sparkle made big: quatrefoils only, bursting all round and twinkling as they hang.
        case shower
        /// Blossoms drifting down from the top of the screen, swaying as they fall.
        case blossoms

        var seconds: Double {
            switch self {
            case .sparkle: 0.95
            case .confetti, .softShapes: 3.2
            case .shower: 2.6
            case .blossoms: 3.6
            }
        }

        /// The one a milestone uses. Confetti until another is chosen; "-debugHooray shapes", "shower" or
        /// "blossoms" shows the others for checking.
        static var milestone: Kind {
            switch UserDefaults.standard.string(forKey: "debugHooray") {
            case "shapes": .softShapes
            case "shower": .shower
            case "blossoms": .blossoms
            default: .confetti
            }
        }
    }

    let kind: Kind
    /// A new value starts a burst. Nothing shows until it first changes, unless `startsAtOnce` is set.
    let trigger: Trigger
    var quiet = false
    /// Where in the view the burst begins.
    var from: UnitPoint = .center
    /// Begin as soon as the view appears, for a burst that belongs to a screen arriving.
    var startsAtOnce = false
    /// Seconds to wait before the pieces appear, to land on the beat of something else.
    var delay: Double = 0

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var began: Date?
    @State private var seed: UInt64 = 1

    var body: some View {
        TimelineView(.animation(paused: began == nil)) { context in
            Canvas { canvas, size in
                guard let began else { return }
                let t = context.date.timeIntervalSince(began)
                guard t >= 0, t < kind.seconds else { return }
                let origin = CGPoint(x: size.width * from.x, y: size.height * from.y)
                for piece in Self.pieces(kind, seed: seed, quiet: quiet) {
                    piece.draw(in: &canvas, at: t, from: origin, size: size, kind: kind, quiet: quiet)
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onChange(of: trigger) { _, _ in start() }
        .onAppear { if startsAtOnce { start() } }
        // The clock stops once the last piece has gone.
        .task(id: began) {
            guard began != nil else { return }
            try? await Task.sleep(for: .seconds(delay + kind.seconds + 0.1))
            if !Task.isCancelled { began = nil }
        }
    }

    private func start() {
        guard !reduceMotion else { return }
        seed = UInt64.random(in: 1...UInt64.max)
        began = Date.now.addingTimeInterval(delay)
    }

    private static func pieces(_ kind: Kind, seed: UInt64, quiet: Bool) -> [Piece] {
        var random = Seeded(state: seed)
        let count: Int
        switch kind {
        case .sparkle: count = quiet ? 5 : 9
        case .confetti: count = quiet ? 28 : 70
        case .softShapes: count = quiet ? 12 : 26
        case .shower: count = quiet ? 16 : 34
        case .blossoms: count = quiet ? 10 : 22
        }
        return (0..<count).map { index in
            switch kind {
            case .sparkle:
                // Spread evenly round the circle, each nudged a little, so no two bursts look the same
                // and none leaves a gap.
                let angle = (Double(index) + random.next(in: -0.3...0.3)) / Double(count) * 2 * .pi
                return Piece(angle: angle, speed: random.next(in: 260...380), size: random.next(in: 9...16),
                             spin: random.next(in: -2.5...2.5), wait: random.next(in: 0...0.08),
                             colour: index % 3, form: .quatrefoil)
            case .confetti:
                // Up and outward in a fan, 55 degrees either side of straight up.
                let angle = -Double.pi / 2 + random.next(in: -0.96...0.96)
                return Piece(angle: angle, speed: random.next(in: 620...1250), size: random.next(in: 7...13),
                             spin: random.next(in: -9...9), wait: random.next(in: 0...0.18),
                             colour: index % 5, form: index % 4 != 0 ? .paper : .quatrefoil)
            case .softShapes:
                // The same fan as confetti, thrown more gently, and turning slowly.
                let angle = -Double.pi / 2 + random.next(in: -0.96...0.96)
                return Piece(angle: angle, speed: random.next(in: 520...1050), size: random.next(in: 18...30),
                             spin: random.next(in: -1.6...1.6), wait: random.next(in: 0...0.2),
                             colour: index % 5, form: Piece.Form.soft[index % Piece.Form.soft.count])
            case .shower:
                let angle = (Double(index) + random.next(in: -0.45...0.45)) / Double(count) * 2 * .pi
                return Piece(angle: angle, speed: random.next(in: 380...1000), size: random.next(in: 12...26),
                             spin: random.next(in: -1.2...1.2), wait: random.next(in: 0...0.25),
                             colour: index % 3, form: .quatrefoil, across: random.next(in: 0...1))
            case .blossoms:
                // Here speed is the fall, in points a second, and angle is where the sway starts.
                return Piece(angle: random.next(in: 0...6.28), speed: random.next(in: 230...380),
                             size: random.next(in: 20...34), spin: random.next(in: -0.9...0.9),
                             wait: random.next(in: 0...1.1), colour: index % 3, form: .blossom,
                             across: (Double(index) + random.next(in: 0.1...0.9)) / Double(count))
            }
        }
    }
}

/// One sparkle or one piece of confetti.
private struct Piece {
    let angle: Double
    /// Points a second as it leaves.
    let speed: Double
    let size: Double
    /// Turns a second, in radians.
    let spin: Double
    let wait: Double
    let colour: Int
    let form: Form
    /// A number from 0 to 1 of the piece's own: how far across the screen a blossom falls, and where a
    /// shower's twinkle starts.
    var across: Double = 0

    enum Form {
        /// A flat paper piece that shows its edge as it turns.
        case paper
        case quatrefoil, pill, blossom, pebble, softSquare

        static let soft: [Form] = [.quatrefoil, .pill, .blossom, .pebble, .softSquare]
    }

    private static let sparkleColours: [Color] = [Palette.wattle, Palette.fixedPaper, Color(hex: 0xF2A7A0)]
    private static let confettiColours: [Color] = [
        Palette.fixedPaper, Palette.gum, Palette.harbour, Palette.waratahFill, Color(hex: 0xF2A7A0),
    ]

    /// Paper, with the pink and two of the brand colours: each shows on wattle yellow and on the page.
    private static let softColours: [Color] = [
        Palette.fixedPaper, Color(hex: 0xF2A7A0), Palette.fixedPaper, Palette.gum, Palette.harbour,
    ]
    private static let showerColours: [Color] = [Palette.fixedPaper, Palette.fixedPaper, Color(hex: 0xF2A7A0)]

    func draw<Trigger>(in canvas: inout GraphicsContext, at time: Double, from origin: CGPoint, size bounds: CGSize,
                       kind: ParticleBurst<Trigger>.Kind, quiet: Bool) {
        let t = time - wait
        guard t > 0 else { return }
        let life = kind.seconds - wait
        // The air slows each piece (drag), and it falls (gravity). Both in closed form.
        let drag: Double, gravity: Double
        switch kind {
        case .sparkle: (drag, gravity) = (4.2, 70)
        case .confetti: (drag, gravity) = (2.6, 430)
        case .softShapes: (drag, gravity) = (2.8, 300)
        case .shower: (drag, gravity) = (3.4, 45)
        case .blossoms: (drag, gravity) = (0, 0)
        }
        let x: Double, y: Double
        if kind == .blossoms {
            // Straight down from above the screen, swaying from side to side.
            x = bounds.width * across + sin(t * 2.1 + angle) * 22
            y = -40 + speed * t
        } else {
            let travelled = (1 - exp(-drag * t)) / drag
            x = origin.x + cos(angle) * speed * travelled
            y = origin.y + sin(angle) * speed * travelled + gravity * t * t / 2
        }
        // Each pops in over a tenth of a second, then fades over the last third of its life.
        let pop = min(1, t / 0.1)
        let fade = min(1, max(0, (life - t) / (life * (kind == .blossoms ? 0.2 : 0.35))))
        var scale = pop
        switch kind {
        case .sparkle: scale *= 0.55 + 0.45 * fade
        // Each swells and shrinks a little in its own time, like a twinkle.
        case .shower: scale *= (0.5 + 0.5 * fade) * (0.8 + 0.2 * sin(t * 9 + across * 6.28))
        default: break
        }
        if quiet { scale *= 0.85 }
        let side = size * scale
        var piece = canvas
        piece.opacity = fade * (quiet ? 0.6 : 1)
        piece.translateBy(x: x, y: y)
        piece.rotate(by: .radians(spin * t))
        let colours: [Color]
        switch kind {
        case .sparkle: colours = Self.sparkleColours
        case .confetti: colours = Self.confettiColours
        case .softShapes: colours = Self.softColours
        case .shower, .blossoms: colours = Self.showerColours
        }
        let colour = colours[colour % colours.count]
        let rect = CGRect(x: -side / 2, y: -side / 2, width: side, height: side)
        switch form {
        case .paper:
            // A paper piece turning over: its width closes to an edge and opens again.
            let turn = abs(cos(spin * 1.7 * t + angle))
            let paper = CGRect(x: -side / 2 * max(0.12, turn), y: -side * 0.32, width: side * max(0.12, turn), height: side * 0.64)
            piece.fill(Path(roundedRect: paper, cornerRadius: side * 0.12), with: .color(colour))
        case .quatrefoil:
            piece.fill(Quatrefoil().path(in: rect), with: .color(colour))
        case .pill:
            piece.fill(Path(roundedRect: rect.insetBy(dx: 0, dy: side * 0.27), cornerRadius: side * 0.23), with: .color(colour))
        case .pebble:
            piece.fill(Path(ellipseIn: rect.insetBy(dx: side * 0.1, dy: side * 0.16)), with: .color(colour))
        case .softSquare:
            piece.fill(Path(roundedRect: rect.insetBy(dx: side * 0.12, dy: side * 0.12), cornerRadius: side * 0.22), with: .color(colour))
        case .blossom:
            // Five round petals and a wattle-yellow middle, ringed so it shows on yellow too.
            var petals = Path()
            for petal in 0..<5 {
                let turn = Double(petal) / 5 * 2 * .pi
                let r = side * 0.24
                petals.addEllipse(in: CGRect(x: cos(turn) * side * 0.26 - r, y: sin(turn) * side * 0.26 - r, width: r * 2, height: r * 2))
            }
            piece.fill(petals, with: .color(colour))
            let middle = Path(ellipseIn: rect.insetBy(dx: side * 0.36, dy: side * 0.36))
            piece.fill(middle, with: .color(Palette.wattle))
            piece.stroke(middle, with: .color(Palette.fixedInk.opacity(0.55)), lineWidth: max(1, side * 0.05))
        }
    }
}

/// The same numbers every time for the same seed, so a burst holds its shape from frame to frame.
private struct Seeded {
    var state: UInt64

    mutating func next(in range: ClosedRange<Double>) -> Double {
        state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        let unit = Double(state >> 11) / Double(1 << 53)
        return range.lowerBound + unit * (range.upperBound - range.lowerBound)
    }
}
