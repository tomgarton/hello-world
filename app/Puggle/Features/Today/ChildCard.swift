import CoreData
import SwiftUI

/// How Today is laid out. "Children first" is the default (Tom, 15 November 2026): each child's card carries
/// their three facts and their other actions. "Shared tiles" is the earlier Today, kept as a choice.
enum TodayLayout: String, CaseIterable, Identifiable {
    case children, tiles
    var id: String { rawValue }
    var title: String { self == .children ? "Children first" : "Shared tiles" }
}

/// One of the three things asked most about a child: when they last fed, how long they have been awake or
/// asleep, and their last nappy or potty. Each is a button that logs the next one for that child.
struct ChildFact: Identifiable, Equatable {
    enum Kind: String { case fed, ate, awake, asleep, nappy, potty }
    let kind: Kind
    /// "1h 29m", or nil when there is nothing to count from.
    let value: String?
    /// For the potty, while the child still wears nappies: the time since the last nappy, shown small under it
    /// (Tom, 19 November 2026).
    var nappy: String? = nil

    var id: String { kind.rawValue }

    var label: String {
        switch kind {
        case .fed: "Fed"
        case .ate: "Ate"
        case .awake: "Awake"
        case .asleep: "Asleep"
        case .nappy: Terms.nappy
        case .potty: "Potty"
        }
    }

    /// The icon beside the label, from the app's own set.
    var icon: String {
        switch kind {
        case .fed: EventKind.bottle.iconName
        case .ate: EventKind.solids.iconName
        case .awake, .asleep: EventKind.sleep.iconName
        case .nappy: EventKind.nappy.iconName
        case .potty: EventKind.potty.iconName
        }
    }

    /// Which three facts a child has. A baby: fed, awake, nappy. An older child: awake, ate, and the potty or
    /// the nappy, whichever they use. Whether a child is "a baby" here follows milk: one who has had a bottle
    /// or a breastfeed in the last two days, or is under a year old and takes either.
    static func kinds(milk: Bool, potty: Bool, asleep: Bool) -> [Kind] {
        let sleep: Kind = asleep ? .asleep : .awake
        let last: Kind = potty ? .potty : .nappy
        // The same places for every child at every age, so a hand learns them once: food, then sleep, then the
        // nappy or potty (Tom, 20 November 2026). A baby's Fed becomes a toddler's Ate in the same box.
        return [milk ? .fed : .ate, sleep, last]
    }

    /// Whether the sleep button belongs on a child's card: while they are asleep, in the evening and at night,
    /// for a child who naps (a daytime sleep in the last two weeks), and for anyone under four, who mostly still
    /// nap whether or not anyone has logged it yet (Tom, 19 November 2026: it was missing for a two-and-a-half
    /// year old with no naps logged).
    static func offersSleep(asleep: Bool, hour: Int, napped: Bool, months: Int) -> Bool {
        asleep || hour >= 17 || hour < 7 || napped || months < 48
    }
}

extension FamilyStore {
    /// The three facts for a child's card.
    func facts(for child: Child, now: Date = .now, counting: Bool = true) -> [ChildFact] {
        let sleep = activeSleep(for: child)
        let feeds = [latest(.bottle, for: child), latest(.breastfeed, for: child)].compactMap { $0?.startedAt }
        let lastFeed = feeds.max()
        let takesMilk = child.uses(.bottle) || child.uses(.breastfeed)
        let milk = takesMilk && (child.ageMonths < 12 || (lastFeed.map { now.timeIntervalSince($0) < 2 * 86400 } ?? false))
        // The potty for a child who is training; the nappy for everyone else.
        let potty = child.pottyTraining && child.uses(.potty)
        func since(_ date: Date?) -> String? {
            guard counting, let date else { return nil }
            return Elapsed.short(seconds: max(now.timeIntervalSince(date), 0))
        }
        return ChildFact.kinds(milk: milk, potty: potty, asleep: sleep != nil).map { kind in
            switch kind {
            case .fed: ChildFact(kind: kind, value: since(lastFeed))
            case .ate: ChildFact(kind: kind, value: since(latest(.solids, for: child)?.startedAt))
            case .awake: ChildFact(kind: kind, value: since(lastWoke(for: child)))
            case .asleep:
                ChildFact(kind: kind, value: counting ? sleep.flatMap { event in
                    event.startedAt.map { Elapsed.short(seconds: event.asleepSeconds(from: $0, to: now)) }
                } : nil)
            case .nappy: ChildFact(kind: kind, value: since(latest(.nappy, for: child)?.startedAt))
            case .potty:
                ChildFact(kind: kind, value: since(latest(.potty, for: child)?.startedAt),
                          nappy: child.uses(.nappy) ? (since(latest(.nappy, for: child)?.startedAt) ?? "–") : nil)
            }
        }
    }
}

