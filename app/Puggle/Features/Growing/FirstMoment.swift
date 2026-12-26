import SwiftUI

/// A first that waits for a tap. Chosen by Tom on 11 December 2026 in place of the yellow hooray, from three
/// things he liked elsewhere:
///
/// 1. **It waits.** A new milestone arrives as a present and stays, leaning a little now and then, until it
///    is tapped. Then it opens. Nothing is on a timer: ask, then wait.
/// 2. **A colour wipe.** The moment grows in as a circle of the child's own colour.
/// 3. **Drifting depth.** A few slow, soft shapes behind the thing, the larger ones out of focus.
///
/// No counts, points or praise: it is glad about the thing that happened, and names it.
///
/// Switches: "-debugFirst show" opens it over Today for the first child; "-debugFirst hooray" brings back the
/// yellow hooray; "-debugDrift 1" puts the drifting shapes in the sky on Today and behind the drawings in the
/// first-time cards (still a trial); "-debugParcel flat" brings back the first drawing of the parcel;
/// "-debugRibbon ink|red|contrast" tries another ribbon colour and "-debugFirstColour 0...7" a child colour.
struct FirstMoment: View {
    let name: String
    let title: String
    let colour: Color
    /// Where the wipe grows from, as a share of the screen.
    var from: UnitPoint = UnitPoint(x: 0.5, y: 0.9)
    /// When it happened and how old they were: "11 December 2026, at 2½ years".
    var when: String? = nil
    let onDone: () -> Void

