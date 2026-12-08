import SwiftUI

/// Mock-ups, not yet chosen (Tom, 9 December 2026), from three things he liked elsewhere:
///
/// 1. **A first that waits for a tap.** A new milestone arrives wrapped and stays, wobbling a little, until it
///    is tapped. Then it opens. Nothing is on a timer: ask, then wait.
/// 2. **A colour wipe.** The moment grows in as a circle of the child's own colour from where the finger was.
/// 3. **Drifting depth.** A few slow, soft shapes behind the thing, the larger ones out of focus.
///
/// No counts, points or praise: it is glad about the thing that happened, and names it.
///
/// To see them: "-debugFirst show" opens the moment over Today for the first child; "-debugFirst wrap" uses
/// it for a milestone added in a child's milestones, in place of the yellow hooray; "-debugDrift 1" puts the
/// drifting shapes in the sky on Today and behind the drawings in the first-time cards.
struct FirstMoment: View {
    let name: String
    let title: String
    let colour: Color
    /// Where the wipe grows from, as a share of the screen.
    var from: UnitPoint = UnitPoint(x: 0.5, y: 0.9)
    let onDone: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// The colour has covered the screen.
    @State private var covered = false
    /// The parcel has arrived and is waiting.
    @State private var arrived = false
    @State private var opened = false
    /// Its wobble while it waits: -1, 0 or 1.
    @State private var lean: Double = 0
    /// The finger is on it.
    @State private var pressed = false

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
                ParticleBurst(kind: .milestone, trigger: opened, from: UnitPoint(x: 0.5, y: 0.42))
                    .ignoresSafeArea()
                VStack(spacing: 14) {
                    ZStack {
                        if opened {
                            // What was inside: the milestone's own mark, as a round stamp.
                            ActivityIcon(.milestone, size: 76)
                                .frame(width: 150, height: 150)
                                .background(Palette.fixedPaper, in: Circle())
                                .overlay(Circle().strokeBorder(Palette.fixedInk.opacity(0.85), style: StrokeStyle(lineWidth: 3, dash: [2, 7], dashPhase: 0)).padding(9))
                                .shadow(color: .black.opacity(0.12), radius: 14, y: 6)
                                .transition(.scale(scale: 0.4).combined(with: .opacity))
                        } else {
                            Parcel()
                                .frame(width: 150, height: 150)
                                .rotationEffect(.degrees(lean * 4), anchor: .bottom)
                                .offset(y: lean == 0 ? 0 : -3)
                                .scaleEffect(pressed ? 0.94 : 1)
                                .transition(.scale(scale: 1.25).combined(with: .opacity))
                        }
                    }
                    .frame(height: 170)
                    .scaleEffect(arrived ? 1 : 0.5)
                    .opacity(arrived ? 1 : 0)
                    if opened {
                        VStack(spacing: 6) {
                            Text("A first").displayFont(48)
                            Text("\(name): \(title)")
                                .font(.title3.weight(.semibold))
                                .multilineTextAlignment(.center)
                        }
                        .transition(.opacity.combined(with: .offset(y: 10)))
                    } else {
                        Text("Tap to open")
                            .font(.headline)
                            .opacity(arrived ? 0.8 : 0)
                    }
                }
                .foregroundStyle(Palette.fixedInk)
                .padding(24)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                if opened {
                    Button(action: onDone) {
                        Text("Continue")
                            .font(.headline)
                            .foregroundStyle(Palette.fixedPaper)
                            .frame(maxWidth: .infinity, minHeight: 52)
                            .background(Palette.fixedInk, in: Capsule())
                    }
                    .buttonStyle(PressStyle(scale: 0.97))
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
        .accessibilityLabel(opened ? "A first. \(name): \(title)" : "A first for \(name), wrapped")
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

    private func open() {
        Haptics.celebrate()
        withAnimation(reduceMotion ? .easeInOut(duration: 0.2) : .spring(duration: 0.6, bounce: 0.35)) { opened = true }
    }
}

/// A wrapped parcel: paper, a ribbon both ways, and a quatrefoil where they cross.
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
            if showing, let child = children.first {
                FirstMoment(name: child.displayName, title: "First smile", colour: Palette.childColour(child.colourIndex)) {
                    withAnimation(.easeOut(duration: 0.25)) { showing = false }
                }
                .transition(.opacity)
            }
        }
    }
}
