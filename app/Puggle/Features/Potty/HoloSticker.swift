import CoreMotion
import SwiftUI

/// The finishes a shiny sticker can have, still to choose (Tom, 11 December 2026). The names are the trade's:
///
/// - **holo**: the whole face is foil. Its colours slide as it tilts and a band of glare crosses it.
/// - **reverse**: the foil is the surround; the picture sits on a plain paper plate in the middle.
/// - **cosmos**: foil with a scatter of soft dots and quatrefoils that light up in turn as it tilts.
/// - **glitter**: a speckle of tiny flakes that glint one by one; little rainbow, no glare band.
///
/// Sparkles are the quatrefoil from Puggle's clip, never a plain star. To see all four: "-debugStickerGallery 1".
/// To put one on a new milestone: "-debugSticker holo|reverse|cosmos|glitter".
///
/// The foil is the `stickerFoil` shader (Design/Sticker.metal), after the references Tom sent on 11 December
/// 2026. The first try, drawn with gradients and no shader, is kept: "-debugStickerFoil drawn".
/// A corner peels up as the sticker arrives and smooths down, and peels again under a finger.
enum StickerFinish: String, CaseIterable {
    case holo, reverse, cosmos, glitter

    var title: String {
        switch self {
        case .holo: "Holo"
        case .reverse: "Reverse holo"
        case .cosmos: "Cosmos"
        case .glitter: "Glitter"
        }
    }

    /// Which finish a milestone's sticker has: the ladder Tom chose on 11 December 2026. It goes by the kind
    /// of moment and nothing else, so the same moment always gives the same finish, for every child. Nothing
    /// is by chance, nothing is counted, and no sticker is ever called rare.
    ///
    /// - once-only days (the day they were born, a birthday): **cosmos**
    ///   Tom, 20 December 2026: cosmos is for "an extra special (almost one of a kind) sticker", so never a count.
    /// - small firsts (a food, a tooth, a bath or a swim, a haircut, a night slept through): **glitter**
    /// - every other milestone, and anything a parent types in: **holo**
    /// - a milestone with the child's own picture on the plate: **reverse** (no milestone has a picture yet)
    ///
    /// Everyday stickers on the potty chart stay plain foil (`StickerView`).
    static func milestone(_ title: String, hasPicture: Bool = false) -> StickerFinish {
        let kind = MomentKind(title)
        if kind == .born || kind == .birthday { return .cosmos }
        if hasPicture { return .reverse }
        return switch kind {
        case .food, .tooth, .water, .haircut: .glitter
        case .sleep: title.lowercased().contains("through") ? .glitter : .holo
        default: .holo
        }
    }

    /// The one asked for at launch, if any.
    static var trial: StickerFinish? { StickerFinish(rawValue: UserDefaults.standard.string(forKey: "debugSticker") ?? "") }
}

/// What the sticker is made of, after the materials in the peel sticker Tom pointed to (React Bits): it
/// changes how the edge rolls and what the back looks like. Vinyl unless said: "-debugStickerStock thick|paper".
enum StickerStock: String, CaseIterable {
    /// Thin glossy vinyl: a tight roll, a grey back with a line of sheen.
    case vinyl
    /// Thick vinyl: a wide, slow roll that lifts further off the page.
    case thick
    /// Paper: the tightest roll, a cream back with a grain and no sheen.
    case paper

    var title: String {
        switch self {
        case .vinyl: "Vinyl"
        case .thick: "Thick vinyl"
        case .paper: "Paper"
        }
    }

    /// The roll's radius, as a share of the sticker's width.
    var roll: CGFloat {
        switch self {
        case .vinyl: 0.055
        case .thick: 0.1
        case .paper: 0.035
        }
    }

    var back: Color {
        switch self {
        case .vinyl, .thick: Color(hex: 0xD3D1DB)
        case .paper: Color(hex: 0xEFE6D2)
        }
    }

    var sheen: CGFloat { self == .paper ? 0 : 1 }

    /// How far it comes up off the page when held.
    var lift: CGFloat { self == .thick ? 1.08 : 1.05 }

    /// The one asked for at launch, if any: "-debugStickerStock vinyl|thick|paper".
    static var trial: StickerStock? { StickerStock(rawValue: UserDefaults.standard.string(forKey: "debugStickerStock") ?? "") }