    /// How the opened moment is laid out. "page" is the one in use (Tom, 11 December 2026): a sheet of paper
    /// comes up from the foot holding the child, the heading, when it happened and Continue, and the stamp
    /// sits in the colour above it. The others are kept behind "-debugFirstLayout": "plain" (as first built:
    /// the words in the middle, Continue alone at the foot) and "lines" (lifted a little, with when it
    /// happened under the name).
    private enum Layout: String { case plain, lines, page }
    private var layout: Layout { Layout(rawValue: UserDefaults.standard.string(forKey: "debugFirstLayout") ?? "") ?? .page }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.puggleNight) private var night
    /// The colour has covered the screen.
    @State private var covered = false
    /// The parcel has arrived and is waiting.
    @State private var arrived = false
    @State private var opened = false
    /// Its wobble while it waits: -1, 0 or 1.
    @State private var lean: Double = 0
    /// The finger is on it.
    @State private var pressed = false
    /// How tall the sheet of paper is, so the stamp can sit in the middle of what is left.
    @State private var pageHeight: CGFloat = 250
    /// The border of colour left round the paper.
    private let edge: CGFloat = 8

    var body: some View {
        GeometryReader { area in
            let reach = hypot(area.size.width, area.size.height) * 2.2
            ZStack {
                // The wipe: a circle of the child's colour from where the finger was.
                Circle().fill(colour)
                    .frame(width: covered ? reach : 0, height: covered ? reach : 0)
                    .position(x: area.size.width * from.x, y: area.size.height * from.y)
                    .ignoresSafeArea()
                DriftField(tint: .white, count: 14)
                    .opacity(covered ? 1 : 0)
                    .ignoresSafeArea()
                if PaperConfetti<Bool>.chosen {
                    PaperConfetti(trigger: opened, from: UnitPoint(x: 0.5, y: 0.42))
                        .ignoresSafeArea()
                } else {
                    ParticleBurst(kind: .milestone, trigger: opened, from: UnitPoint(x: 0.5, y: 0.42))
                        .ignoresSafeArea()
                }
                VStack(spacing: 14) {
                    ZStack {
                        if opened, UserDefaults.standard.string(forKey: "debugSticker") != "paper" {
                            // The app's own die-cut sticker. Its foil goes by the kind of moment.
                            let style = StickerStyle.milestone(title)
                            HoloSticker(shape: style.shape, foil: style.foil ?? .rainbow,
                                        finish: StickerFinish.trial ?? .milestone(title), emblem: style.emblem, size: 236)
                                .transition(.scale(scale: 0.4).combined(with: .opacity))
                        } else if opened {
                            // The round paper stamp that came before the sticker, kept: "-debugSticker paper".
                            ActivityIcon(.milestone, size: 76)
                                .frame(width: 150, height: 150)
                                .background(Palette.fixedPaper, in: Circle())
                                .overlay(Circle().strokeBorder(Palette.fixedInk.opacity(0.85), style: StrokeStyle(lineWidth: 3, dash: [2, 7], dashPhase: 0)).padding(9))
                                .shadow(color: .black.opacity(0.12), radius: 14, y: 6)
                                .transition(.scale(scale: 0.4).combined(with: .opacity))
                        }
                        if GiftBox.flat {
                            if !opened {
                                Parcel()
                                    .frame(width: 150, height: 150)
                                    .rotationEffect(.degrees(lean * 4), anchor: .bottom)
                                    .offset(y: lean == 0 ? 0 : -3)
                                    .scaleEffect(pressed ? 0.94 : 1)
                                    .transition(.scale(scale: 1.25).combined(with: .opacity))
                            }
                        } else {
                            // The present stays in the picture so its lid can lift away as it opens.
                            GiftBox(colour: colour, open: opened, peek: lean != 0)
                                .frame(width: 150, height: 150)
                                .rotationEffect(.degrees(lean * 4), anchor: .bottom)
                                .scaleEffect(pressed ? 0.94 : 1, anchor: .bottom)
                                .zIndex(-1)
                        }
                    }
                    .frame(height: 170)
                    .scaleEffect(arrived ? 1 : 0.5)
                    .opacity(arrived ? 1 : 0)
                    if opened {
                        if layout != .page {
                            words(size: 48)
                                .transition(.opacity.combined(with: .offset(y: 10)))
                        }
                    } else {
                        Text("Tap to open")
                            .font(.headline)
                            // On the night look's dark ground, dark ink did not show (found 20 December 2026).
                            .foregroundStyle(night ? Palette.fixedPaper : Palette.fixedInk)
                            .opacity(arrived ? 0.8 : 0)
                    }
                }
                .foregroundStyle(Palette.fixedInk)
                .padding(24)
                // Opened, the stamp moves up: a little for "lines", into the colour above the paper for "page".
                .padding(.bottom, !opened ? 0 : layout == .page ? pageHeight : layout == .lines ? area.size.height * 0.1 : 0)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                if opened, layout == .page {
                    // A sheet of paper from the foot: the words, a torn line, and the way on.
                    VStack(spacing: 18) {
                        words(size: 40)
                            .foregroundStyle(Palette.fixedInk)
                            .frame(maxWidth: .infinity)
                        Line().stroke(Palette.fixedInk.opacity(0.25), style: StrokeStyle(lineWidth: 1.5, dash: [3, 6]))
                            .frame(height: 1.5)
                        continueButton
                    }
                    .padding(.horizontal, 24 + edge)
                    .padding(.top, 26)
                    .padding(.bottom, area.safeAreaInsets.bottom > 0 ? 6 : 18)
                    .onGeometryChange(for: CGFloat.self, of: { $0.size.height }) { pageHeight = $0 }
                    // The paper keeps a narrow border of the colour all round, and fills what the phone
                    // allows: it runs down past the home bar, and its lower corners follow the screen's
                    // (Tom, 11 December 2026).
                    .background {
                        let round = area.safeAreaInsets.bottom > 0
                        UnevenRoundedRectangle(topLeadingRadius: 36, bottomLeadingRadius: round ? 54 : 30,
                                               bottomTrailingRadius: round ? 54 : 30, topTrailingRadius: 36, style: .continuous)
                            .fill(Palette.fixedPaper)
                            .shadow(color: .black.opacity(0.12), radius: 18, y: 4)
                            .padding(.horizontal, edge)
                            .padding(.bottom, edge)
                            .ignoresSafeArea(edges: .bottom)
                    }
                    .frame(maxHeight: .infinity, alignment: .bottom)
                    .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
                } else if opened {
                    continueButton
                        .padding(.horizontal, 24)
                        .padding(.bottom, 20)
                        .frame(maxHeight: .infinity, alignment: .bottom)
                        .transition(.opacity)
                }
            }
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0)
                .onChanged { _ in if !opened, arrived { pressed = true } }
                .onEnded { _ in
                    pressed = false
                    guard arrived, !opened else { return }
                    open()
                })
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(opened ? "\(title). \(name)" : "A first for \(name), wrapped")
        .accessibilityHint(opened ? "" : "Opens it")
        .accessibilityAddTraits(opened ? [] : .isButton)
        .accessibilityAction { if opened { onDone() } else { open() } }
        .task {
            if reduceMotion {
                covered = true; arrived = true
                return
            }
            withAnimation(.easeInOut(duration: 0.55)) { covered = true }
            try? await Task.sleep(for: .seconds(0.35))
            Haptics.tap()
            withAnimation(.spring(duration: 0.55, bounce: 0.4)) { arrived = true }
            // It waits for as long as it takes: a small lean one way, then the other, then a rest.
            while !Task.isCancelled, !opened {
                try? await Task.sleep(for: .seconds(1.6))
                guard !opened else { return }
                for side in [1.0, -1.0, 0.0] {
                    withAnimation(.spring(duration: 0.28, bounce: 0.5)) { lean = side }
                    try? await Task.sleep(for: .seconds(0.22))
                }
            }
        }
    }

    /// The thing itself is the heading (Tom, 11 December 2026). On the paper, whose it is goes above it with
    /// their avatar, and when it happened below; elsewhere the name goes below.
    private func words(size: CGFloat) -> some View {
        VStack(spacing: layout == .page ? 12 : 6) {
            if layout == .page {
                HStack(spacing: 8) {
                    Circle().fill(colour)
                        .frame(width: 30, height: 30)
                        .overlay(Text(String(name.prefix(1))).font(.system(size: 13, weight: .bold, design: .rounded))
                            // The child's colour is dark at night, so the letter is light there.
                            .foregroundStyle(night ? Palette.fixedPaper : Palette.fixedInk))
                    Text(name).font(.headline)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(name)
            }
            Text(title).displayFont(size)
                .multilineTextAlignment(.center)
                .lineLimit(3)
                .minimumScaleFactor(0.6)
            if layout != .page {
                Text(name)
                    .font(.title3.weight(.semibold))
                    .multilineTextAlignment(.center)
            }
            if layout != .plain, let when {
                Text(when)
                    .font(.subheadline)
                    .opacity(0.7)
                    .multilineTextAlignment(.center)
            }
        }
    }

    private var continueButton: some View {
        Button(action: onDone) {
            Text("Continue")
                .font(.headline)
                .foregroundStyle(Palette.fixedPaper)
                .frame(maxWidth: .infinity, minHeight: 52)
                .background(Palette.fixedInk, in: Capsule())
        }
        .buttonStyle(PressStyle(scale: 0.97))
    }

    private func open() {
        Haptics.celebrate()
        withAnimation(reduceMotion ? .easeInOut(duration: 0.2) : .spring(duration: 0.6, bounce: 0.35)) { opened = true }
    }
}

