import SwiftUI

/// A food a child has had for the first time, landing on their Foods shelf as the form is saved (Tom,
/// 26 December 2026: "Plate lands on shelf"). The form falls away inside the same sheet, the plate drops into its
/// place, the others move along by one, and its name comes last. By the time any of it moves the entry is saved.
struct FoodLanding: Equatable {
    struct Food: Equatable, Identifiable {
        let name: String
        let first: Date
        var id: String { name.lowercased() }
    }

    let child: String
    /// The shelf as it now is, the newest first. Copies, so nothing here changes if the entry goes meanwhile.
    let foods: [Food]
    /// Where the new one goes: first, unless it was logged for an earlier day.
    let place: Int
    /// There are more foods than are shown here.
    let more: Bool

    static let most = 9
    var new: Food { foods[place] }
    var others: [Food] { foods.filter { $0.id != new.id } }

    /// Nil when nothing should land: the food was already on the shelf, was "Not today", or belongs too far down
    /// to be seen.
    init?(child: String, before: [TriedFood], after: [TriedFood]) {
        let had = Set(before.map(\.id))
        let new = after.indices.filter { !had.contains(after[$0].id) }
        guard new.count == 1, let place = new.first, place < Self.most else { return nil }
        self.child = child
        self.place = place
        foods = after.prefix(Self.most).map { Food(name: $0.name, first: $0.first) }
        more = after.count > Self.most
    }
}

/// The plate at the top of the form: an empty place until the food has a name the app can draw.
struct FoodFormPlate: View {
    let food: String
    static let side: CGFloat = 132
    /// Follows the typing a moment behind, so the plate does not change under every letter.
    @State private var settled = ""
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let known = !FoodDrawing(settled).foods.isEmpty
        ZStack {
            Circle().fill(Palette.field)
                .overlay { ActivityIcon(.solids, size: 44).opacity(0.5) }
                .padding(7)
                .opacity(known ? 0 : 1)
            if known {
                FoodPlate(name: settled).id(settled.lowercased())
                    .transition(reduceMotion ? .opacity : .scale(scale: 0.6).combined(with: .opacity))
            }
        }
        .frame(width: Self.side, height: Self.side)
        .animation(reduceMotion ? .easeOut(duration: 0.2) : .spring(duration: 0.35, bounce: 0.4), value: settled)
        .accessibilityHidden(true)
        .onAppear { settled = food.trimmingCharacters(in: .whitespacesAndNewlines) }
        .task(id: food) {
            try? await Task.sleep(for: .seconds(0.3))
            guard !Task.isCancelled else { return }
            settled = food.trimmingCharacters(in: .whitespacesAndNewlines)
        }
    }
}

/// Where the form's plate is on the sheet at the moment of saving. The form is in a navigation stack, and what
/// SwiftUI measures in there does not line up with the sheet round it, so the two views are asked directly.
@MainActor
final class PlateProbe {
    fileprivate weak var plate: UIView?
    fileprivate weak var stage: UIView?
    fileprivate var place: CGRect? {
        guard let plate, let stage, plate.window != nil, plate.bounds.width > 0 else { return nil }
        return plate.convert(plate.bounds, to: stage)
    }

    /// The sheet was short when the food was saved, and is on its way up.
    fileprivate private(set) var rising = false

    /// Brings a short sheet up to full height smoothly. SwiftUI swaps one height for another in a single frame, so
    /// this goes first and SwiftUI finds it already on its way.
    func raise() {
        guard let stage, let window = stage.window else { return }
        var responder: UIResponder? = stage
        while let next = responder, !((next as? UIViewController)?.presentingViewController != nil) { responder = next.next }
        guard let sheet = (responder as? UIViewController)?.sheetPresentationController else { return }
        rising = stage.convert(stage.bounds, to: window).minY > window.safeAreaInsets.top + 40
        guard rising else { return }
        sheet.animateChanges {
            sheet.detents = [.large()]
            sheet.selectedDetentIdentifier = .large
        }
    }

    fileprivate struct Marker: UIViewRepresentable {
        let found: (UIView) -> Void
        func makeUIView(context: Context) -> UIView {
            let view = UIView()
            view.isUserInteractionEnabled = false
            found(view)
            return view
        }
        func updateUIView(_ view: UIView, context: Context) {}
    }
}

extension View {
    /// On the form's plate: the one that flies leaves from here.
    func platePlace(_ probe: PlateProbe) -> some View { background(PlateProbe.Marker { probe.plate = $0 }) }