    /// Which material a finish is printed on (Tom, 20 December 2026): cosmos, for the once-only days, is
    /// thick vinyl, so it peels slower and lifts further; the rest are thin vinyl. Paper is not used yet.
    static func stock(for finish: StickerFinish) -> StickerStock { finish == .cosmos ? .thick : .vinyl }
}

/// Where the light is, from how the phone is held: each way from -1 to 1.
@MainActor
final class StickerTilt {
    private let motion = CMMotionManager()
    private var reference: (roll: Double, pitch: Double)?
    private(set) var x = 0.0
    private(set) var y = 0.0
    /// The phone can tell how it is held. The simulator cannot, and the light drifts by itself there.
    private(set) var live = false

    func start() {
        guard motion.isDeviceMotionAvailable, !motion.isDeviceMotionActive else { return }
        motion.deviceMotionUpdateInterval = 1 / 30
        motion.startDeviceMotionUpdates(to: .main) { [weak self] data, _ in
            guard let attitude = data?.attitude else { return }
            let roll = attitude.roll, pitch = attitude.pitch
            MainActor.assumeIsolated {
                guard let self else { return }
                // However it is held when the sticker appears is level.
                let start = self.reference ?? (roll, pitch)
                self.reference = start
                self.x = max(-1, min(1, (roll - start.roll) * 2.2))
                self.y = max(-1, min(1, (pitch - start.pitch) * 2.2))
                self.live = true
            }
        }
    }

    func stop() {
        motion.stopDeviceMotionUpdates()
        reference = nil
        live = false
    }
}

/// A die-cut sticker with a foil face that answers the light. The same white edge, soft shape and shadow as
/// `StickerView`; this one moves. Still with Reduce Motion.
struct HoloSticker: View {
    var shape = "shape-quatrefoil"
    var foil: Foil = .rainbow
    var finish: StickerFinish = .holo
    /// The picture in the middle: an activity icon's name.
    var emblem: String? = "icon-milestone"
    var size: CGFloat = 170
    /// Left out, it goes by the finish.
    var material: StickerStock?
    private var stock: StickerStock { material ?? StickerStock.trial ?? .stock(for: finish) }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var tilt = StickerTilt()
    /// How far, and which way, the edge has been pulled in, in points; and which edge: a direction out from
    /// the middle.
    @State private var pull = CGSize.zero
    @State private var edge = CGPoint(x: 0.72, y: -0.69)
    @State private var held = false
    /// Where the finger is while it is held, each way from -1 to 1 across the sticker.
    @State private var finger = CGPoint.zero
    /// Picked up by its middle (Tom, 20 December 2026): how far it has been carried, and how far it swings
    /// behind the finger, in degrees. A touch near the edge peels instead.
    @State private var carried = CGSize.zero
    @State private var swing = 0.0
    @State private var carrying = false

    /// The first try at the foil, without the shader.
    private static var drawn: Bool { UserDefaults.standard.string(forKey: "debugStickerFoil") == "drawn" }