/// A present: a box of spotted paper, a lid that sits a little wider, a ribbon down the front and a bow.
/// The lid hops when the box leans, as if something inside wants out, and lifts away when it opens.
private struct GiftBox: View {
    let colour: Color
    var open = false
    /// The lid is up a crack.
    var peek = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// The first drawing, kept: "-debugParcel flat".
    static var flat: Bool { UserDefaults.standard.string(forKey: "debugParcel") == "flat" }

    /// The ribbon is a deep shade of the child's own colour (Tom, 11 December 2026). The others are kept:
    /// "-debugRibbon ink" (the first, dark brown), "red", "contrast" (the colour across the wheel), or "warm".
    private var ribbon: Color {
        switch UserDefaults.standard.string(forKey: "debugRibbon") {
        case "ink": Palette.fixedInk
        case "red": Palette.waratahFill
        case "contrast": colour.shifted(hue: 0.5, saturation: 2.2, add: 0.2, brightness: 0.72)
        // A try for the Sun ground, whose deep shade comes out olive: warmer and lighter, toward amber.
        case "warm": colour.shifted(hue: -0.04, saturation: 2.6, add: 0.2, brightness: 0.8)
        // On a yellow ground (Sun) the deep shade comes out olive, so there it is taken warmer and lighter,
        // toward amber (Tom, 20 December 2026). The olive is kept: "-debugRibbon child".
        case "child": colour.shifted(hue: 0, saturation: 2.2, add: 0.2, brightness: 0.6)
        default:
            colour.isYellow ? colour.shifted(hue: -0.04, saturation: 2.6, add: 0.2, brightness: 0.8)
                            : colour.shifted(hue: 0, saturation: 2.2, add: 0.2, brightness: 0.6)
        }
    }

