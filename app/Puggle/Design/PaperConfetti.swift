import simd
import SwiftUI

/// Confetti that behaves like paper (11 December 2026), after the "Paper Confetti" component Tom sent. The
/// flat confetti before it moved each piece along a fixed curve and squashed it to look like turning. Here
/// each piece is a small sheet in space: it is thrown, it tumbles, the air pushes on its face more than on
/// its edge, so it flutters and slides sideways as it falls, it is lit from the top left with a darker
/// back, some pieces are foil, and each has a soft shadow on the page. Written for this app; the pieces
/// are the app's colours, and one shape in five is Puggle's quatrefoil.
///
/// The flat confetti is kept: "-debugHooray flat".
///
/// The few sparkles round Puggle when an entry is saved are the same paper, small (20 December 2026):
/// `.sparkle` throws a handful of little quatrefoils all round, light enough to hang for a moment.
struct PaperConfetti<Trigger: Equatable>: View {
    enum Style {
        /// A milestone: a great many pieces thrown up in a fan, falling the length of the screen.
        case burst
        /// A save: a few small quatrefoils popping outward, gone in about a second.
        case sparkle
    }

    /// A new value throws a burst.
    let trigger: Trigger
    /// Where in the view the burst begins.
    var from: UnitPoint = .center
    var count = 130
    var style = Style.burst
    /// A child asleep, or the night look: fewer and fainter.
    var quiet = false
    /// Seconds to wait before the pieces appear, to land on the beat of something else.
    var delay: Double = 0

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var air = ConfettiAir()
    @State private var began: Date?