/// A child's card on Today, children first: who they are, the sleep button if they nap, their three facts as
/// buttons, one line for what comes next, and a plus that opens the rest of their actions in place.
struct ChildCard: View {
    @EnvironmentObject private var store: FamilyStore
    @ObservedObject var child: Child
    /// Whether this child's other actions are showing inside the card.
    let open: Bool
    /// With one child there is no plus: their actions sit open under the card.
    let hasPlus: Bool
    let onOpenDay: () -> Void
    let onToggle: () -> Void
    /// Log this for this child.
    let onLog: (EventKind) -> Void
    let onPastSleep: () -> Void
    /// Open a running timer or the last entry to change it.
    let onEdit: (EditTarget) -> Void
    /// Looking after in the card: log one of its items for this child, and open how often.
    var onCare: (CareItem) -> Void = { _ in }
    var onCareSettings: () -> Void = {}
    @AppStorage(Setting.justLog) private var justLog = false
    @State private var backToSleep: Event?
    /// Set when "Back to sleep?" was asked from "Fell asleep 5 minutes ago": how long ago.
    @State private var backToSleepMinutes: Int?
    /// Asking whether a feed is a bottle or a breastfeed.
    @State private var askingFeed = false
    /// The day's milk and the tin's table, behind the milk line.
    @State private var showingMilk = false
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        // Ticks so the facts stay current.
        TimelineView(.periodic(from: .now, by: 15)) { context in
            card(now: context.date)
        }
        .confirmationDialog("Back to sleep?",
                            isPresented: Binding(get: { backToSleep != nil }, set: { if !$0 { backToSleep = nil } }),
                            titleVisibility: .visible, presenting: backToSleep) { sleep in
            Button("Carry on the same sleep") {
                store.resumeSleep(sleep, at: backToSleepMinutes.map { Date.now.addingTimeInterval(Double(-$0) * 60) } ?? .now)
            }
            Button("Start a new sleep") {
                if let minutes = backToSleepMinutes { store.quickFellAsleep(minutesAgo: minutes, for: child) } else { store.startSleep(for: child) }
            }
            Button("Cancel", role: .cancel) {}
        } message: { sleep in
            let woke = (sleep.endedAt ?? .now).formatted(date: .omitted, time: .shortened)
            Text("\(child.displayName) woke at \(woke). Carry on to keep the night as one sleep.")
        }
    }

    private func card(now: Date) -> some View {
        let sleep = store.activeSleep(for: child)
        let asleep = sleep != nil
        let quiet = asleep ? Palette.moon.opacity(0.85) : Palette.muted
        let big = textSize.isAccessibilitySize
        let facts = store.facts(for: child, now: now, counting: !justLog)
        let inCards = TodayTrial.careInCards
        let nextUnderName = inCards ? nextLine(now: now, asleep: asleep) : nil
        let showsSleep = store.canLog && ChildFact.offersSleep(asleep: asleep, hour: Room.hourNow, napped: store.lastNap(for: child, now: now) != nil, months: child.ageMonths)
        return VStack(alignment: .leading, spacing: 10) {
            let top = big ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10)) : AnyLayout(HStackLayout(spacing: 8))
            top {
                Button(action: onOpenDay) {
                    HStack(spacing: 10) {
                        ChildAvatar(child: child, size: 40)
                        VStack(alignment: .leading, spacing: 1) {
                            ViewThatFits(in: .horizontal) {
                                HStack(spacing: 6) {
                                    Text(child.displayName).font(.headline)
                                    Text("·").foregroundStyle(quiet)
                                    Text(child.ageText).foregroundStyle(quiet)
                                }
                                VStack(alignment: .leading, spacing: 0) {
                                    Text(child.displayName).font(.headline)
                                    Text(child.ageText).font(.subheadline).foregroundStyle(quiet)
                                }
                            }
                            .lineLimit(1)
                            // What comes next sits here, under the name, beside the sleep button.
                            if let next = nextUnderName {
                                Text(next.text)
                                    .font(.footnote)
                                    .foregroundStyle(quiet)
                                    .monospacedDigit()
                                    .lineLimit(big ? nil : 2)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            if MilkPlace.now == .underName, !justLog, let milk = MilkDay(child: child, store: store, now: now)?.short(today: true) {
                                Text(milk)
                                    .font(.footnote)
                                    .foregroundStyle(quiet)
                                    .monospacedDigit()
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            if inCards, ChipMark.now == .underName {
                                let due = store.careChips(for: child, now: now).filter(\.pastUsual).map(\.item.chipName)
                                if !due.isEmpty {
                                    Text(due.joined(separator: ", ") + " about due")
                                        .font(.footnote)
                                        .foregroundStyle(quiet)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                        }
                        Spacer(minLength: 0)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityElement(children: .combine)
                .accessibilityHint("Shows \(child.displayName)'s day so far")
                if showsSleep { sleepButton(now: now, sleep: sleep) }
                if hasPlus && store.canLog { plus(asleep: asleep) }
            }
            let row = big ? AnyLayout(VStackLayout(spacing: 8)) : AnyLayout(HStackLayout(spacing: 8))
            row {
                ForEach(facts) { fact in factButton(fact, sleep: sleep, asleep: asleep, quiet: quiet) }
            }
            .fixedSize(horizontal: false, vertical: true)
            // What comes next, and the milk today: a line each, led by its activity's icon (Tom, 19 November 2026).
            let extras = [underLine(now: now, asleep: asleep),
                          // Milk from bottles today, beside what the tin suggests. Only once there has been a bottle.
                          justLog || ![.line, .short, .bar, .pieces, .slots].contains(MilkPlace.now) ? nil
                              : MilkDay(child: child, store: store, now: now).flatMap { MilkPlace.now == .line ? $0.line : $0.short(today: true) }
                                  .map { (icon: EventKind.bottle.iconName, text: $0) }]
                .compactMap { $0 }
            if !extras.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(extras, id: \.text) { extra in
                        let line = HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Image(extra.icon + "-plain")
                                .renderingMode(.template)
                                .resizable()
                                .scaledToFit()
                                .frame(width: 13, height: 13)
                                .alignmentGuide(.firstTextBaseline) { $0[.bottom] - 1.5 }
                                .accessibilityHidden(true)
                            Text(extra.text)
                        }
                        // A feed that is running: its line opens the timers, as the Fed box does.
                        if store.canLog, extra.text.hasPrefix("Feeding"), store.activeFeed(for: child) != nil {
                            Button {
                                Haptics.tap()
                                onLog(.breastfeed)
                            } label: {
                                HStack(spacing: 4) {
                                    line
                                    Image(systemName: "chevron.right").font(.caption2.weight(.semibold)).accessibilityHidden(true)
                                }
                                .frame(minHeight: 28)
                                .contentShape(Rectangle().inset(by: -8))
                            }
                            .buttonStyle(PressStyle(scale: 0.97))
                            .accessibilityHint("Opens the feed timers")
                        } else if extra.icon == EventKind.bottle.iconName, !extra.text.hasPrefix("Feeding"), store.formulaGuide() != nil {
                            // The milk today: its line opens the day against the tin, and the tin's table.
                            Button {
                                Haptics.tap()
                                showingMilk = true
                            } label: {
                                HStack(spacing: 4) {
                                    line
                                    Image(systemName: "chevron.right").font(.caption2.weight(.semibold)).accessibilityHidden(true)
                                }
                                .frame(minHeight: 28)
                                .contentShape(Rectangle().inset(by: -8))
                            }
                            .buttonStyle(PressStyle(scale: 0.97))
                            .accessibilityHint("Shows the day's milk and the tin's table")
                        } else {
                            line
                        }
                    }
                }
                .sheet(isPresented: $showingMilk) { MilkSheet(child: child) }
                .font(.footnote)
                .foregroundStyle(quiet)
                .monospacedDigit()
                .padding(.horizontal, 2)
            }
            if MilkPlace.now == .bar, !justLog, let share = MilkDay(child: child, store: store, now: now).flatMap({ $0.drunk > 0 ? $0.share : nil }) {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(quiet.opacity(0.2))
                        Capsule().fill(quiet.opacity(0.8)).frame(width: max(6, geo.size.width * share))
                    }
                }
                .frame(height: 5)
                .padding(.horizontal, 2)
                .accessibilityHidden(true)
            }
            if [.pieces, .slots].contains(MilkPlace.now), !justLog, let milk = MilkDay(child: child, store: store, now: now), milk.drunk > 0, let guide = milk.guide {
                let whole = max(Double(guide.total), milk.drunk)
                let left = whole - milk.drunk
                // Pieces: one for each bottle, as wide as its share of the tin's day, then what is left in as many
                // even pieces as the tin has feeds still to come. Slots: the tin's feeds as even slots, filling across.
                let toCome = max(guide.most - milk.amounts.count, 1)
                let given: [(Double, Bool)] = milk.amounts.map { ($0, true) }
                let rest: [(Double, Bool)] = left > 0 ? Array(repeating: (left / Double(toCome), false), count: toCome) : []
                let slot = whole / Double(max(guide.most, 1))
                GeometryReader { geo in
                    if MilkPlace.now == .pieces {
                        HStack(spacing: 3) {
                            ForEach(Array((given + rest).enumerated()), id: \.offset) { _, piece in
                                Capsule().fill(quiet.opacity(piece.1 ? 0.8 : 0.2))
                                    .frame(width: max(4, (geo.size.width + 3) * piece.0 / whole - 3))
                            }
                        }
                    } else {
                        HStack(spacing: 3) {
                            ForEach(0..<max(guide.most, 1), id: \.self) { index in
                                let fill = min(max((milk.drunk - Double(index) * slot) / slot, 0), 1)
                                let width = max(4, (geo.size.width + 3) / Double(max(guide.most, 1)) - 3)
                                ZStack(alignment: .leading) {
                                    Capsule().fill(quiet.opacity(0.2))
                                    if fill > 0 { Capsule().fill(quiet.opacity(0.8)).frame(width: max(4, width * fill)) }
                                }
                                .frame(width: width)
                            }
                        }
                    }
                }
                .frame(height: 6)
                .padding(.horizontal, 2)
                .contentShape(Rectangle().inset(by: -8))
                .onTapGesture { showingMilk = true }
                .accessibilityHidden(true)
            }
            // This child's Looking after, as chips at the foot of their card.
            if inCards {
                let all = store.careChips(for: child, now: now)
                let chips = ChipRow.oneRow ? all.dueAndBookedFirst
                    : (ChipMark.now == .first ? all.filter(\.pastUsual) + all.filter { !$0.pastUsual } : all)
                let milkChip = MilkPlace.now == .chip && !justLog ? MilkDay(child: child, store: store, now: now)?.short(today: false) : nil
                if !chips.isEmpty || milkChip != nil {
                    let oneRow = ChipRow.oneRow
                    if ChipRow.divider {
                        Rectangle().fill(quiet.opacity(0.22)).frame(height: 1).padding(.horizontal, 2).accessibilityHidden(true)
                    }
                    let flow = oneRow ? AnyLayout(HStackLayout(spacing: 8)) : AnyLayout(FlowLayout(spacing: 8))
                    let row = flow {
                        if let milkChip {
                            HStack(spacing: 6) {
                                Image(EventKind.bottle.iconName + "-plain").renderingMode(.template).resizable().scaledToFit().frame(width: 15, height: 15)
                                Text("Milk").fontWeight(.semibold) + Text(" " + milkChip).foregroundStyle(quiet)
                            }
                            .font(.footnote)
                            .monospacedDigit()
                            .padding(.horizontal, 12)
                            .frame(minHeight: 36)
                            .background(asleep ? Color.white.opacity(0.06) : Color.clear, in: Capsule())
                            .overlay(Capsule().strokeBorder(quiet.opacity(0.35), lineWidth: 1))
                        }
                        ForEach(chips) { careChip($0, asleep: asleep, quiet: quiet) }
                    }
                    if oneRow {
                        // One row that scrolls sideways, running to the card's edges so a cut-off chip shows there is more.
                        // The row fades out at the card's edges, so a chip slides under them and is not cut off.
                        ScrollView(.horizontal, showsIndicators: false) { row.padding(.horizontal, 14) }
                            .mask {
                                HStack(spacing: 0) {
                                    LinearGradient(colors: [.clear, .black], startPoint: .leading, endPoint: .trailing).frame(width: 14)
                                    Color.black
                                    LinearGradient(colors: [.black, .clear], startPoint: .leading, endPoint: .trailing).frame(width: 28)
                                }
                            }
                            .padding(.horizontal, -14)
                    } else {
                        row
                    }
                }
            }
            if open && store.canLog {
                ChildActions(child: child, facts: facts.map(\.kind), inside: true, asleep: asleep, onLog: onLog, onPastSleep: onPastSleep)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .foregroundStyle(asleep ? Palette.fixedPaper : Palette.ink)
        .background(asleep ? Palette.night : Palette.paper, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .animation(.easeInOut(duration: 0.35), value: asleep)
        .modifier(CardSeen(child: child.objectID))
    }

    /// A medicine that is due comes first; then a feed running; then what comes next, until its time has passed.
    private func underLine(now: Date, asleep: Bool) -> (icon: String, text: String)? {
        if let due = ReminderStore.shared.due(for: child, in: store, now: now).map({ "Due · \($0)" }) ?? store.nextDoseLine(for: child, now: now) {
            return (EventKind.medicine.iconName, due)
        }
        if let feed = store.activeFeed(for: child) {
            let icon = feed.kind.iconName
            guard !justLog else { return (icon, "Feeding") }
            guard let side = feed.runningSide else { return (icon, "Feeding · Paused") }
            return (icon, "Feeding · \(side) · \(Elapsed.minutes(feed.feedSeconds(side, now: now)))")
        }
        // What comes next is under the child's name; in the older Today it is here.
        return TodayTrial.careInCards ? nil : nextLine(now: now, asleep: asleep)
    }

    /// What comes next, until its time has passed.
    private func nextLine(now: Date, asleep: Bool) -> (icon: String, text: String)? {
        guard !justLog, !asleep, let next = NextUp.soonest(for: child, now: now), next.at > now else { return nil }
        let icon = switch next.kind {
        case .feed: EventKind.bottle.iconName
        case .sleep: EventKind.sleep.iconName
        case .nappy: EventKind.nappy.iconName
        }
        return (icon, next.line)
    }

    private func factButton(_ fact: ChildFact, sleep: Event?, asleep: Bool, quiet: Color) -> some View {
        let box = RoundedRectangle(cornerRadius: 14, style: .continuous)
        let face = VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Image(fact.icon + "-plain")
                    .renderingMode(.template)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 13, height: 13)
                    .accessibilityHidden(true)
                Text(fact.label).font(.caption.weight(.semibold))
            }
            .foregroundStyle(quiet)
            // "Just logging" counts nothing, so the box is only the way in.
            if !justLog {
                Text(fact.value ?? "–")
                    .font(.headline)
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .contentTransition(.numericText())
                if fact.kind == .fed, MilkPlace.now == .inFed, let milk = MilkDay(child: child, store: store)?.short(today: false) {
                    Text(milk)
                        .font(.caption2)
                        .monospacedDigit()
                        .foregroundStyle(quiet)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                // Still in nappies while learning the potty: the last nappy, small, under it.
                if let nappy = fact.nappy {
                    HStack(spacing: 4) {
                        Image(EventKind.nappy.iconName + "-plain")
                            .renderingMode(.template)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 11, height: 11)
                        Text(nappy).monospacedDigit()
                    }
                    .font(.caption2)
                    .foregroundStyle(quiet)
                    .lineLimit(1)
                }
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        // As tall as the tallest in the row, its label at the top, so a potty box with a nappy line under it
        // does not stand taller than the others.
        .frame(maxWidth: .infinity, minHeight: 44, maxHeight: .infinity, alignment: .topLeading)
        .background(asleep ? Color.white.opacity(0.12) : Palette.field, in: box)
        .contentShape(box)
        // Both kinds of milk: the fact asks which.
        let feeds = [EventKind.bottle, .breastfeed].filter { child.uses($0) }
        return Group {
            if !store.canLog {
                face
            } else if fact.kind == .fed, feeds.count > 1, store.activeFeed(for: child) == nil, TodayTrial.careInCards {
                // A menu that opens on a tap also opens on a hold, so the hold never reached its own
                // menu. Here the tap asks which kind of feed in a dialog, and the hold is free.
                Button {
                    Haptics.tap()
                    askingFeed = true
                } label: { face }
                .buttonStyle(PressStyle(scale: 0.96))
                .confirmationDialog("\(child.displayName)'s feed", isPresented: $askingFeed, titleVisibility: .visible) {
                    ForEach(feeds) { kind in Button(kind.title) { onLog(kind) } }
                    Button("Cancel", role: .cancel) {}
                }
            } else if fact.kind == .fed, feeds.count > 1, store.activeFeed(for: child) == nil {
                Menu {
                    ForEach(feeds) { kind in
                        Button { onLog(kind) } label: { Label { Text(kind.title) } icon: { Image(kind.iconName + "-plain") } }
                    }
                } label: { face }
            } else {
                Button {
                    Haptics.tap()
                    tapped(fact, sleep: sleep, feeds: feeds)
                } label: { face }
                .buttonStyle(PressStyle(scale: 0.96))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken(fact))
        .accessibilityHint(store.canLog ? hint(fact) : "")
        .accessibilityAddTraits(store.canLog ? .isButton : [])
        // Touch and hold the Nappy or Potty fact to move between them: that is the older Today. Now each fact has a short menu
        // of its own, headed with the child's name so it is plain who it saves for. A shortcut only: everything
        // in it is also reached by tapping.
        .contextMenu {
            if store.canLog {
                if TodayTrial.careInCards {
                    if let title = menuTitle(fact) { Section(title) { quickMenu(fact, sleep: sleep) } }
                } else if fact.kind == .nappy || fact.kind == .potty {
                    pottySwitch
                }
            }
        }
        .accessibilityActions {
            if store.canLog {
                if TodayTrial.careInCards {
                    quickMenu(fact, sleep: sleep)
                } else if fact.kind == .nappy || fact.kind == .potty {
                    pottySwitch
                }
            }
        }
    }

    /// "Ollie's nappy": whose it is, at the top of the menu. Nil for a fact with no menu.
    private func menuTitle(_ fact: ChildFact) -> String? {
        let name = child.displayName
        return switch fact.kind {
        case .nappy: "\(name)'s \(Terms.nappyLower)"
        case .potty: "\(name)'s potty"
        case .fed: "\(name)'s feed"
        case .awake, .asleep: "\(name)'s sleep"
        case .ate: nil
        }
    }

    /// A save from a menu: the same acknowledgement as saving from a sheet, and only if something was saved.
    private func quick(_ save: () -> Event?) {
        if save() != nil { Haptics.success() }
    }

    /// The touch-and-hold menu for one fact. What saves at once goes through the store's quick saves, which leave an
    /// Undo on Today. Never a medicine, a vaccination, a temperature or a weight.
    @ViewBuilder private func quickMenu(_ fact: ChildFact, sleep: Event?) -> some View {
        switch fact.kind {
        case .nappy:
            Button("Wet") { quick { store.quickNappy("Wet", for: child) } }
            Button("Dirty") { quick { store.quickNappy("Dirty", for: child) } }
            Button("Wet and dirty") { quick { store.quickNappy("Both", for: child) } }
            if let last = store.latest(.nappy, for: child) {
                Divider()
                Button { onEdit(EditTarget(event: last)) } label: { Label("Change the last \(Terms.nappyLower)", systemImage: "pencil") }
            }
            Divider()
            pottySwitch
        case .potty:
            pottySwitch
        case .fed:
            if let bottle = store.lastBottle(for: child) {
                Button("Same bottle again, \(Units.volume(bottle.amountML))") { quick { store.quickSameBottle(for: child) } }
            }
            if child.uses(.breastfeed), store.activeFeed(for: child) == nil {
                Button("Start breastfeed, left") { quick { store.quickBreastfeed("Left", for: child) } }
                Button("Start breastfeed, right") { quick { store.quickBreastfeed("Right", for: child) } }
            }
            let feeds = [store.latest(.bottle, for: child), store.latest(.breastfeed, for: child)].compactMap { $0 }
            if let last = feeds.max(by: { ($0.startedAt ?? .distantPast) < ($1.startedAt ?? .distantPast) }) {
                Divider()
                Button {
                    // A feed that is running opens its timers, as tapping does.
                    if last.isRunningFeed { onLog(.breastfeed) } else { onEdit(EditTarget(event: last)) }
                } label: { Label("Change the last feed", systemImage: "pencil") }
            }
        case .awake:
            ForEach(store.fellAsleepChoices(for: child), id: \.self) { minutes in
                Button("Fell asleep \(minutes) minutes ago") { fellAsleep(minutes) }
            }
            if let last = store.latest(.sleep, for: child) {
                Divider()
                Button { onEdit(EditTarget(event: last)) } label: { Label("Change the last sleep", systemImage: "pencil") }
            }
        case .asleep:
            ForEach(store.wokeChoices(for: child), id: \.self) { minutes in
                Button("Woke up \(minutes) minutes ago") { quick { store.quickWoke(minutesAgo: minutes, for: child) } }
            }
            if let sleep {
                Divider()
                Button { onEdit(EditTarget(event: sleep, endingSleep: !store.canChange(sleep))) } label: { Label("Change this sleep", systemImage: "pencil") }
            }
        case .ate:
            EmptyView()
        }
    }

    /// At night, soon after waking, the sleep button asks whether this is the same sleep carrying on. So does this.
    private func fellAsleep(_ minutes: Int) {
        if let last = store.recentNightSleep(for: child) {
            backToSleepMinutes = minutes
            backToSleep = last
        } else {
            quick { store.quickFellAsleep(minutesAgo: minutes, for: child) }
        }
    }

    /// One Looking after chip: its icon, its name, and how long since or when it is booked. It ends
    /// "· due" when it has gone a while past its usual gap; never "overdue", never red.
    private func careChip(_ chip: CareChip, asleep: Bool, quiet: Color) -> some View {
        let item = chip.item
        let icon: Image = item.iconIsAsset ? Image(item.icon + "-plain")
            : (CareItem.ownAssets[item.icon].map { Image($0 + "-plain") } ?? Image(systemName: item.icon))
        let mark = chip.pastUsual ? ChipMark.now : .none
        let tinted = mark == .tint || mark == .wordAndTint
        let after: String = switch mark {
        case .word, .wordAndTint: " · due"
        case .both: chip.gap.map { ", usually " + $0.text.lowercased().replacingOccurrences(of: "every ", with: "") } ?? ""
        default: ""
        }
        let face = HStack(spacing: 6) {
            if mark == .dot {
                Circle().fill(Palette.wattle).frame(width: 7, height: 7)
            }
            if mark == .clock {
                Image(systemName: "clock").font(.caption2.weight(.semibold)).foregroundStyle(Palette.wattle)
            }
            icon.renderingMode(.template).resizable().scaledToFit().frame(width: 15, height: 15)
            Text(item.chipName).fontWeight(.semibold) + Text(" " + chip.text + after).foregroundStyle(quiet)
        }
        .font(.footnote)
        .padding(.horizontal, 12)
        .frame(minHeight: 36)
        .background(tinted ? Palette.wattle.opacity(asleep ? 0.22 : 0.28) : (asleep ? Color.white.opacity(0.06) : Color.clear), in: Capsule())
        .overlay(Capsule().strokeBorder(tinted ? Palette.wattle.opacity(0.7) : quiet.opacity(0.35), lineWidth: 1))
        .contentShape(Capsule().inset(by: -4))
        let name = child.displayName
        return Group {
            if store.canLog {
                Button {
                    Haptics.tap()
                    // A booked visit opens as itself, where it can be changed or marked as done.
                    if let visit = chip.booked { onEdit(EditTarget(event: visit)) } else { onCare(item) }
                } label: { face }
                .buttonStyle(PressStyle(scale: 0.96))
            } else {
                face
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(name), \(item.name.lowercased()), \(chip.text.lowercased())"
                            + (chip.pastUsual ? chip.gap.map { ", usually \($0.text.lowercased())" } ?? "" : ""))
        .accessibilityHint(store.canLog ? (chip.booked == nil ? "Logs \(item.name.lowercased())" : "Opens the booking") : "")
        .accessibilityAddTraits(store.canLog ? .isButton : [])
        .contextMenu {
            if store.canLog { Section("\(name)'s \(item.name.lowercased())") { careMenu(chip) } }
        }
        .accessibilityActions {
            if store.canLog { careMenu(chip) }
        }
    }

    @ViewBuilder private func careMenu(_ chip: CareChip) -> some View {
        if let visit = chip.booked {
            Button { onEdit(EditTarget(event: visit)) } label: { Label("Change the booking", systemImage: "pencil") }
        } else {
            Button("Done now") { quick { store.quickCare(chip.item, for: child) } }
            Button("Done earlier…") { onCare(chip.item) }
        }
        Divider()
        Button(action: onCareSettings) {
            Text("How often")
            if let gap = chip.gap { Text(gap.text) }
        }
    }

    /// Start or stop potty training for this child, from their card.
    @ViewBuilder private var pottySwitch: some View {
        if child.pottyTraining {
            Button { Haptics.tap(); store.setPottyTraining(false, for: child) } label: {
                Label { Text("Stop potty training") } icon: { Image(EventKind.nappy.iconName + "-plain") }
            }
        } else {
            Button { Haptics.tap(); store.setPottyTraining(true, for: child) } label: {
                Label { Text("Start potty training") } icon: { Image(EventKind.potty.iconName + "-plain") }
            }
        }
    }

    private func tapped(_ fact: ChildFact, sleep: Event?, feeds: [EventKind]) {
        switch fact.kind {
        case .fed: onLog(store.activeFeed(for: child) != nil ? .breastfeed : (feeds.first ?? .bottle))
        case .ate: onLog(.solids)
        case .nappy: onLog(.nappy)
        case .potty: onLog(.potty)
        case .awake: onPastSleep()
        // Opens with "Still asleep" on, as History does: it used to open set to wake now, so saving without a
        // change ended the sleep (review, 4 December 2026). A helper who did not start it may only set the wake time.
        case .asleep: if let sleep { onEdit(EditTarget(event: sleep, endingSleep: !store.canChange(sleep))) }
        }
    }

    private func spoken(_ fact: ChildFact) -> String {
        let name = child.displayName
        guard let value = fact.value else { return "\(name), \(fact.label.lowercased())" }
        return switch fact.kind {
        case .fed: "\(name) fed \(value) ago"
        case .ate: "\(name) ate \(value) ago"
        case .awake: "\(name) has been awake \(value)"
        case .asleep: "\(name) has been asleep \(value)"
        case .nappy: "\(name)'s last \(Terms.nappyLower) was \(value) ago"
        case .potty: "\(name)'s last potty was \(value) ago" + (fact.nappy.map { $0.contains(where: \.isNumber) ? ", last \(Terms.nappyLower) \($0) ago" : ", no \(Terms.nappyLower) logged" } ?? "")
        }
    }

    private func hint(_ fact: ChildFact) -> String {
        switch fact.kind {
        case .fed: "Logs a feed"
        case .ate: "Logs a meal"
        case .awake: "Adds a sleep"
        case .asleep: "Sets when they woke"
        case .nappy: "Logs a \(Terms.nappyLower)"
        case .potty: fact.nappy == nil ? "Logs the potty" : "Logs the potty or a \(Terms.nappyLower)"
        }
    }

    private func plus(asleep: Bool) -> some View {
        Button {
            Haptics.tap()
            onToggle()
        } label: {
            Image(systemName: "plus")
                .font(.body.weight(.semibold))
                .rotationEffect(.degrees(open ? 45 : 0))
                .frame(width: 44, height: 44)
                .foregroundStyle(asleep ? Palette.fixedPaper : Palette.ink)
                .background(asleep ? Color.white.opacity(0.12) : Palette.field, in: Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(open ? "Close \(child.displayName)'s other actions" : "More to log for \(child.displayName)")
    }

    /// The last sleep started from a card, and when, so a tap that follows the cards changing places can be told apart.
    private static var lastSleepStart: (child: NSManagedObjectID, at: Date)?
    private static let strayTapWindow: TimeInterval = 1.2

    private func sleepButton(now: Date, sleep: Event?) -> some View {
        let name = child.displayName
        let asleep = sleep != nil
        // For the first minute a stray tap can be taken back without leaving an entry.
        let justStarted = sleep?.startedAt.map { now.timeIntervalSince($0) < 60 } ?? false
        let title = !asleep ? "Start sleep" : (justStarted ? "Cancel" : "Woke up")
        let spoken = !asleep ? "Start \(name)'s sleep" : (justStarted ? "Cancel \(name)'s sleep" : "\(name) woke up")
        return Button {
            // The button does what it said when it was pressed: "Cancel" takes the sleep back even if the
            // minute ran out between the last redraw and the tap.
            if store.activeSleep(for: child) != nil {
                if justStarted {
                    store.cancelSleep(for: child)
                } else {
                    store.endSleep(for: child)
                }
                return
            }
            // Starting a sleep moves that child's card to the top, which puts another child's "Start sleep"
            // where the thumb just was. A second tap that lands there straight away is not meant for them.
            if let last = Self.lastSleepStart, last.child != child.objectID,
               Date.now.timeIntervalSince(last.at) < Self.strayTapWindow { return }
            if let last = store.recentNightSleep(for: child) {
                backToSleepMinutes = nil
                backToSleep = last
            } else {
                store.startSleep(for: child)
                Self.lastSleepStart = (child.objectID, .now)
            }
        } label: {
            HStack(spacing: 6) {
                DrawnSymbol(name: !asleep ? "moon" : (justStarted ? "arrow.uturn.backward" : "sun.max"))
                    .accessibilityHidden(true)
                Text(title)
            }
            .animation(.default, value: title)
            .font(.subheadline.weight(.semibold))
            .lineLimit(1)
            .padding(.horizontal, 14)
            .frame(minHeight: 44)
            .foregroundStyle(asleep ? Palette.fixedInk : Palette.ink)
            .glassControl(Capsule(), fallback: Palette.field, tint: asleep ? Palette.moon : nil)
        }
        .buttonStyle(.plain)
        .fixedSize()
        .accessibilityLabel(spoken)
        .sensoryFeedback(trigger: asleep) { _, _ in Haptics.isOn ? .success : nil }
    }
}

/// Everything else that can be logged for one child: inside their card when the plus is open, or under the
/// card as larger tiles when they are the only child.
struct ChildActions: View {
    /// Whether the grid holds a Start or Stop potty tile. See where it is read.
    static let pottySwitchInGrid = false
    /// Whether the plus opens a sheet in place of the grid in the card. Tom chose the sheet after seeing the
    /// two side by side (23 November 2026). The grid is kept: launch with "-debugPlusGrid 1" to see it.
    static var asSheet: Bool { !UserDefaults.standard.bool(forKey: "debugPlusGrid") }
    /// One plus for the family, on the greeting's line, in place of a plus on each card. Tom chose it on
    /// 7 December 2026, with the children along the top of its sheet (1). Kept: the plus on each card, launch
    /// with "-debugCardPlus 1" (0 here); and a sheet that asks which child first, "-debugOnePlus 2".
    static var onePlus: Int {
        if UserDefaults.standard.bool(forKey: "debugCardPlus") { return 0 }
        return UserDefaults.standard.integer(forKey: "debugOnePlus") == 2 ? 2 : 1
    }
    @EnvironmentObject private var store: FamilyStore
    @ObservedObject var child: Child
    /// The facts on the card, which already log their own kind.
    let facts: [ChildFact.Kind]
    /// Inside a card: four across and small. Under a lone child's card: three across, as tiles.
    let inside: Bool
    var asleep = false
    /// Every child at once, from "Both" on the family's plus: only what they all use, and no past sleep,
    /// which is one child's. Empty for one child.
    var together: [Child] = []
    let onLog: (EventKind) -> Void
    let onPastSleep: () -> Void
    @Environment(\.dynamicTypeSize) private var textSize

    private static let order: [EventKind] = [.bottle, .breastfeed, .solids, .nappy, .potty, .pump, .weight,
                                             .medicine, .temperature, .vaccination, .milestone, .care, .note]

    /// Never offered for several children at once: a medicine or a vaccination is one child's, with their own
    /// dose, and a temperature or a weight is a reading of one child. Under "Both" they are not there; choose
    /// a child to log one (Tom, 7 December 2026).
    static let oneChildOnly: Set<EventKind> = [.medicine, .vaccination, .temperature, .weight]

    /// What every one of these children uses, in the usual order, without what is one child's only.
    static func kinds(shared children: [Child]) -> [EventKind] {
        order.filter { kind in !oneChildOnly.contains(kind) && children.allSatisfy { $0.uses(kind) } }
    }

    private var kinds: [EventKind] {
        together.isEmpty ? Self.kinds(for: child, facts: facts) : Self.kinds(shared: together)
    }

    /// Who an entry from here is for, as spoken.
    private var whose: String {
        together.isEmpty ? child.displayName : (together.count == 2 ? "both" : "everyone")
    }

    /// What the card's facts leave out, in the usual order.
    static func kinds(for child: Child, facts: [ChildFact.Kind]) -> [EventKind] {
        var covered: Set<EventKind> = []
        if facts.contains(.fed) { covered.formUnion([.bottle, .breastfeed]) }
        if facts.contains(.ate) { covered.insert(.solids) }
        if facts.contains(.nappy) { covered.insert(.nappy) }
        if facts.contains(.potty) { covered.insert(.potty) }
        return order.filter { child.uses($0) && !covered.contains($0) }
    }

    var body: some View {
        let columns = textSize.isAccessibilitySize ? 1 : (inside ? 4 : 3)
        let shape = RoundedRectangle(cornerRadius: inside ? 14 : 22, style: .continuous)
        let ground = inside ? (asleep ? Color.white.opacity(0.12) : Palette.field) : Palette.card
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: columns), spacing: 8) {
            ForEach(kinds) { kind in
                Button {
                    Haptics.tap()
                    onLog(kind)
                } label: {
                    face(title(kind), shape: shape, ground: ground) { icon(kind) }
                }
                .buttonStyle(PressStyle(scale: 0.96))
                // The pump is the parent's own, and "looking after" reads oddly after "log".
                .accessibilityLabel(kind == .pump ? "Log a pump" : kind == .care ? "Looking after, for \(whose)" : "Log \(title(kind).lowercased()) for \(whose)")
            }
            if together.isEmpty {
                Button {
                    Haptics.tap()
                    onPastSleep()
                } label: {
                    face("Past sleep", shape: shape, ground: ground) { icon(.sleep) }
                }
                .buttonStyle(PressStyle(scale: 0.96))
                .accessibilityLabel("Add a past sleep for \(child.displayName)")
            }
            // From about 18 months: move between the nappy and the potty in one tap (Tom, 20 November 2026).
            // Taken out of this grid on 23 November 2026: among the things to log it read as an entry, but it
            // changes a setting. The switch is on the child's page and on a long press of the Nappy or Potty
            // tile. Kept here, off, in case it comes back.
            if Self.pottySwitchInGrid, together.isEmpty, store.canLog, child.ageMonths >= 18 || child.pottyTraining {
                Button {
                    Haptics.tap()
                    store.setPottyTraining(!child.pottyTraining, for: child)
                } label: {
                    face(child.pottyTraining ? "Stop potty" : "Start potty", shape: shape, ground: ground) {
                        icon(child.pottyTraining ? .nappy : .potty)
                    }
                }
                .buttonStyle(PressStyle(scale: 0.96))
                .accessibilityLabel(child.pottyTraining ? "Stop potty training for \(child.displayName)" : "Start potty training for \(child.displayName)")
            }
        }
        .environment(\.iconChildColour, together.isEmpty ? Palette.childColour(child.colourIndex) : nil)
    }

    /// A sleeping child's card is in night colours whatever the phone's appearance, so the icons on it take
    /// their dark drawing: a pale line. In light they were drawn in dark ink on the dark card (Tom, 16 November 2026).
    @Environment(\.colorScheme) private var scheme

    /// "Meal" for a child past weaning, as the log sheet and History say it.
    private func title(_ kind: EventKind) -> String {
        kind == .solids && (together.isEmpty ? child.eatsMeals : together.allSatisfy(\.eatsMeals)) ? "Meal" : kind.title
    }

    private func icon(_ kind: EventKind) -> some View {
        ActivityIcon(kind, size: inside ? 24 : 40)
            .environment(\.colorScheme, asleep && inside ? .dark : scheme)
    }

    private func face(_ title: String, shape: RoundedRectangle, ground: Color, @ViewBuilder icon: () -> some View) -> some View {
        VStack(spacing: 4) {
            icon()
            Text(title)
                .font(inside ? .caption.weight(.semibold) : .subheadline.weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .padding(.horizontal, 4)
        .frame(maxWidth: .infinity, minHeight: inside ? 64 : 92)
        .foregroundStyle(asleep && inside ? Palette.fixedPaper : Palette.ink)
        .background(ground, in: shape)
        .contentShape(shape)
    }
}

/// The plus as a sheet: everything that can be logged for one child, as large tiles. The card does not grow,
/// so nothing on Today moves. It lists the kinds on the card's facts too, so a meal or the potty is here.
struct MoreToLogSheet: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var child: Child
    /// Called with what to log; Today opens it once this sheet has gone.
    let onLog: (EventKind) -> Void
    let onPastSleep: () -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                ChildActions(child: child, facts: [], inside: false,
                             onLog: { onLog($0); dismiss() },
                             onPastSleep: { onPastSleep(); dismiss() })
                    .padding(16)
                    .measuredForSheet()
            }
            .background(Palette.sand)
            .navigationTitle("Log for \(child.displayName)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
            }
        }
        .fittedSheet()
    }
}