    private let boxShape = UnevenRoundedRectangle(topLeadingRadius: 4, bottomLeadingRadius: 18, bottomTrailingRadius: 18, topTrailingRadius: 4, style: .continuous)

    /// A length of ribbon, lit along its left edge and shaded along its right.
    private var band: some View {
        ribbon
            .overlay(alignment: .leading) { Color.white.opacity(0.24).frame(width: 4) }
            .overlay(alignment: .trailing) { Color.black.opacity(0.2).frame(width: 6) }
            .frame(width: 24)
    }

    /// The light comes from the upper left: the right-hand side falls away.
    private var sideShade: some View {
        LinearGradient(stops: [.init(color: .clear, location: 0.5), .init(color: Palette.fixedInk.opacity(0.13), location: 1)],
                       startPoint: .leading, endPoint: .trailing)
    }

    /// The loops as first drawn, with a dark patch for the far side and no hole: "-debugBow solid".
    private static var solidLoops: Bool { UserDefaults.standard.string(forKey: "debugBow") == "solid" }

    private func loop(flipped: Bool) -> some View {
        ZStack(alignment: .topLeading) {
            BowLoop().fill(ribbon).frame(width: 50, height: 36)
            if Self.solidLoops {
                // The far side of the loop, seen through it.
                BowLoop().fill(ribbon).overlay(BowLoop().fill(.black.opacity(0.38)))
                    .frame(width: 26, height: 18).offset(x: 11, y: 9)
            } else {
                // A loop is a band of ribbon curled round, so the eye goes through it (Tom, 20 December
                // 2026): the inside of the band shows, darker, along the top, where it curls away, and
                // under that is a hole to whatever is behind.
                BowLoop().fill(ribbon).overlay(BowLoop().fill(.black.opacity(0.42)))
                    .frame(width: 30, height: 21).offset(x: 9.5, y: 7)
                BowLoop().fill(.black)
                    .frame(width: 25, height: 14.5).offset(x: 12.5, y: 12.5)
                    .blendMode(.destinationOut)
            }
            // Light along the top of the loop.
            BowLoop().trim(from: 0.14, to: 0.36)
                .stroke(.white.opacity(0.34), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                .frame(width: 40, height: 27).offset(x: 6, y: 4.5)
        }
        .frame(width: 50, height: 36)
        .compositingGroup()
        .scaleEffect(x: flipped ? -1 : 1)
    }

    var body: some View {
        let moving = !reduceMotion
        ZStack(alignment: .top) {
            // Its shadow on the ground.
            Ellipse().fill(.black.opacity(0.2))
                .frame(width: 124, height: 14).blur(radius: 7)
                .offset(y: 144)
                .opacity(open ? 0 : 1)
            // The box.
            ZStack {
                boxShape.fill(Palette.fixedPaper)
                Spots().fill(colour.opacity(0.85))
                sideShade
                band
                // The lid's shadow on the box.
                LinearGradient(colors: [Palette.fixedInk.opacity(0.26), .clear], startPoint: .top, endPoint: .bottom)
                    .frame(height: 14)
                    .frame(maxHeight: .infinity, alignment: .top)
                // The box turns under at its foot.
                LinearGradient(colors: [.clear, Palette.fixedInk.opacity(0.1)], startPoint: .top, endPoint: .bottom)
                    .frame(height: 16)
                    .frame(maxHeight: .infinity, alignment: .bottom)
            }
            .clipShape(boxShape)
            .frame(width: 128, height: 88)
            .shadow(color: .black.opacity(0.1), radius: 10, y: 6)
            .offset(y: 62)
            .offset(y: open && moving ? 36 : 0)
            .scaleEffect(open ? 0.9 : 1, anchor: .bottom)
            .opacity(open ? 0 : 1)

            // The lid and its bow.
            ZStack(alignment: .top) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Palette.fixedPaper)
                    sideShade
                    // Its top catches the light, and its lip turns under.
                    Color.white.opacity(0.55).frame(height: 7).frame(maxHeight: .infinity, alignment: .top)
                    band
                    Palette.fixedInk.opacity(0.1).frame(height: 5).frame(maxHeight: .infinity, alignment: .bottom)
                }
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .frame(width: 150, height: 30)
                .offset(y: 36)
                Group {
                    // The tails, lying on the lid, a little in the bow's shade.
                    BowTail().fill(ribbon).overlay(BowTail().fill(.black.opacity(0.16)))
                        .frame(width: 30, height: 30).offset(x: -20, y: 30)
                    BowTail().fill(ribbon).overlay(BowTail().fill(.black.opacity(0.16)))
                        .frame(width: 30, height: 30).scaleEffect(x: -1).offset(x: 20, y: 30)
                    loop(flipped: false).offset(x: -27, y: 2)
                    loop(flipped: true).offset(x: 27, y: 2)
                    RoundedRectangle(cornerRadius: 6, style: .continuous).fill(ribbon)
                        .overlay(alignment: .topLeading) {
                            RoundedRectangle(cornerRadius: 3, style: .continuous).fill(.white.opacity(0.3))
                                .frame(width: 5, height: 10).padding(4)
                        }
                        .frame(width: 20, height: 22).offset(y: 18)
                }
                .compositingGroup()
                .shadow(color: .black.opacity(0.22), radius: 2.5, y: 3)
            }
            .frame(width: 150)
            .offset(y: peek && !open && moving ? -5 : 0)
            .rotationEffect(.degrees(open && moving ? -24 : (peek && moving ? -2 : 0)))
            .offset(x: open && moving ? -30 : 0, y: open && moving ? -150 : 0)
            .opacity(open ? 0 : 1)
        }
        .frame(width: 150, height: 150, alignment: .top)
        .animation(.spring(duration: 0.28, bounce: 0.5), value: peek)
        .allowsHitTesting(false)
    }
}

