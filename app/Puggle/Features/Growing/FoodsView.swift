import SwiftUI

/// Every food a child has eaten, each drawn on a plate, the newest at the top (Tom, 24 December 2026: "One shelf").
/// It reads the entries already logged under Solids and Meals and saves nothing of its own. It is a record only:
/// no count, nothing to collect, and nothing about allergies beyond who to ask.
/// The same foods grouped by week are kept in FoodsTriedMock.
struct TriedFood: Identifiable {
    let name: String
    /// Every entry for it, the newest first, "Not today" included.
    let entries: [Event]
    let first: Date
    var id: String { name.lowercased() }
}

extension FamilyStore {
    /// The foods a child has eaten, the newest first had at the top. What was typed is one food, so "Fish and
    /// peas" is a plate of both. A food that was only ever "Not today" was offered, not eaten, and is left out.
    func foodsTried(for child: Child) -> [TriedFood] {
        func typed(_ event: Event) -> String { (event.detail ?? "").trimmingCharacters(in: .whitespacesAndNewlines) }
        let events = (child.events ?? []).filter { $0.kind == .solids && $0.isLive && !typed($0).isEmpty && $0.startedAt != nil }
        return Dictionary(grouping: events) { typed($0).lowercased() }.values.compactMap { group in
            let entries = group.sorted { $0.startedAt! > $1.startedAt! }
            guard let first = entries.last(where: { $0.dose != "Not today" })?.startedAt else { return nil }
            return TriedFood(name: typed(entries[0]), entries: entries, first: first)
        }
        .sorted { ($0.first, $1.name) > ($1.first, $0.name) }
    }
}

struct FoodsView: View {
    @EnvironmentObject private var store: FamilyStore
    @ObservedObject var child: Child
    @State private var page = PlatePage()