    private var mask: some View { Image(shape).resizable().scaledToFit() }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduceMotion)) { timeline in
            face(light(at: timeline.date.timeIntervalSinceReferenceDate))
        }
        .frame(width: size, height: size)
        .modifier(StickerPeel(pull: pull, edge: edge, size: size, stock: stock))
        // Held, it comes up off the page a little.
        .shadow(color: .black.opacity(held ? 0.2 : 0.22), radius: size * (held ? 0.09 : 0.05), y: size * (held ? 0.07 : 0.035))
        .scaleEffect(held ? stock.lift : 1)
        // It hangs from the finger, so it swings from above its middle.
        .rotationEffect(.degrees(swing), anchor: UnitPoint(x: 0.5, y: 0.2))
        .offset(carried)
        .animation(.spring(response: 0.35, dampingFraction: 0.6), value: held)
        .contentShape(Circle())
        .gesture(DragGesture(minimumDistance: 0)
            .onChanged { touch in
                if !held {
                    held = true
                    // The edge nearest the finger lifts. A touch in the middle picks the whole sticker up.
                    let x = touch.startLocation.x - size / 2, y = touch.startLocation.y - size / 2
                    let length = hypot(x, y)
                    carrying = length < size * 0.24
                    if length > size * 0.1 { edge = CGPoint(x: x / length, y: y / length) }
                }
                finger = CGPoint(x: (touch.location.x - size / 2) / (size / 2), y: (touch.location.y - size / 2) / (size / 2))
                if carrying {
                    carried = touch.translation
                    // It trails behind the finger: moved right, its foot swings left.
                    let lean = max(-22, min(22, Double(touch.velocity.width) / 55))
                    withAnimation(.interactiveSpring(response: 0.3, dampingFraction: 0.6)) { swing = lean }
                    return
                }
                // It starts a little way up, and then the edge follows the finger.
                var x = -edge.x * size * 0.27 + touch.translation.width * 0.6
                var y = -edge.y * size * 0.27 + touch.translation.height * 0.6
                // Only inwards, and not past the middle.
                let inward = -(x * edge.x + y * edge.y)
                if inward < size * 0.08 {
                    x -= edge.x * (size * 0.08 - inward)
                    y -= edge.y * (size * 0.08 - inward)
                }
                let length = hypot(x, y), most = size * 0.6
                if length > most { x *= most / length; y *= most / length }
                withAnimation(.interactiveSpring(response: 0.28, dampingFraction: 0.72)) { pull = CGSize(width: x, height: y) }
            }
            .onEnded { touch in
                held = false
                withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) { pull = .zero }
                guard carrying else { return }
                carrying = false
                if reduceMotion {
                    withAnimation(.easeOut(duration: 0.2)) { carried = .zero; swing = 0 }
                    return
                }
                // Thrown, it carries on the way it was going for a moment, then springs back to its place.
                var onX = (touch.predictedEndTranslation.width - touch.translation.width) * 0.45
                var onY = (touch.predictedEndTranslation.height - touch.translation.height) * 0.45
                let far = hypot(onX, onY), most = size * 0.7
                if far > most { onX *= most / far; onY *= most / far }
                let flung = far > size * 0.12
                if flung {
                    withAnimation(.easeOut(duration: 0.2)) {
                        carried = CGSize(width: touch.translation.width + onX, height: touch.translation.height + onY)
                        swing = max(-28, min(28, Double(onX) / 6))
                    }
                }
                withAnimation(.spring(response: 0.55, dampingFraction: 0.55).delay(flung ? 0.2 : 0)) { carried = .zero }
                withAnimation(.spring(response: 0.5, dampingFraction: 0.32).delay(flung ? 0.2 : 0)) { swing = 0 }
            })
        .accessibilityHidden(true)
        .onAppear {
            guard !reduceMotion else { return }
            tilt.start()
            // It lands with a corner up, and the corner is smoothed down.
            pull = CGSize(width: -edge.x * size * 0.36, height: -edge.y * size * 0.36)
            withAnimation(.spring(response: 0.6, dampingFraction: 0.8).delay(0.45)) { pull = .zero }
        }
        .onDisappear { tilt.stop() }
    }

    /// Where the light is. It follows the tilt on a phone, and a slow drift where there is none (the
    /// simulator). On top of either, the foil answers the hand: the light goes to the finger while the
    /// sticker is held, and shifts as the edge is peeled back, since foil that bends catches the light
    /// differently. Fixed with Reduce Motion, apart from the hand.
    private func light(at time: Double) -> CGPoint {
        var x = 0.3, y = -0.25
        if !reduceMotion {
            if tilt.live { x = tilt.x; y = tilt.y } else { x = sin(time * 0.9) * 0.9; y = cos(time * 0.65) * 0.7 }
        }
        if held {
            x = x * 0.35 + finger.x
            y = y * 0.35 + finger.y
        }
        x += pull.width / size * 1.6
        y += pull.height / size * 1.6
        // Carried about, it passes under the light.
        x -= carried.width / size * 0.9
        y -= carried.height / size * 0.9
        return CGPoint(x: max(-1.4, min(1.4, x)), y: max(-1.4, min(1.4, y)))
    }

    private func face(_ light: CGPoint) -> some View {
        ZStack {
            // The die-cut edge, the same width all the way round.
            Image(StickerStyle.edge(of: shape)).resizable().scaledToFit().foregroundStyle(.white)
            ZStack {
                if Self.drawn {
                    foilBase(light)
                    switch finish {
                    case .holo, .reverse:
                        pressedPattern
                        glare(light)
                    case .cosmos:
                        specks(light, count: 44, glitter: false)
                        glare(light).opacity(0.5)
                    case .glitter:
                        specks(light, count: 420, glitter: true)
                    }
                } else {
                    film(light)
                    if finish == .holo || finish == .reverse { pressedPattern.opacity(0.55) }
                }
                // The top of the sticker is always a little lit.
                LinearGradient(colors: [.white.opacity(0.2), .white.opacity(0)], startPoint: .top, endPoint: .center)
            }
            .mask(mask)
            .scaleEffect(0.86)
            if finish == .reverse {
                // The picture's own plate: plain paper, not foil.
                Circle().fill(Palette.fixedPaper)
                    .overlay(Circle().strokeBorder(Palette.fixedInk.opacity(0.14), lineWidth: 1))
                    .frame(width: size * 0.4, height: size * 0.4)
            }
            if let emblem {
                let side = size * (finish == .reverse ? 0.3 : 0.46)
                // On the plate it stays in the middle of the plate.
                let middle = finish == .reverse ? .zero : StickerStyle.middle(of: shape)
                StickerEmblem(name: emblem, side: side)
                    .offset(x: middle.width * size, y: middle.height * size)
            }
        }
    }

    /// The foil from the shader: the sticker's own pastel colours go in, and come out as film with bands of
    /// rainbow and flakes that flash as the light moves.
    private func film(_ light: CGPoint) -> some View {
        let code: Float = switch finish {
        case .holo, .reverse: 0
        case .cosmos: 1
        case .glitter: 2
        }
        return LinearGradient(colors: foil.colours + [foil.colours[0]], startPoint: .topLeading, endPoint: .bottomTrailing)
            .colorEffect(ShaderLibrary.stickerFoil(.float2(size, size), .float2(light.x, light.y), .float(code)))
    }

    /// The colours light splits into on foil: stronger than the pastel foils, and laid over them.
    private static let spectrum: [Color] = [0xFF8FB1, 0xFFC46B, 0xF6F08A, 0x8DE8B0, 0x7CC8FF, 0xB49CFF, 0xFF8FB1].map { Color(hex: $0) }

    /// The foil: its own pastel colours sliding one way, a rainbow turning under them, and bands of the
    /// spectrum that run across as the light moves.
    private func foilBase(_ light: CGPoint) -> some View {
        let slide = finish == .glitter ? 0.12 : 0.45
        let colours = foil.colours + [foil.colours[0]]
        // The bands run corner to corner and travel a full colour or two across the tilt.
        let run = light.x * 0.9 + light.y * 0.5
        return ZStack {
            LinearGradient(colors: colours,
                           startPoint: UnitPoint(x: light.x * slide, y: light.y * slide),
                           endPoint: UnitPoint(x: 1 + light.x * slide, y: 1 + light.y * slide))
            if finish != .glitter {
                AngularGradient(colors: Self.spectrum,
                                center: UnitPoint(x: 0.5 + light.x * 0.35, y: 0.5 + light.y * 0.35),
                                angle: .degrees(light.x * 140 + light.y * 60))
                    .opacity(finish == .cosmos ? 0.35 : 0.3)
                LinearGradient(colors: Self.spectrum + Self.spectrum.dropFirst(),
                               startPoint: UnitPoint(x: -1 + run, y: -0.6 + run * 0.6),
                               endPoint: UnitPoint(x: 1 + run, y: 0.6 + run * 0.6))
                    .blendMode(.overlay)
                    .opacity(0.8)
            }
            if finish == .cosmos {
                // Cosmos foil is deeper, so its lights have something to shine against.
                Color(hex: 0x4E4A9A).opacity(0.38)
            }
        }
    }

    /// The repeat pressed into printed foil: quatrefoils, as on the potty chart's stickers.
    private var pressedPattern: some View {
        VStack(spacing: size * 0.03) {
            ForEach(0..<6, id: \.self) { row in
                HStack(spacing: size * 0.03) {
                    ForEach(0..<6, id: \.self) { _ in
                        Quatrefoil().fill(.white.opacity(0.22)).frame(width: size * 0.15, height: size * 0.15)
                    }
                }
                .offset(x: row.isMultiple(of: 2) ? 0 : size * 0.09)
            }
        }
        .rotationEffect(.degrees(-20))
    }

    /// A band of glare that crosses the face as the light moves.
    private func glare(_ light: CGPoint) -> some View {
        let at = 0.5 + light.x * 0.48
        return LinearGradient(stops: [
            .init(color: .white.opacity(0), location: max(0, at - 0.2)),
            .init(color: .white.opacity(0.55), location: min(1, max(0, at))),
            .init(color: .white.opacity(0), location: min(1, at + 0.2)),
        ], startPoint: UnitPoint(x: 0, y: 0.2 + light.y * 0.2), endPoint: UnitPoint(x: 1, y: 0.8 - light.y * 0.2))
    }

    /// Lights in the foil that come up one by one as it turns. Each has its own place and its own angle at
    /// which it catches the light, worked out from its number, so nothing is stored between frames.
    private func specks(_ light: CGPoint, count: Int, glitter: Bool) -> some View {
        Canvas { canvas, area in
            let palette = foil.colours
            for index in 0..<count {
                func part(_ salt: Double) -> Double {
                    let value = sin(Double(index) * 12.9898 + salt * 78.233) * 43758.5453
                    return value - floor(value)
                }
                let x = part(1) * area.width, y = part(2) * area.height
                // How nearly this one faces the light just now.
                let facing = 0.5 + 0.5 * cos(part(3) * 2 * .pi + light.x * 4.2 + light.y * 3.1)
                let glow = pow(facing, glitter ? 9 : 4)
                if glitter {
                    let side = 1.2 + part(4) * 2.0
                    let rect = CGRect(x: x - side / 2, y: y - side / 2, width: side, height: side)
                    let lit = index.isMultiple(of: 3) ? Color.white : palette[index % palette.count]
                    // Unlit flakes are still there: a faint grain.
                    canvas.fill(Path(roundedRect: rect, cornerRadius: side * 0.3), with: .color(.white.opacity(0.16)))
                    canvas.fill(Path(roundedRect: rect.insetBy(dx: -glow, dy: -glow), cornerRadius: side * 0.3),
                                with: .color(lit.opacity(glow)))
                } else {
                    let big = index.isMultiple(of: 3)
                    let side = big ? area.width * (0.07 + part(4) * 0.06) : area.width * (0.018 + part(4) * 0.03)
                    let rect = CGRect(x: x - side / 2, y: y - side / 2, width: side, height: side)
                    let path = big ? Quatrefoil().path(in: rect) : Path(ellipseIn: rect)
                    canvas.fill(path, with: .color(.white.opacity(0.12 + 0.88 * glow)))
                }
            }
        }
    }
}