private extension Color {
    /// The same colour moved round the wheel and made deeper, for a ribbon against a soft field.
    /// A yellow: of the eight child colours, only Sun.
    var isYellow: Bool {
        var h: CGFloat = 0, s: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        UIColor(self).resolvedColor(with: UITraitCollection(userInterfaceStyle: .light)).getHue(&h, saturation: &s, brightness: &b, alpha: &a)
        return h > 0.12 && h < 0.19
    }

    func shifted(hue turn: Double, saturation times: Double, add: Double, brightness: Double) -> Color {
        var h: CGFloat = 0, s: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        UIColor(self).resolvedColor(with: UITraitCollection(userInterfaceStyle: .light)).getHue(&h, saturation: &s, brightness: &b, alpha: &a)
        let hue = (Double(h) + turn).truncatingRemainder(dividingBy: 1)
        return Color(hue: hue, saturation: min(0.62, Double(s) * times + add), brightness: brightness)
    }
}

/// A level line across the middle.
private struct Line: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        return path
    }
}

/// One loop of a bow, its knot at the right-hand end. Flip it for the other side.
private struct BowLoop: Shape {
    func path(in rect: CGRect) -> Path {
        func at(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: rect.minX + rect.width * x, y: rect.minY + rect.height * y) }
        var path = Path()
        path.move(to: at(1, 0.72))
        path.addCurve(to: at(0.04, 0.3), control1: at(0.72, -0.2), control2: at(0.1, -0.22))
        path.addCurve(to: at(1, 0.72), control1: at(-0.04, 0.9), control2: at(0.5, 1.12))
        path.closeSubpath()
        return path
    }
}

/// One tail of a bow, falling away from the knot at its top right, with a notch cut in its end.
private struct BowTail: Shape {
    func path(in rect: CGRect) -> Path {
        func at(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: rect.minX + rect.width * x, y: rect.minY + rect.height * y) }
        var path = Path()
        path.move(to: at(1, 0))
        path.addLine(to: at(0.62, 0.05))
        path.addLine(to: at(0, 0.78))
        path.addLine(to: at(0.3, 0.74))
        path.addLine(to: at(0.34, 1))
        path.addLine(to: at(1, 0.3))
        path.closeSubpath()
        return path
    }
}