    var body: some View {
        let foods = store.foodsTried(for: child)
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                if foods.isEmpty {
                    Text(child.eatsMeals ? "Each food appears here the first time a meal is logged."
                                         : "Each food appears here the first time it is logged under Solids.")
                        .foregroundStyle(Palette.muted)
                } else {
                    Text("Foods \(child.displayName)\nhas tried").displayFont(32)
                        .accessibilityLabel("Foods \(child.displayName) has tried")
                        .accessibilityAddTraits(.isHeader)
                    FoodShelf(child: child, foods: foods, page: page)
                    Text("This is only a record of what was logged. For allergies or a reaction, ask your GP or child health nurse.")
                        .font(.footnote)
                        .foregroundStyle(Palette.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background {
            GeometryReader { area in
                Color.clear
                    .onAppear { page = PlatePage(area) }
                    .onChange(of: PlatePage(area)) { _, now in page = now }
            }
        }
        .background(Palette.sand)
        .foregroundStyle(Palette.ink)
        .navigationTitle(foods.isEmpty ? "\(child.displayName)'s foods" : "")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// The size of a food's page, and where its plate is on it. The shelf is the same size with the same bar over it.
struct PlatePage: Equatable {
    static let plate: CGFloat = 190, margin: CGFloat = 20
    var size: CGSize = .zero
    var top: CGFloat = 0
    init() {}
    init(_ area: GeometryProxy) {
        let edges = area.safeAreaInsets
        size = CGSize(width: area.size.width + edges.leading + edges.trailing, height: area.size.height + edges.top + edges.bottom)
        top = edges.top + Self.margin
    }
}

/// A food's page grows out of its plate on the shelf and goes back into it (26 December 2026). Before iOS 18 the
/// page slides in as others do.
private extension View {
    /// The system lines up the whole page with whatever it grows from, which on the plate alone shows two plates at
    /// once, one inside the other. So the plate is given clear room round it, in the proportions its page has round
    /// its own, and the two plates stay one on the other all the way.
    @ViewBuilder func plateOpens(_ id: String, in plates: Namespace.ID, page: PlatePage, side: CGFloat) -> some View {
        if #available(iOS 18.0, *), page.size.width > 0, side > 0 {
            let scale = side / PlatePage.plate
            let sides = (page.size.width - PlatePage.plate) / 2 * scale
            let room = EdgeInsets(top: page.top * scale, leading: sides,
                                  bottom: (page.size.height - page.top - PlatePage.plate) * scale, trailing: sides)
            padding(room)
                .matchedTransitionSource(id: id, in: plates) { $0.background(.clear) }
                .padding(EdgeInsets(top: -room.top, leading: -sides, bottom: -room.bottom, trailing: -sides))
        } else {
            self
        }
    }

    @ViewBuilder func opensFromPlate(_ id: String, in plates: Namespace.ID) -> some View {
        if #available(iOS 18.0, *) { navigationTransition(.zoom(sourceID: id, in: plates)) } else { self }
    }
}

/// The plates on one card, three across, and fewer as the text grows.
struct FoodShelf: View {
    let child: Child
    let foods: [TriedFood]
    var page = PlatePage()
    @Environment(\.dynamicTypeSize) private var textSize
    @Namespace private var plates

    var body: some View {
        let across = textSize.isAccessibilitySize ? 1 : (textSize >= .xxLarge ? 2 : 3)
        // As wide as the grid makes them: the page's 16 and the card's 14 on each side, and 10 between.
        let side = min(150, (page.size.width - 60 - 10 * CGFloat(across - 1)) / CGFloat(across))
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10, alignment: .top), count: across), spacing: 18) {
            ForEach(foods) { food in
                // Not a link by value: this page is itself opened by a plain link, and one by value did nothing from here.
                NavigationLink { FoodView(child: child, id: food.id).opensFromPlate(food.id, in: plates) } label: {
                    VStack(spacing: 6) {
                        FoodPlate(name: food.name).aspectRatio(1, contentMode: .fit).frame(maxWidth: 150)
                            .plateOpens(food.id, in: plates, page: page, side: side)
                        VStack(spacing: 1) {
                            Text(food.name).font(.subheadline.weight(.semibold)).multilineTextAlignment(.center)
                            Text(food.first.formatted(.dateTime.day().month(.abbreviated))).font(.footnote).foregroundStyle(Palette.muted)
                        }
                        .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressStyle())
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(food.name), first had \(food.first.formatted(.dateTime.day().month(.wide).year()))")
                .accessibilityAddTraits(.isButton)
            }
        }
        .padding(14)
        .background(Palette.paper, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}

/// One food: its plate, when it was first had, and each time since with how it went. Tapping one opens that entry.
struct FoodView: View {
    @EnvironmentObject private var store: FamilyStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var textSize
    @ObservedObject var child: Child
    let id: String
    /// False where it is already a sheet, over the passport: opening an entry there would stack another on it.
    var opensEntries = true
    @State private var editing: EditTarget?

    var body: some View {
        // Looked up each time, so an entry changed or removed from here shows as it now is.
        let food = store.foodsTried(for: child).first { $0.id == id }
        ScrollView {
            if let food {
                VStack(spacing: 16) {
                    FoodPlate(name: food.name).frame(width: PlatePage.plate, height: PlatePage.plate)
                    VStack(spacing: 4) {
                        Text(food.name).displayFont(30).accessibilityAddTraits(.isHeader)
                        Text("First had on \(day(food.first))").font(.subheadline).foregroundStyle(Palette.muted)
                    }
                    .multilineTextAlignment(.center)
                    VStack(spacing: 0) {
                        ForEach(Array(food.entries.enumerated()), id: \.element.objectID) { index, event in
                            if index > 0 { Divider().padding(.leading, 14) }
                            if opensEntries {
                                Button { editing = EditTarget(event: event) } label: { row(event) }
                                    .buttonStyle(.plain)
                                    .accessibilityHint("Opens this entry")
                            } else {
                                row(event)
                            }
                        }
                    }
                    .background(Palette.paper, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                }
                .padding(PlatePage.margin)
            }
        }
        .background(Palette.sand)
        .foregroundStyle(Palette.ink)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $editing) { target in
            if store.canChange(target.event) {
                LogSheet(kind: .solids, children: [child], editing: target.event)
            } else {
                EntryDetailView(event: target.event)
            }
        }
        // Its last entry was removed or renamed: there is no page left to show.
        .onChange(of: food == nil) { _, gone in if gone { dismiss() } }
    }

    private func row(_ event: Event) -> some View {
        let layout = textSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout(spacing: 8))
        return layout {
            VStack(alignment: .leading, spacing: 2) {
                Text(day(event.startedAt ?? .now))
                if let by = event.loggedBy, !by.isEmpty { Text("by \(by)").font(.footnote).foregroundStyle(Palette.muted) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if let went = event.dose, !went.isEmpty {
                Text(went).font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 12).padding(.vertical, 6)
                    .background(Palette.field, in: Capsule())
            }
        }
        .padding(14)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    /// The year is said only when it is not this one.
    private func day(_ date: Date) -> String {
        let plain = Date.FormatStyle.dateTime.weekday(.wide).day().month(.wide)
        return date.formatted(Calendar.current.isDate(date, equalTo: .now, toGranularity: .year) ? plain : plain.year())
    }
}