    var body: some View {
        GeometryReader { area in
            TimelineView(.animation(paused: began == nil)) { context in
                let sheets = air.sheets(at: context.date, in: area.size)
                Canvas { canvas, _ in
                    // The shadows first, all together and softened.
                    canvas.opacity = quiet ? 0.6 : 1
                    // A save's sparkles are in the air over the scene, with no page behind to take a shadow.
                    if style == .burst { canvas.drawLayer { under in
                        under.addFilter(.blur(radius: 4))
                        under.opacity = 0.16
                        for sheet in sheets {
                            under.fill(sheet.outline(sheet.shadow), with: .color(.black))
                        }
                    } }
                    for sheet in sheets {
                        let path = sheet.outline(sheet.place)
                        canvas.fill(path, with: .color(sheet.colour))
                        if sheet.shade > 0 {
                            canvas.fill(path, with: .color(.black.opacity(sheet.shade)))
                        } else if sheet.shade < 0 {
                            canvas.fill(path, with: .color(.white.opacity(-sheet.shade)))
                        }
                    }
                }
                .onChange(of: trigger) { _, _ in throwBurst(in: area.size) }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        // The clock stops once the last piece has gone.
        .task(id: began) {
            guard began != nil else { return }
            try? await Task.sleep(for: .seconds((style == .sparkle ? 1.4 : ConfettiAir.longest) + 0.5))
            if !Task.isCancelled { began = nil; air.clear() }
        }
    }

    private func throwBurst(in size: CGSize) {
        guard !reduceMotion else { return }
        let origin = CGPoint(x: size.width * from.x, y: size.height * from.y)
        if style == .sparkle {
            Task {
                if delay > 0 { try? await Task.sleep(for: .seconds(delay)) }
                air.throwPieces(quiet ? 5 : 9, from: origin, angle: -.pi / 2, spread: 2 * .pi, strength: 300,
                                kind: .sparkle)
                began = .now
            }
            return
        }
        let strength = min(2600, 900 + size.height * 2.05)
        // Most of it up in a wide fan, and a ring all round so nothing looks aimed.
        air.throwPieces(count, from: origin, angle: -.pi / 2, spread: 1.9, strength: strength * 0.46)
        air.throwPieces(count / 3, from: origin, angle: -.pi / 2, spread: 2 * .pi, strength: strength * 0.26)
        began = .now
    }
}

extension PaperConfetti where Trigger == Bool {
    /// A milestone gets the paper confetti unless "-debugHooray" asks for one of the older bursts.
    static var chosen: Bool { ConfettiAir.chosen }
}

/// One piece as it is drawn this frame.
struct ConfettiSheet {
    enum Shape { case rect, square, circle, strip, quatrefoil }

    var shape: Shape
    /// Takes the unit square about the origin to where the piece is on screen.
    var place: CGAffineTransform
    /// The same for its shadow on the page.
    var shadow: CGAffineTransform
    var colour: Color
    /// Black over it by this much; white, when below nothing.
    var shade: Double

    func outline(_ transform: CGAffineTransform) -> Path {
        let unit = CGRect(x: -0.5, y: -0.5, width: 1, height: 1)
        switch shape {
        case .rect, .square, .strip: return Path(unit).applying(transform)
        case .circle: return Path(ellipseIn: unit).applying(transform)
        case .quatrefoil: return Quatrefoil().path(in: unit).applying(transform)
        }
    }
}

/// The pieces in the air, and the air's push on them.
@MainActor
final class ConfettiAir {
    /// The longest a piece lasts, in seconds.
    static let longest = 9.0

    private struct Piece {
        var place: SIMD3<Double>
        var speed: SIMD3<Double>
        var turn: simd_quatd
        var spin: SIMD3<Double>
        var width: Double
        var height: Double
        var shape: ConfettiSheet.Shape
        var colour: Color
        var foil: Bool
        var drag: Double
        /// A save's sparkle: it pops out, slows and hangs, and keeps its own colour.
        var sparkle = false
        var age = 0.0
        var life: Double
    }

    private var pieces: [Piece] = []
    private var last: Date?
    private var owed = 0.0

    private static let colours: [Color] = [
        Palette.fixedPaper, Palette.gum, Palette.harbour, Palette.waratahFill, Color(hex: 0xF2A7A0), Palette.wattle,
    ]
    /// The save sparkle's own three, as before it was paper.
    private static let sparkleColours: [Color] = [Palette.wattle, Palette.fixedPaper, Color(hex: 0xF2A7A0)]
    /// Paper unless "-debugHooray" asks for one of the older bursts.
    static var chosen: Bool { UserDefaults.standard.string(forKey: "debugHooray") == nil }
    private static let light = simd_normalize(SIMD3<Double>(-0.38, -0.62, 0.68))
    /// How far behind the pieces the page is, for the shadows.
    private static let page = -140.0

    func clear() {
        pieces = []
        last = nil
        owed = 0
    }

    /// Angles in radians; straight up is minus a quarter turn. Strength is points a second.
    func throwPieces(_ count: Int, from origin: CGPoint, angle: Double, spread: Double, strength: Double,
                     kind: PaperConfetti<Bool>.Style = .burst) {
        if kind == .sparkle {
            for index in 0..<count {
                // Spread evenly round the circle, each nudged a little, so none leaves a gap.
                let way = (Double(index) + .random(in: -0.3...0.3)) / Double(count) * 2 * .pi
                let pace = strength * Double.random(in: 0.8...1.2)
                let axis = simd_normalize(SIMD3<Double>(.random(in: -1...1), .random(in: -1...1), .random(in: -1...1)) + 0.001)
                let side = Double.random(in: 14...23)
                pieces.append(Piece(
                    place: SIMD3(origin.x, origin.y, .random(in: -20...20)),
                    speed: SIMD3(cos(way) * pace, sin(way) * pace, .random(in: -30...30)),
                    // Mostly facing the eye to begin with, so it reads as a sparkle before it turns.
                    turn: simd_quatd(angle: .random(in: -0.5...0.5), axis: axis),
                    spin: SIMD3(.random(in: -5...5), .random(in: -5...5), .random(in: -3...3)),
                    width: side, height: side, shape: .quatrefoil,
                    colour: Self.sparkleColours[index % 3], foil: index % 3 == 1,
                    drag: 1, sparkle: true, life: .random(in: 0.85...1.1)))
            }
            return
        }
        let shapes: [ConfettiSheet.Shape] = [.rect, .rect, .square, .circle, .strip, .quatrefoil]
        for _ in 0..<count {
            let way = angle + Double.random(in: -0.5...0.5) * spread
            let pace = strength * Double.random(in: 0.45...1.2)
            let lift = Double.random(in: -0.45...0.45)
            let axis = simd_normalize(SIMD3<Double>(.random(in: -1...1), .random(in: -1...1), .random(in: -1...1)) + 0.001)
            let shape = shapes.randomElement() ?? .rect
            let scale = 14 * Double.random(in: 0.75...1.25)
            let (width, height): (Double, Double) = switch shape {
            case .strip: (scale * 3.0, scale * 0.38)
            case .square, .circle: (scale * 0.95, scale * 0.95)
            case .quatrefoil: (scale * 1.25, scale * 1.25)
            case .rect: (scale * 1.35, scale * 0.7)
            }
            pieces.append(Piece(
                place: SIMD3(origin.x + .random(in: -3...3), origin.y + .random(in: -3...3), .random(in: -60...60)),
                speed: SIMD3(cos(way) * pace, sin(way) * pace, lift * pace * 0.35),
                turn: simd_quatd(angle: .random(in: 0...(2 * .pi)), axis: axis),
                spin: SIMD3(.random(in: -13...13), .random(in: -13...13), .random(in: -6...6)),
                width: width, height: height, shape: shape,
                colour: Self.colours.randomElement() ?? Palette.fixedPaper, foil: Double.random(in: 0...1) < 0.22,
                drag: .random(in: 0.85...1.15), life: .random(in: 6...Self.longest)))
        }
    }

    /// Moves everything on to `date` and says what to draw.
    func sheets(at date: Date, in size: CGSize) -> [ConfettiSheet] {
        guard !pieces.isEmpty else { last = nil; return [] }
        owed += min(0.05, last.map { date.timeIntervalSince($0) } ?? 1.0 / 60)
        last = date
        // Small fixed steps, so the flutter is the same on a slow frame as on a fast one.
        let tick = 1.0 / 120
        var steps = 0
        while owed >= tick, steps < 8 {
            step(tick)
            owed -= tick
            steps += 1
        }
        if steps == 8 { owed = 0 }
        pieces.removeAll { $0.place.y > size.height + 80 || $0.age >= $0.life }

        // Looked at from in front, with things nearer a little larger.
        let focal = size.height / 2 / tan(35 * Double.pi / 360)
        let middle = SIMD2<Double>(size.width / 2, size.height / 2)
        return pieces.sorted { $0.place.z < $1.place.z }.map { piece in
            // It shrinks away over its last moments.
            var left = min(1, max(0, (piece.life - piece.age) / min(0.8, piece.life * 0.45)))
            if piece.sparkle { left = (0.55 + 0.45 * left) * min(1, piece.age / 0.1) * min(1, (piece.life - piece.age) / 0.2) }
            let across = piece.turn.act(SIMD3(piece.width * left, 0, 0))
            let down = piece.turn.act(SIMD3(0, piece.height * left, 0))
            var normal = piece.turn.act(SIMD3(0, 0, 1))
            let back = normal.z < 0
            if back { normal = -normal }

            func transform(at point: SIMD3<Double>) -> CGAffineTransform {
                let near = focal / max(focal - point.z, 1)
                let centre = middle + (SIMD2(point.x, point.y) - middle) * near
                return CGAffineTransform(a: across.x * near, b: across.y * near, c: down.x * near, d: down.y * near,
                                         tx: centre.x, ty: centre.y)
            }
            let fall = (piece.place.z - Self.page) / Self.light.z
            let shadowAt = SIMD3(piece.place.x - Self.light.x * fall, piece.place.y - Self.light.y * fall, Self.page)

            // How it is lit: 1 is its own colour.
            let facing = max(simd_dot(normal, Self.light), 0)
            var lit = 0.66 + 0.5 * facing
            if piece.foil {
                let bounce = simd_reflect(SIMD3<Double>(0, 0, -1), normal)
                let glint = max(simd_dot(bounce, Self.light), 0)
                lit = 0.6 + 0.55 * pow(glint, 3) + 0.9 * pow(glint, 18)
            }
            if back { lit *= piece.foil ? 0.86 : 0.93 }
            if piece.sparkle { lit = 0.94 + 0.2 * facing + (piece.foil ? 0.5 * pow(facing, 8) : 0) }
            let shade = lit < 1 ? 1 - lit : -min(0.6, (lit - 1) * 0.9)
            return ConfettiSheet(shape: piece.shape, place: transform(at: piece.place), shadow: transform(at: shadowAt),
                                 colour: piece.colour, shade: shade)
        }
    }

    private func step(_ dt: Double) {
        let gravity = 980.0
        // The air pushes hard on a piece's face and hardly at all along it.
        let onFace = 0.16, alongIt = 0.014
        for index in pieces.indices {
            var piece = pieces[index]
            piece.age += dt
            let normal = piece.turn.act(SIMD3(0, 0, 1))
            if piece.sparkle {
                // Slowed evenly by the air, with hardly any weight: out, then a moment's hang.
                piece.speed *= exp(-4.2 * dt)
                piece.speed.y += 70 * dt
                piece.place += piece.speed * dt
                let half = piece.spin * (0.5 * dt)
                piece.turn = simd_normalize(piece.turn + simd_quatd(ix: half.x, iy: half.y, iz: half.z, r: 0) * piece.turn)
                pieces[index] = piece
                continue
            }
            let v = piece.speed
            let into = simd_dot(v, normal)
            let along = v - into * normal
            // Thrown, a piece goes like a ball; the air and its weight take hold over the next second.
            let ramp = min(1, max(0, (piece.age - 0.25) / 0.85))
            let carry = ramp * ramp * (3 - 2 * ramp)
            let drag = piece.drag * (0.012 + 0.988 * carry)
            var push = -onFace * drag * into * abs(into) * normal - alongIt * drag * simd_length(along) * along
            push.y += gravity * (0.12 + 0.88 * carry)
            piece.speed += push * dt
            // The same push turns it, and the air jostles it.
            let twist = simd_cross(normal, v) * (0.0009 * into)
            piece.spin += (twist + SIMD3(.random(in: -3...3), .random(in: -3...3), .random(in: -1.5...1.5))) * dt
            piece.spin *= exp(-dt * 0.9)
            piece.place += piece.speed * dt
            let half = piece.spin * (0.5 * dt)
            piece.turn = simd_normalize(piece.turn + simd_quatd(ix: half.x, iy: half.y, iz: half.z, r: 0) * piece.turn)
            pieces[index] = piece
        }
    }
}