/// The family's plus as a sheet: the same tiles as `MoreToLogSheet`, for whichever child is chosen here.
/// Two ways to choose, for Tom to pick between: the children along the top, or a question first.
struct FamilyLogSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var textSize
    let children: [Child]
    /// True to ask which child before showing anything to log.
    let askFirst: Bool
    /// Called with what to log and for whom; Today opens it once this sheet has gone.
    let onLog: (EventKind, Child) -> Void
    let onPastSleep: (Child) -> Void
    /// Called with what to log for every child at once.
    let onLogAll: (EventKind) -> Void
    @State private var chosen: Child?
    /// "Both" is chosen: one entry for every child.
    @State private var all = false
    /// "Both" can be turned off in Settings (Tom, 7 December 2026).
    @AppStorage(Setting.logForAll) private var offersAll = true
    private var allTitle: String { children.count == 2 ? "Both" : "Everyone" }

    init(children: [Child], askFirst: Bool, opensOn: Child?,
         onLog: @escaping (EventKind, Child) -> Void, onPastSleep: @escaping (Child) -> Void,
         onLogAll: @escaping (EventKind) -> Void) {
        self.children = children
        self.askFirst = askFirst
        self.onLog = onLog
        self.onPastSleep = onPastSleep
        self.onLogAll = onLogAll
        _chosen = State(initialValue: askFirst ? nil : (opensOn ?? children.first))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if !askFirst { names }
                    if all, let first = children.first {
                        ChildActions(child: first, facts: [], inside: false, together: children,
                                     onLog: tapped, onPastSleep: {})
                    } else if let child = chosen {
                        ChildActions(child: child, facts: [], inside: false,
                                     onLog: tapped,
                                     onPastSleep: { onPastSleep(child); dismiss() })
                            .id(child.objectID)
                    } else {
                        whoFirst
                    }
                }
                .padding(16)
                .measuredForSheet()
            }
            .background(Palette.sand)
            .navigationTitle(all ? "Log for \(allTitle.lowercased())" : chosen.map { "Log for \($0.displayName)" } ?? "Log for")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
            }
        }
        .fittedSheet()
    }

    /// Who a tile's entry is for: the child chosen, or every child under "Both". A medicine, a vaccination,
    /// a temperature or a weight is never for more than one, whatever is showing: under "Both" it is for nobody,
    /// and nothing opens.
    static func people(for kind: EventKind, chosen: Child?, all: Bool, children: [Child]) -> [Child] {
        if all { return ChildActions.oneChildOnly.contains(kind) ? [] : children }
        return chosen.map { [$0] } ?? []
    }

    /// The sheet holds no kind of its own, only who is chosen, so changing to "Both" has nothing to carry over:
    /// who the entry is for is worked out at the tap.
    private func tapped(_ kind: EventKind) {
        let who = Self.people(for: kind, chosen: chosen, all: all, children: children)
        guard let first = who.first else { return }
        if who.count == 1 { onLog(kind, first) } else { onLogAll(kind) }
        dismiss()
    }

    /// The children along the top. A tap changes the tiles to that child's.
    private var names: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(children) { child in
                    let on = child == chosen && !all
                    Button {
                        Haptics.tap()
                        chosen = child
                        all = false
                    } label: {
                        HStack(spacing: 8) {
                            ChildAvatar(child: child, size: 30)
                            Text(child.displayName).font(.body.weight(.semibold))
                        }
                        .padding(.leading, 7)
                        .padding(.trailing, 16)
                        .frame(minHeight: 44)
                        .foregroundStyle(on ? Palette.sand : Palette.ink)
                        .background(on ? Palette.ink : Palette.card, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(on ? .isSelected : [])
                }
                if offersAll, children.count > 1 {
                    Button {
                        Haptics.tap()
                        all = true
                    } label: {
                        HStack(spacing: 8) {
                            // Their avatars, overlapping, so the chip reads like the names beside it (Tom, 7 December 2026).
                            HStack(spacing: -10) {
                                ForEach(Array(children.prefix(3).enumerated()), id: \.element.objectID) { index, child in
                                    ChildAvatar(child: child, size: 30)
                                        .overlay(Circle().strokeBorder(all ? Palette.ink : Palette.card, lineWidth: 2))
                                        .zIndex(Double(-index))
                                }
                            }
                            Text(allTitle).font(.body.weight(.semibold))
                        }
                        .padding(.leading, 7)
                        .padding(.trailing, 16)
                        .frame(minHeight: 44)
                            .foregroundStyle(all ? Palette.sand : Palette.ink)
                            .background(all ? Palette.ink : Palette.card, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(all ? .isSelected : [])
                }
            }
        }
        .scrollIndicators(.hidden)
    }

    /// The question first: which child.
    private var whoFirst: some View {
        let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
        return LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: textSize.isAccessibilitySize ? 1 : 2), spacing: 8) {
            ForEach(children) { child in
                Button {
                    Haptics.tap()
                    chosen = child
                } label: {
                    VStack(spacing: 6) {
                        ChildAvatar(child: child, size: 56)
                        VStack(spacing: 0) {
                            Text(child.displayName).font(.headline)
                            Text(child.ageTextFull).font(.subheadline).foregroundStyle(Palette.muted)
                        }
                    }
                    .frame(maxWidth: .infinity, minHeight: 128)
                    .foregroundStyle(Palette.ink)
                    .background(Palette.card, in: shape)
                    .contentShape(shape)
                }
                .buttonStyle(PressStyle(scale: 0.96))
                .accessibilityElement(children: .combine)
            }
        }
    }
}
