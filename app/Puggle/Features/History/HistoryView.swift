import Combine
import CoreData
import SwiftUI

/// Everything logged, newest first, grouped by day, with a filter by activity.
struct HistoryView: View {
    @EnvironmentObject private var store: FamilyStore
    /// Read whole, with who each entry is for: without that, every row scrolled into view went back to the
    /// disk for its child, which is what made a long history stutter (Tom, 15 November 2026).
    @FetchRequest(fetchRequest: HistoryView.everything) private var allEvents: FetchedResults<Event>
    private var events: [Event] { store.onScreen(allEvents) }

    private static var everything: NSFetchRequest<Event> {
        let request = NSFetchRequest<Event>(entityName: "Event")
        request.sortDescriptors = [NSSortDescriptor(keyPath: \Event.startedAt, ascending: false)]
        request.returnsObjectsAsFaults = false
        request.relationshipKeyPathsForPrefetching = ["children"]
        return request
    }
    @FetchRequest(sortDescriptors: [SortDescriptor(\Child.createdAt)]) private var allChildren: FetchedResults<Child>
    private var children: [Child] { store.onScreen(allChildren) }
    /// Filters stay set until cleared, across launches.
    @AppStorage("historyKind") private var kindFilter = ""
    @AppStorage("historyChild") private var childFilter = ""
    @State private var looking: EditTarget?

    /// The child filter only counts while that child is in the family on screen: a filter set in one family
    /// used to empty History in the sample family, with nothing to say why.
    private var filterChild: Child? { childFilter.isEmpty ? nil : children.first { $0.id?.uuidString == childFilter } }
    private var isFiltered: Bool { !kindFilter.isEmpty || filterChild != nil }

    /// The filter in words, for the row at the top of the list.
    private var filterWords: String {
        let what = EventKind(rawValue: kindFilter)?.title.lowercased()
        let who = filterChild?.displayName
        switch (what, who) {
        case let (what?, who?): return "Showing \(what) for \(who)"
        case let (what?, nil): return "Showing \(what)"
        case let (nil, who?): return "Showing \(who)"
        default: return ""
        }
    }

    private var filtered: [Event] {
        events.filter { event in
            // A visit booked ahead is on Today's care card until it is done; History is what has happened.
            guard !event.isBooked else { return false }
            let kindOK = kindFilter.isEmpty || event.kindRaw == kindFilter
            let childOK = filterChild == nil
                || (event.children ?? []).contains { $0.id?.uuidString == childFilter }
            return kindOK && childOK
        }
    }

    private struct DayGroup: Identifiable {
        let day: Date
        let events: [Event]
        var id: Date { day }
    }

    /// The days as last worked out. Sorting thousands of entries into days is done when something changes,
    /// not each time the screen is drawn: it used to be done twice on every redraw.
    @State private var days: [DayGroup] = []
    /// Pairs that may be one entry logged twice, by the entry listed lower of the two: the question sits under it.
    @State private var pairs: [NSManagedObjectID: PossiblePair] = [:]
    @State private var asking: PossiblePair?
    @State private var sorted = false
    /// Goes up when anything in the store changes, so the days are worked out again.
    @State private var changes = 0

    /// "Robin's Nappy · Wet", for the question about a pair.
    private static func whose(_ event: Event) -> String {
        let who = (event.loggedBy ?? "").isEmpty ? "Someone" : event.loggedBy!
        return "\(who)'s \(event.summary)"
    }

    private func makeDays() -> [DayGroup] {
        // A finished sleep is listed on the day it ended, at the time it ended.
        let grouped = Dictionary(grouping: filtered) { Calendar.current.startOfDay(for: $0.listedAt ?? .distantPast) }
        return grouped.keys.sorted(by: >).map { day in
            DayGroup(day: day, events: (grouped[day] ?? []).sorted { ($0.listedAt ?? .distantPast) > ($1.listedAt ?? .distantPast) })
        }
    }