    /// On the whole form: with a landing set, the form falls away and the shelf is behind it. Without a plate on
    /// the form, or with Reduce Motion, the shelf fades in with the food already there.
    func landsFood(_ landing: FoodLanding?, from probe: PlateProbe, done: @escaping () -> Void) -> some View {
        modifier(FoodLandingStage(landing: landing, probe: probe, done: done))
    }
}

struct FoodLandingStage: ViewModifier {
    static let space = "food-landing"
    let landing: FoodLanding?
    let probe: PlateProbe
    let done: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// The form has gone.
    @State private var gone = false
    /// The others have made room.
    @State private var moved = false
    @State private var landed = false
    @State private var named = false
    /// The shelf's own plate has taken over, so it scrolls with the rest.
    @State private var settled = false
    @State private var home: CGRect?
    @State private var leaving: CGRect?

    private var still: Bool { reduceMotion || probe.plate == nil || UserDefaults.standard.bool(forKey: "debugLandingStill") }

    func body(content: Content) -> some View {
        ZStack(alignment: .topLeading) {
            if let landing {
                FoodLandingShelf(landing: landing, moved: moved, named: named, settled: settled, home: $home)
                    .opacity(still && !gone ? 0 : 1)
            }
            content
                .background(Palette.sand)
                .allowsHitTesting(landing == nil)
                .accessibilityHidden(landing != nil)
                // Solid as it falls, so the form and the shelf are never read through each other.
                .shadow(color: .black.opacity(landing != nil && !still ? 0.16 : 0), radius: 10, y: -3)
                .offset(y: gone && !still ? UIScreen.main.bounds.height : 0)
                .opacity(gone && still ? 0 : 1)
            if let landing, let leaving, !still, !settled { flying(landing.new.name, leaving) }
            if landing != nil {
                Button("Done", action: done)
                    .buttonStyle(PillButtonStyle())
                    .padding(.horizontal, 16).padding(.vertical, 8)
                    .background(Palette.sand)
                    .frame(maxHeight: .infinity, alignment: .bottom)
            }
        }
        .background(PlateProbe.Marker { probe.stage = $0 })
        .coordinateSpace(.named(Self.space))
        .task(id: landing) { if landing != nil { await land() } }
    }

    /// Drawn at its largest and scaled down, so it stays sharp and moves as one thing.
    private func flying(_ name: String, _ start: CGRect) -> some View {
        let end = landed ? (home ?? start) : start
        return FoodPlate(name: name)
            .frame(width: start.width, height: start.height)
            .scaleEffect(end.width / max(start.width, 1))
            .shadow(color: .black.opacity(landed ? 0 : 0.18), radius: 12, y: 8)
            .position(x: end.midX, y: end.midY)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private func land() async {
        // The sheet is held at full height first, where the keyboard had already pushed it, so it stays still as
        // the keyboard goes.
        leaving = probe.place
        try? await Task.sleep(for: .seconds(0.03))
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        guard !still, leaving != nil else {
            moved = true
            settled = true
            withAnimation(.easeInOut(duration: 0.25)) { gone = true; named = true }
            AccessibilityNotification.ScreenChanged().post()
            return
        }
        // A short sheet comes up first, the plate riding on it; then the plate goes from where it has got to.
        if probe.rising {
            try? await Task.sleep(for: .seconds(0.3))
            withAnimation(.easeOut(duration: 0.1)) { leaving = probe.place ?? leaving }
        }
        // The shelf is laid out behind the form first, so the plate knows where it is going.
        for _ in 0..<10 where home == nil { try? await Task.sleep(for: .seconds(0.016)) }
        withAnimation(.easeIn(duration: 0.34)) { gone = true }
        withAnimation(.spring(duration: 0.55, bounce: 0.28).delay(0.06)) { landed = true }
        try? await Task.sleep(for: .seconds(0.16))
        moved = true
        try? await Task.sleep(for: .seconds(0.26))
        Haptics.tap()
        withAnimation(.easeOut(duration: 0.25)) { named = true }
        AccessibilityNotification.ScreenChanged().post()
        try? await Task.sleep(for: .seconds(0.7))
        settled = true
    }
}

/// The shelf as it is on the Foods page, with every place worked out so the plates can move between them.
private struct FoodLandingShelf: View {
    let landing: FoodLanding
    let moved: Bool
    let named: Bool
    let settled: Bool
    @Binding var home: CGRect?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var textSize
    @ScaledMetric(relativeTo: .subheadline) private var line: CGFloat = 20
    /// The name and the date, with a second line for names only where one is long enough to need it.
    private var label: CGFloat { line * (landing.foods.contains { $0.name.count > 13 } ? 3 : 2) + 2 }
    private let gap: CGFloat = 10, inset: CGFloat = 14, rowGap: CGFloat = 14