/// The paper's spots: a few rows, every other one set across by half.
private struct Spots: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let gap = 22.0, size = 7.0
        var row = 0
        var y = rect.minY + 20
        while y < rect.maxY - size {
            var x = rect.minX + (row.isMultiple(of: 2) ? 12 : 12 + gap / 2)
            while x < rect.maxX + size {
                path.addEllipse(in: CGRect(x: x - size / 2, y: y - size / 2, width: size, height: size))
                x += gap
            }
            y += gap * 0.8
            row += 1
        }
        return path
    }
}

/// The first drawing of the parcel, kept ("-debugParcel flat"): paper, a ribbon both ways, and a quatrefoil
/// where they cross.
private struct Parcel: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 30, style: .continuous).fill(Palette.fixedPaper)
            Rectangle().fill(Palette.fixedInk.opacity(0.85)).frame(width: 18)
            Rectangle().fill(Palette.fixedInk.opacity(0.85)).frame(height: 18)
            Quatrefoil().fill(Palette.fixedPaper).frame(width: 54, height: 54)
            Quatrefoil().stroke(Palette.fixedInk.opacity(0.85), lineWidth: 4).frame(width: 54, height: 54)
        }
        .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
        .shadow(color: .black.opacity(0.14), radius: 14, y: 8)
    }
}

/// A few slow, soft shapes drifting upwards, the larger ones out of focus, to give a flat colour some depth.
/// Each one's place is worked out from the time, so nothing is stored between frames. Still with Reduce Motion.
struct DriftField: View {
    var tint: Color = .white
    var count = 10
    /// How strong the shapes are at most.
    var strength = 0.22
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduceMotion)) { timeline in
            Canvas { canvas, size in
                let t = reduceMotion ? 0 : timeline.date.timeIntervalSinceReferenceDate
                for index in 0..<count {
                    // The same few numbers for each shape every frame.
                    func part(_ salt: Double) -> Double {
                        let value = sin(Double(index) * 12.9898 + salt * 78.233) * 43758.5453
                        return value - floor(value)
                    }
                    let side = 14 + part(1) * part(1) * min(size.width, size.height) * 0.42
                    let speed = 5 + part(2) * 9
                    let span = size.height + side * 2
                    let y = span - (part(3) * span + t * speed).truncatingRemainder(dividingBy: span) - side
                    let x = part(4) * size.width + sin(t * (0.12 + part(5) * 0.2) + part(6) * 6) * 16
                    let rect = CGRect(x: x - side / 2, y: y - side / 2, width: side, height: side)
                    canvas.drawLayer { layer in
                        // The big ones are near and out of focus; the small ones far and sharp.
                        layer.addFilter(.blur(radius: side / 14))
                        layer.fill(Path(ellipseIn: rect), with: .color(tint.opacity(strength * (0.35 + part(7) * 0.65))))
                    }
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// Whether the trial is on for the sky on Today and the first-time cards.
    static var trial: Bool { UserDefaults.standard.bool(forKey: "debugDrift") }
}

/// Shows the moment over the app for checking: "-debugFirst show".
struct FirstMockHook: ViewModifier {
    let children: [Child]
    @State private var showing = UserDefaults.standard.string(forKey: "debugFirst") == "show"

    func body(content: Content) -> some View {
        content.overlay {
            if StickerFinishGallery.showing {
                StickerFinishGallery(colour: Palette.childColour(UserDefaults.standard.string(forKey: "debugFirstColour").flatMap { Int16($0) } ?? 0))
            } else if showing, let child = children.first {
                // "-debugFirstColour 3" tries another child colour.
                let index = UserDefaults.standard.string(forKey: "debugFirstColour").flatMap { Int16($0) } ?? child.colourIndex
                FirstMoment(name: child.displayName, title: UserDefaults.standard.string(forKey: "debugFirstTitle") ?? "First smile", colour: Palette.childColour(index), when: "11 December 2026, at \(child.ageText(at: .now))") {
                    withAnimation(.easeOut(duration: 0.25)) { showing = false }
                }
                .transition(.opacity)
            }
        }
    }
}