    var body: some View {
        NavigationStack {
            List {
                if days.isEmpty && sorted {
                    // The way out sits with the message; as a row of its own it drew a stray line and half a card.
                    ContentUnavailableView {
                        Label(isFiltered ? "Nothing matches" : "Nothing here yet", systemImage: "tray")
                    } description: {
                        Text(isFiltered ? "No entries match the filter." : "Entries from everyone in the family show up here.")
                    } actions: {
                        if isFiltered {
                            Button("Clear filters") { kindFilter = ""; childFilter = "" }
                                .font(.body.weight(.semibold))
                                .foregroundStyle(Palette.ink)
                                .padding(.horizontal, 18)
                                .frame(minHeight: 44)
                                .background(Palette.paper, in: Capsule())
                                .buttonStyle(.plain)
                        }
                    }
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                }
                // A filter that is on says so in the list itself, with the way out beside it: the filled icon in
                // the corner was easy to miss, and the filter stays on across launches.
                if isFiltered && !days.isEmpty {
                    HStack(spacing: 10) {
                        Image(systemName: "line.3.horizontal.decrease").font(.footnote.weight(.semibold)).accessibilityHidden(true)
                        Text(filterWords).font(.subheadline.weight(.semibold))
                        Spacer(minLength: 8)
                        Button("Show everything") { kindFilter = ""; childFilter = "" }
                            .font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 12)
                            .frame(minHeight: 32)
                            .background(Palette.field, in: Capsule())
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                            .buttonStyle(.plain)
                    }
                    .foregroundStyle(Palette.ink)
                    .listRowBackground(Palette.paper)
                    .listRowInsets(EdgeInsets(top: 2, leading: 16, bottom: 2, trailing: 8))
                }
                ForEach(days) { group in
                    Section(header: SquiggleLabel(group.day.formatted(.dateTime.weekday(.wide).day().month(.wide))).textCase(nil)) {
                        ForEach(group.events) { event in
                            Button { looking = EditTarget(event: event) } label: {
                                EventRow(event: event)
                            }
                            .buttonStyle(.plain)
                            .listRowBackground(Palette.paper)
                            .listRowInsets(EdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16))
                            .alignmentGuide(.listRowSeparatorLeading) { _ in EventRow.iconWell + EventRow.gap }
                            .entrySwipeActions(event)
                            .accessibilityHint("Opens this entry")
                            if let pair = pairs[event.objectID] {
                                Button { asking = pair } label: {
                                    HStack(spacing: 8) {
                                        Text("These two may be the same").font(.footnote).foregroundStyle(Palette.muted)
                                        Spacer(minLength: 8)
                                        Text("Keep one").font(.footnote.weight(.semibold))
                                            .padding(.horizontal, 12)
                                            .frame(minHeight: 30)
                                            .background(Palette.field, in: Capsule())
                                    }
                                    .frame(minHeight: 44)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                .listRowBackground(Palette.paper)
                                .listRowInsets(EdgeInsets(top: 0, leading: 16 + EventRow.iconWell + EventRow.gap, bottom: 0, trailing: 16))
                                .alignmentGuide(.listRowSeparatorLeading) { _ in 0 }
                                .accessibilityHint("Asks which of the two entries above to keep")
                            }
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .softTopEdge()
            .background(Palette.sand)
            .navigationTitle("History")
            // A delete made here can be undone here, not only on Today.
            .safeAreaInset(edge: .bottom) {
                LastSavedRow(onlyDeleted: true)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 6)
                    .animation(.spring(duration: 0.4, bounce: 0), value: store.justDeleted?.deletedAt)
            }
            .sheet(item: $looking) { EntryDetailView(event: $0.event) }
            .confirmationDialog("Logged twice?", isPresented: Binding(get: { asking != nil }, set: { if !$0 { asking = nil } }),
                                titleVisibility: .visible, presenting: asking) { pair in
                // Keeping one deletes the other, which goes to Recently deleted like any delete.
                if store.canChange(pair.second) { Button("Keep \(Self.whose(pair.first))") { store.delete(pair.second) } }
                if store.canChange(pair.first) { Button("Keep \(Self.whose(pair.second))") { store.delete(pair.first) } }
                Button("Keep both") { store.keepBoth(pair.first, pair.second); changes &+= 1 }
                Button("Cancel", role: .cancel) {}
            } message: { pair in
                Text("\(Self.whose(pair.first)) and \(Self.whose(pair.second)) are for the same child within a few minutes.")
            }
            .task(id: "\(allEvents.count)|\(kindFilter)|\(filterChild?.id?.uuidString ?? "")|\(changes)") {
                days = makeDays()
                // The pair's question sits under whichever of the two is listed lower.
                let order = Dictionary(days.flatMap(\.events).enumerated().map { ($1.objectID, $0) }, uniquingKeysWith: { a, _ in a })
                pairs = Dictionary(store.possiblePairs(in: filtered).map { pair in
                    let lower = (order[pair.first.objectID] ?? 0) > (order[pair.second.objectID] ?? 0) ? pair.first : pair.second
                    return (lower.objectID, pair)
                }, uniquingKeysWith: { a, _ in a })
                sorted = true
            }
            // An entry changed or arrived: wait for the flurry to end, then sort once.
            .onReceive(NotificationCenter.default.publisher(for: .NSManagedObjectContextObjectsDidChange, object: store.context)
                .debounce(for: .seconds(0.4), scheduler: RunLoop.main)) { _ in changes &+= 1 }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        if children.count > 1 {
                            Picker("Who", selection: $childFilter) {
                                Text("Everyone").tag("")
                                ForEach(children) { child in
                                    Text(child.displayName).tag(child.id?.uuidString ?? "")
                                }
                            }
                        }
                        Picker("What", selection: $kindFilter) {
                            Text("Everything").tag("")
                            ForEach(EventKind.allCases) { kind in
                                Label { Text(kind.title) } icon: { Image(kind.iconName + "-plain") }.tag(kind.rawValue)
                            }
                        }
                        if isFiltered {
                            Button("Clear filters") { kindFilter = ""; childFilter = "" }
                        }
                    } label: {
                        Image(systemName: isFiltered ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle")
                    }
                    .accessibilityLabel(isFiltered ? "Filter, on" : "Filter")
                }
            }
        }
    }
}

