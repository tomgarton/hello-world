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

        var seconds: Double { self == .sparkle ? 0.95 : 3.2 }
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
                    piece.draw(in: &canvas, at: t, from: origin, kind: kind, quiet: quiet)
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
        }
        return (0..<count).map { index in
            switch kind {
            case .sparkle:
                // Spread evenly round the circle, each nudged a little, so no two bursts look the same
                // and none leaves a gap.
                let angle = (Double(index) + random.next(in: -0.3...0.3)) / Double(count) * 2 * .pi
                return Piece(angle: angle, speed: random.next(in: 260...380), size: random.next(in: 9...16),
                             spin: random.next(in: -2.5...2.5), wait: random.next(in: 0...0.08),
                             colour: index % 3, flat: false)
            case .confetti:
                // Up and outward in a fan, 55 degrees either side of straight up.
                let angle = -Double.pi / 2 + random.next(in: -0.96...0.96)
                return Piece(angle: angle, speed: random.next(in: 620...1250), size: random.next(in: 7...13),
                             spin: random.next(in: -9...9), wait: random.next(in: 0...0.18),
                             colour: index % 5, flat: index % 4 != 0)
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
    /// A flat paper piece that shows its edge as it turns; otherwise a sparkle.
    let flat: Bool

    private static let sparkleColours: [Color] = [Palette.wattle, Palette.fixedPaper, Color(hex: 0xF2A7A0)]
    private static let confettiColours: [Color] = [
        Palette.fixedPaper, Palette.gum, Palette.harbour, Palette.waratahFill, Color(hex: 0xF2A7A0),
    ]

    func draw<Trigger>(in canvas: inout GraphicsContext, at time: Double, from origin: CGPoint,
                       kind: ParticleBurst<Trigger>.Kind, quiet: Bool) {
        let t = time - wait
        guard t > 0 else { return }
        let life = kind.seconds - wait
        // The air slows each piece (drag), and it falls (gravity). Both in closed form.
        let drag: Double = kind == .sparkle ? 4.2 : 2.6
        let gravity: Double = kind == .sparkle ? 70 : 430
        let travelled = (1 - exp(-drag * t)) / drag
        let x = origin.x + cos(angle) * speed * travelled
        let y = origin.y + sin(angle) * speed * travelled + gravity * t * t / 2
        // Each pops in over a tenth of a second, then fades over the last third of its life.
        let pop = min(1, t / 0.1)
        let fade = min(1, max(0, (life - t) / (life * 0.35)))
        var scale = pop * (kind == .sparkle ? 0.55 + 0.45 * fade : 1)
        if quiet { scale *= 0.85 }
        let side = size * scale
        var piece = canvas
        piece.opacity = fade * (quiet ? 0.6 : 1)
        piece.translateBy(x: x, y: y)
        piece.rotate(by: .radians(spin * t))
        let colours = kind == .sparkle ? Self.sparkleColours : Self.confettiColours
        let colour = colours[colour % colours.count]
        if flat {
            // A paper piece turning over: its width closes to an edge and opens again.
            let turn = abs(cos(spin * 1.7 * t + angle))
            let rect = CGRect(x: -side / 2 * max(0.12, turn), y: -side * 0.32, width: side * max(0.12, turn), height: side * 0.64)
            piece.fill(Path(roundedRect: rect, cornerRadius: side * 0.12), with: .color(colour))
        } else {
            let rect = CGRect(x: -side / 2, y: -side / 2, width: side, height: side)
            piece.fill(Quatrefoil().path(in: rect), with: .color(colour))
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