/// The sticker's edge peeled back and rolled over, showing its plain back: `stickerPeel` in Design/Sticker.metal.
private struct StickerPeel: ViewModifier, Animatable {
    /// How far, and which way, the edge has been pulled in.
    var pull: CGSize
    /// Which edge: a direction out from the middle.
    var edge: CGPoint
    var size: CGFloat
    var stock = StickerStock.vinyl

    nonisolated var animatableData: CGSize.AnimatableData {
        get { pull.animatableData }
        set { pull.animatableData = newValue }
    }

    func body(content: Content) -> some View {
        // Room round the sticker, so the rolled edge and its shadow are not cut off.
        let room = size * 0.3
        let whole = size + room * 2
        // The shape stops a little short of its frame.
        let corner = CGPoint(x: whole / 2 + edge.x * size * 0.47, y: whole / 2 + edge.y * size * 0.47)
        // A spring can carry the pull past flat and out the other side; the edge only ever comes inwards.
        let inward = -(pull.width * edge.x + pull.height * edge.y)
        return content
            .padding(room)
            // One picture, so the edge, the foil and the mark peel together and not each by itself.
            .compositingGroup()
            .layerEffect(ShaderLibrary.stickerPeel(.float2(whole, whole), .float2(corner),
                                                   .float2(pull.width, pull.height), .float(size * stock.roll),
                                                   .color(stock.back), .float(stock.sheen)),
                         maxSampleOffset: CGSize(width: whole, height: whole),
                         isEnabled: inward > 0.5)
            .padding(-room)
    }
}

/// All four finishes side by side on a child's colour, for choosing: "-debugStickerGallery 1".
struct StickerFinishGallery: View {
    var colour = Palette.childColour(0)

    static var showing: Bool { UserDefaults.standard.bool(forKey: "debugStickerGallery") }

    var body: some View {
        ZStack {
            colour.ignoresSafeArea()
            Grid(horizontalSpacing: 22, verticalSpacing: 30) {
                GridRow { cell(.holo); cell(.reverse) }
                GridRow { cell(.cosmos); cell(.glitter) }
            }
        }
    }

    private func cell(_ finish: StickerFinish) -> some View {
        VStack(spacing: 12) {
            HoloSticker(finish: finish, size: 158)
            Text(finish.title).font(.headline).foregroundStyle(Palette.fixedInk)
        }
    }
}