struct EventRow: View {
    @ObservedObject var event: Event
    @Environment(\.dynamicTypeSize) private var textSize

    /// The same space above and below, everywhere a row is used.
    static let verticalPadding: CGFloat = 13
    nonisolated static let iconWell: CGFloat = 44
    nonisolated static let gap: CGFloat = 14

    var body: some View {
        HStack(alignment: .center, spacing: Self.gap) {
            EntryIcon(event: event, size: 24)
                .frame(width: Self.iconWell, height: Self.iconWell)
                .background(Palette.field, in: Circle())
            VStack(alignment: .leading, spacing: 6) {
                Text(event.summary)
                    .font(.body.weight(.medium))
                    .fixedSize(horizontal: false, vertical: true)
                // Who it was for, then quietly who logged it.
                HStack(alignment: .center, spacing: 8) {
                    ForEach(event.sortedChildren) { ChildChip(child: $0) }
                    if let who = event.loggedBy, !who.isEmpty {
                        Text("by \(who)").font(.footnote).foregroundStyle(Palette.muted).lineLimit(1)
                    } else if event.loggedByID?.hasPrefix(FamilyStore.importPrefix) == true {
                        // The file does not say who logged it, so say where it came from.
                        Text("Imported").font(.footnote).foregroundStyle(Palette.muted).lineLimit(1)
                    }
                }
                if let note = event.note, !note.isEmpty {
                    Text(note).font(.footnote).foregroundStyle(Palette.muted).lineLimit(2)
                }
                // At the largest text sizes the time sits under the rest, not beside it.
                if textSize.isAccessibilitySize { when }
            }
            Spacer(minLength: 8)
            if !textSize.isAccessibilitySize { when }
        }
        .padding(.vertical, Self.verticalPadding)
        .contentShape(Rectangle())
    }

    /// The time it happened. A finished sleep shows when it began and ended.
    @ViewBuilder private var when: some View {
        if let at = event.startedAt {
            Group {
                if event.kind == .sleep, let end = event.endedAt {
                    VStack(alignment: textSize.isAccessibilitySize ? .leading : .trailing, spacing: 1) {
                        // A night is listed on the morning it ended, so a start on another day says which.
                        if Calendar.current.isDate(at, inSameDayAs: end) {
                            Text(at, style: .time)
                        } else {
                            Text(at.formatted(.dateTime.weekday(.abbreviated)) + " ") + Text(at, style: .time)
                        }
                        Text("to ") + Text(end, style: .time)
                    }
                    .accessibilityElement(children: .combine)
                } else {
                    Text(at, style: .time)
                }
            }
            .font(.subheadline).foregroundStyle(Palette.muted).monospacedDigit()
        }
    }
}