    private var across: Int { textSize.isAccessibilitySize ? 1 : (textSize >= .xxLarge ? 2 : 3) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("Foods \(landing.child)\nhas tried").displayFont(32)
                    .accessibilityLabel("Foods \(landing.child) has tried")
                    .accessibilityAddTraits(.isHeader)
                GeometryReader { area in card(area.size.width) }
                    .frame(height: height)
                    .background(Palette.paper)
                    // A plate changing rows stays inside the card.
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                if landing.more {
                    Text("Every food is in Family, on \(landing.child)'s page, under Foods.")
                        .font(.footnote).foregroundStyle(Palette.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.horizontal, 16).padding(.top, 28).padding(.bottom, 12)
            .measuredForSheet()
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaPadding(.bottom, 70)
        .background(Palette.sand)
        .foregroundStyle(Palette.ink)
    }

    /// Worked out from the screen's width, which a sheet on an iPhone always has.
    private func plate(_ width: CGFloat) -> CGFloat { min(column(width), 150) }
    private func column(_ width: CGFloat) -> CGFloat { (width - inset * 2 - gap * CGFloat(across - 1)) / CGFloat(across) }
    private var height: CGFloat {
        let rows = CGFloat((landing.foods.count + across - 1) / across)
        return rows * (plate(UIScreen.main.bounds.width - 32) + 6 + label) + (rows - 1) * rowGap + inset * 2
    }

    private func card(_ width: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(Array(landing.others.enumerated()), id: \.element.id) { index, food in
                // Those before the new one stay where they are.
                let last = index + (index >= landing.place ? 1 : 0)
                let motion: Animation? = reduceMotion ? nil : .spring(duration: 0.42, bounce: 0.18).delay(Double(index) * 0.025)
                if last != index, index % across == across - 1, across > 1 {
                    // The last in a row leaves by the right and comes in at the left of the next.
                    cell(food, width).offset(place(index, width, along: moved ? 0.6 : 0)).opacity(moved ? 0 : 1)
                        .animation(motion, value: moved).accessibilityHidden(true)
                    cell(food, width).offset(place(last, width, along: moved ? 0 : -0.6)).opacity(moved ? 1 : 0)
                        .animation(motion, value: moved)
                } else {
                    cell(food, width).offset(place(moved ? last : index, width)).animation(motion, value: moved)
                }
            }
            VStack(spacing: 6) {
                FoodPlate(name: landing.new.name).frame(width: plate(width), height: plate(width))
                    .opacity(settled ? 1 : 0)
                    .background(GeometryReader { area in
                        Color.clear
                            .onAppear { home = area.frame(in: .named(FoodLandingStage.space)) }
                            .onChange(of: area.frame(in: .named(FoodLandingStage.space))) { _, now in home = now }
                    })
                words(landing.new).opacity(named ? 1 : 0)
            }
            .frame(width: column(width))
            .accessibilityElement(children: .combine)
            .offset(place(landing.place, width))
        }
    }

    /// Where a place on the shelf begins. `along` shifts it by part of a place.
    private func place(_ index: Int, _ width: CGFloat, along: CGFloat = 0) -> CGSize {
        CGSize(width: inset + (CGFloat(index % across) + along) * (column(width) + gap),
               height: inset + CGFloat(index / across) * (plate(width) + 6 + label + rowGap))
    }

    private func cell(_ food: FoodLanding.Food, _ width: CGFloat) -> some View {
        VStack(spacing: 6) {
            FoodPlate(name: food.name).frame(width: plate(width), height: plate(width))
            words(food)
        }
        .frame(width: column(width))
        .accessibilityElement(children: .combine)
    }

    private func words(_ food: FoodLanding.Food) -> some View {
        VStack(spacing: 1) {
            Text(food.name).font(.subheadline.weight(.semibold)).lineLimit(2).multilineTextAlignment(.center).minimumScaleFactor(0.8)
            Text(food.first.formatted(.dateTime.day().month(.abbreviated))).font(.footnote).foregroundStyle(Palette.muted)
        }
        .frame(height: label, alignment: .top)
    }
}

/// For checking the landing with the sample family: "-uitest 1 -debugFoods landing" opens the real form, a moment
/// after the app does. "-debugLandingStill 1" is how it is with Reduce Motion.
struct FoodLandingDebug: View {
    let child: Child
    @State private var open = false

    var body: some View {
        Palette.sand.ignoresSafeArea()
            .overlay { Button("Log a food") { open = true }.foregroundStyle(Palette.ink) }
            .task { try? await Task.sleep(for: .seconds(1.5)); open = true }
            .sheet(isPresented: $open) { LogSheet(kind: .solids, children: [child]) }
    }
}
