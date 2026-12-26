import SwiftUI

/// A mock-up, not in the app (Tom, 26 December 2026: "Plate lands on shelf"). Saving a food a child has not had
/// before: the form falls away, its plate drops into the first place on the Foods shelf, the others move along by
/// one, and its name comes last. All in the one sheet. It saves nothing.
/// "-uitest 1 -debugFoods landing" waits for a tap; "-debugLanding play" types and saves by itself, for recording.
/// "-debugLandingFood Papaya" tries another food; "-debugLandingStill 1" is how it looks with Reduce Motion.
struct FoodLandingMock: View {
    let child: Child
    @State private var showing = true

    var body: some View {
        Palette.sand.ignoresSafeArea()
            .overlay { Button("Open the sheet again") { showing = true }.foregroundStyle(Palette.muted) }
            .sheet(isPresented: $showing) {
                FoodLandingSheet(child: child).presentationDetents([.fraction(0.92)])
            }
    }
}

private struct FoodLandingSheet: View {
    @EnvironmentObject private var store: FamilyStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let child: Child

    @State private var food = ""
    @State private var went = ""
    /// The form has gone and the shelf is showing.
    @State private var saved = false
    /// The new plate is in its place.
    @State private var landed = false
    /// The others have moved along.
    @State private var moved = false
    @State private var named = false

    private var still: Bool { reduceMotion || UserDefaults.standard.bool(forKey: "debugLandingStill") }
    private var kind: String { child.eatsMeals ? "meal" : "solids" }
    private var name: String { food.trimmingCharacters(in: .whitespacesAndNewlines) }

    private static let gap: CGFloat = 10, inset: CGFloat = 14, label: CGFloat = 44, rowGap: CGFloat = 18
    private static let shelfTop: CGFloat = 116, formPlate: CGFloat = 148, titleRow: CGFloat = 40

    var body: some View {
        // Its own title row, not a navigation bar: a bar that empties moves everything under it as the plate sets off.
        GeometryReader { area in
            let width = area.size.width - 32
            let plate = (width - Self.inset * 2 - Self.gap * 2) / 3
            let others = Array(store.foodsTried(for: child).filter { $0.id != name.lowercased() }.prefix(8))
            ZStack(alignment: .topLeading) {
                shelf(others, width: width, plate: plate)
                    .opacity(saved || !still ? 1 : 0)
                    .accessibilityHidden(!saved)
                // Solid, so the shelf is uncovered as it falls and the two are never read through each other.
                form
                    .frame(width: area.size.width, height: area.size.height, alignment: .top)
                    .background {
                        UnevenRoundedRectangle(topLeadingRadius: saved ? 28 : 0, topTrailingRadius: saved ? 28 : 0, style: .continuous)
                            .fill(Palette.sand).shadow(color: .black.opacity(saved ? 0.16 : 0), radius: 10, y: -3)
                    }
                    .offset(y: saved && !still ? area.size.height + 40 : 0)
                    .opacity(saved && still ? 0 : 1)
                    .allowsHitTesting(!saved)
                    .accessibilityHidden(saved)
                newPlate(width: area.size.width, plate: plate)
            }
            .frame(width: area.size.width, height: area.size.height, alignment: .topLeading)
            .clipped()
        }
        .safeAreaInset(edge: .bottom) {
            Button { if saved { dismiss() } else { save() } } label: {
                Text(saved ? "Done" : "Save \(kind)").contentTransition(.identity).animation(nil, value: saved)
            }
                .buttonStyle(PillButtonStyle())
                .disabled(name.isEmpty)
                .opacity(name.isEmpty ? 0.5 : 1)
                .padding(.horizontal, 16).padding(.vertical, 8)
                .background(Palette.sand)
        }
        .background(Palette.sand)
        .foregroundStyle(Palette.ink)
        .task { await play() }
    }

    // MARK: The form

    private var form: some View {
        VStack(alignment: .leading, spacing: 16) {
            ZStack {
                Text("\(child.displayName)'s \(kind)").font(.headline)
                Button("Cancel") { dismiss() }.frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(height: Self.titleRow)
            // Only the fading is quicker: the row falls with the rest of the form.
            .animation(.easeOut(duration: 0.1)) { $0.opacity(saved ? 0 : 1) }
            // The plate's place, before there is a food for it. The plate itself is drawn over everything.
            Circle().fill(Palette.field)
                .overlay { ActivityIcon(.solids, size: 48).opacity(0.5) }
                .frame(width: Self.formPlate - 14, height: Self.formPlate - 14)
                .frame(maxWidth: .infinity).frame(height: Self.formPlate)
                .animation(nil) { $0.opacity(!known && !saved ? 1 : 0) }
                .accessibilityHidden(true)
            TextField(child.eatsMeals ? "What did \(child.displayName) eat?" : "What did they try?", text: $food)
                .padding(14)
                .background(Palette.input, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            Text("How it went (optional)").font(.footnote.weight(.semibold)).foregroundStyle(Palette.muted)
            HStack(spacing: 8) {
                ForEach(["Loved it", "Some", "Not today"], id: \.self) { option in
                    Button(option) { went = went == option ? "" : option }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(went == option ? Palette.paper : Palette.ink)
                        .padding(.horizontal, 14).frame(minHeight: 44)
                        .background(went == option ? Palette.ink : Palette.field, in: Capsule())
                }
            }
            HStack {
                Text("Time")
                Spacer()
                Text("Now").foregroundStyle(Palette.muted)
            }
            .padding(14)
            .background(Palette.field, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .padding(16)
    }

    /// A food with a drawing is plated as soon as its name is typed; any other gets the app's bowl on saving.
    private var known: Bool { !FoodDrawing(name).foods.isEmpty }

    // MARK: The shelf

    private func shelf(_ others: [TriedFood], width: CGFloat, plate: CGFloat) -> some View {
        let rows = CGFloat((others.count + 3) / 3)
        return ZStack(alignment: .topLeading) {
            Text("Foods \(child.displayName)\nhas tried").displayFont(32)
                .accessibilityLabel("Foods \(child.displayName) has tried")
                .accessibilityAddTraits(.isHeader)
                .padding(.leading, 16).padding(.top, 20)
            RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Palette.paper)
                .frame(width: width, height: rows * (plate + Self.label) + (rows - 1) * Self.rowGap + Self.inset * 2)
                .offset(x: 16, y: Self.shelfTop)
            ZStack(alignment: .topLeading) {
            ForEach(Array(others.enumerated()), id: \.element.id) { index, food in
                let motion = Animation.spring(duration: 0.42, bounce: 0.18).delay(Double(index) * 0.025)
                if index % 3 == 2 && !still {
                    // The last in a row leaves by the right and comes in at the left of the next.
                    cell(food, plate).offset(place(index, plate, along: moved ? 0.6 : 0)).opacity(moved ? 0 : 1)
                        .animation(motion, value: moved).accessibilityHidden(true)
                    cell(food, plate).offset(place(index + 1, plate, along: moved ? 0 : -0.6)).opacity(moved ? 1 : 0)
                        .animation(motion, value: moved)
                } else {
                    cell(food, plate).offset(place(moved || still ? index + 1 : index, plate))
                        .animation(motion, value: moved)
                }
            }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            // A plate changing rows stays inside the card.
            .mask(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .frame(width: width, height: rows * (plate + Self.label) + (rows - 1) * Self.rowGap + Self.inset * 2)
                    .offset(x: 16, y: Self.shelfTop)
            }
            words(name, .now, plate)
                .offset(x: place(0, plate).width, y: place(0, plate).height + plate + 6)
                .opacity(named ? 1 : 0)
        }
    }

    /// Where a place on the shelf begins, three to a row. `along` shifts it by part of a place.
    private func place(_ index: Int, _ plate: CGFloat, along: CGFloat = 0) -> CGSize {
        CGSize(width: 16 + Self.inset + (CGFloat(index % 3) + along) * (plate + Self.gap),
               height: Self.shelfTop + Self.inset + CGFloat(index / 3) * (plate + Self.label + Self.rowGap))
    }

    private func cell(_ food: TriedFood, _ plate: CGFloat) -> some View {
        VStack(spacing: 6) {
            FoodPlate(name: food.name).frame(width: plate, height: plate)
            words(food.name, food.first, plate)
        }
    }

    private func words(_ name: String, _ day: Date, _ plate: CGFloat) -> some View {
        VStack(spacing: 1) {
            Text(name).font(.subheadline.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.8)
            Text(day.formatted(.dateTime.day().month(.abbreviated))).font(.footnote).foregroundStyle(Palette.muted)
        }
        .frame(width: plate)
    }

    // MARK: The plate that moves

    private func newPlate(width: CGFloat, plate: CGFloat) -> some View {
        let side = landed ? plate : Self.formPlate
        let home = place(0, plate)
        let shown = !name.isEmpty && (known || saved)
        // Drawn at its largest and scaled down, so it stays sharp and moves as one thing.
        return FoodPlate(name: name)
            .frame(width: Self.formPlate, height: Self.formPlate)
            .scaleEffect(shown ? side / Self.formPlate : 0.6)
            .opacity(shown ? 1 : 0)
            .shadow(color: .black.opacity(saved && !landed ? 0.18 : 0), radius: 12, y: 8)
            .position(landed ? CGPoint(x: home.width + plate / 2, y: home.height + plate / 2)
                             : CGPoint(x: width / 2, y: 16 + Self.titleRow + 16 + Self.formPlate / 2))
            .animation(still ? nil : .spring(duration: 0.35, bounce: 0.4), value: shown)
            // With Reduce Motion it is another plate, so one fades out as the other fades in.
            .id(still && landed)
            .transition(.opacity)
            .allowsHitTesting(false)
    }

    // MARK: Saving

    private func save() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        Haptics.success()
        guard !still else {
            // Nothing travels: the shelf fades in with the food already in its place.
            moved = true
            withAnimation(.easeInOut(duration: 0.25)) { landed = true; saved = true; named = true }
            return
        }
        withAnimation(.easeIn(duration: 0.34)) { saved = true }
        withAnimation(.spring(duration: 0.55, bounce: 0.28).delay(0.06)) { landed = true }
        Task {
            // The others make room just as the plate gets there.
            try? await Task.sleep(for: .seconds(0.16))
            moved = true
            try? await Task.sleep(for: .seconds(0.26))
            Haptics.tap()
            withAnimation(.easeOut(duration: 0.25)) { named = true }
        }
    }

    private func play() async {
        guard UserDefaults.standard.string(forKey: "debugLanding") == "play" else { return }
        try? await Task.sleep(for: .seconds(2.2))
        for letter in UserDefaults.standard.string(forKey: "debugLandingFood") ?? "Mango" {
            food.append(letter)
            try? await Task.sleep(for: .seconds(0.11))
        }
        try? await Task.sleep(for: .seconds(0.8))
        went = "Loved it"
        try? await Task.sleep(for: .seconds(0.8))
        save()
    }
}
