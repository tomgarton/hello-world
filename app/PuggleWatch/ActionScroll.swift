import SwiftUI
import WatchKit

extension Stop {
    /// The stops with the Next screen among them: above everything, as chosen, or (an option kept) first of
    /// what can be started, after anything running.
    static func shown(for child: WidgetSnapshot.Child) -> [Stop] {
        var stops = all(for: child)
        switch NextTrial.option {
        case "a": stops.insert(.next, at: 0)
        case "b": stops.insert(.next, at: stops.firstIndex { $0 != .feeding && $0 != .asleep } ?? stops.count)
        default: break
        }
        return stops
    }

    /// The page it is on: Start sleep turns into Asleep in its place.
    var slot: Stop { self == .asleep ? .sleep : self }

    /// Where the app opens: the first stop, but under the Next screen when that sits one turn above.
    static func home(for child: WidgetSnapshot.Child) -> Stop {
        (NextTrial.option == "a" ? all(for: child) : shown(for: child)).first ?? .sleep
    }
}

/// Each child as a scroll of actions, one to a screen, after Workout's list of exercises (Tom, 7 December 2026,
/// tried first as a web prototype). The crown turns between them; each shows its own fact ("Awake 1h 11m") and
/// has its buttons on the page, so a feed, a nappy or a bottle is one tap with no sheet. A sleep or feed that
/// is running is the first stop, and the rest are a turn away. The chart in the corner opens today's list and
/// the pages that were here before (Sleep today, Next, Last 14 days); the clock sets an earlier time.
///
/// The pages it replaces are kept (`PagedChild`): "Use the earlier layout" at the foot of the chart's sheet
/// goes back to them, and "-actionScroll 0" launches on them.
struct ScrollChild: View {
    let child: WidgetSnapshot.Child
    /// Whether this is the child showing: double tap is theirs only, and swiping away puts them back to the top.
    var selected = true
    /// The page last turned to, for whichever child. The others wait on theirs that goes with it, so swiping
    /// across stays on the same page (Tom, 22 December 2026).
    @Binding var place: Stop?
    /// Opens the overview, which `RootView` holds so that it can be swiped between children too.
    var openOverview: () -> Void = {}
    @AppStorage(Across.key) private var keeps = true
    @EnvironmentObject private var model: WatchModel
    @State private var stop: Stop
    /// An earlier time, set with the clock. It is for the action showing, so it goes when that is turned from.
    @State private var at: Date?
    @State private var choosingWhen = false
    @State private var choosingBottle = false
    /// The bottle's amount in millilitres, starting at the last one.
    @State private var bottle: Int
    @Environment(\.isLuminanceReduced) private var dimmed
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(child: WidgetSnapshot.Child, selected: Bool = true, place: Binding<Stop?>, openOverview: @escaping () -> Void = {}) {
        self.child = child
        self.selected = selected
        _place = place
        self.openOverview = openOverview
        let stops = Stop.shown(for: child)
        // For checking: "-previewStop nappy" opens on that stop.
        let asked = UserDefaults.standard.string(forKey: "previewStop").flatMap(Stop.init(rawValue:))
        let kept = Across.keeps ? place.wrappedValue?.nearest(in: stops) : nil
        _stop = State(initialValue: kept ?? asked.flatMap { stops.contains($0) ? $0 : nil } ?? Stop.home(for: child))
        _bottle = State(initialValue: child.lastBottleML ?? 120)
    }

    private var tint: Color { Tone.child(child.colourIndex) }
    /// Room for the dots that count the children, at the foot of the screen.
    private static let foot: CGFloat = 18
    private var ounces: Bool { model.snapshot?.ounces == true }

    var body: some View {
        let stops = Stop.shown(for: child)
        NavigationStack {
            TabView(selection: turned) {
                ForEach(stops, id: \.slot) { one in
                    page(one)
                        .containerBackground(for: .tabView) { ground(one) }
                        .tag(one.slot)
                }
            }
            .tabViewStyle(.verticalPage)
            .toolbar {
                // With a button in each top corner the Watch puts the time in the middle, as in Workout.
                ToolbarItem(placement: .topBarLeading) {
                    Button { Haptic.tap(); openOverview() } label: {
                        Image(systemName: "chart.bar.fill").foregroundStyle(.white)
                            // The trial's option C: a dot when something is due soon.
                            .overlay(alignment: .topTrailing) {
                                if NextTrial.option == "c", let first = NextTrial.due(for: child, now: .now).first,
                                   first.at.timeIntervalSinceNow < NextTrial.near * 60 {
                                    Circle().fill(tint).frame(width: 9, height: 9).offset(x: 9, y: -7)
                                }
                            }
                    }
                        .accessibilityLabel("Today for \(child.name)")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    // A sleep or feed that is running has no time to set. Something stays in the corner all
                    // the same, so the time does not jump from the middle to the right between stops.
                    if stop == .asleep || stop == .feeding || stop == .next {
                        Color.clear.frame(width: 28, height: 28).accessibilityHidden(true)
                    } else {
                        Button { Haptic.tap(); choosingWhen = true } label: {
                            Image(systemName: at == nil ? "clock" : "clock.badge.checkmark.fill")
                                .foregroundStyle(at == nil ? Color.white : tint)
                        }
                        .accessibilityLabel(at.map { "Time, \(When.words($0))" } ?? "Set an earlier time")
                    }
                }
            }
        }
        // No tint here: it would fill the corner buttons with the child's pale colour, under white icons.
        .onChange(of: stop) { old, now in
            at = nil
            // The page they were on has gone (Start sleep, once tapped), and the pages settled on whichever was
            // nearest. That is no turn of the crown: on to what it became.
            if !stops.contains(old), let twin = old.twin, stops.contains(twin), now != twin {
                stop = twin
            } else if selected {
                place = now
            }
        }
        .onChange(of: selected) { _, showing in
            if showing {
                if !keeps { place = stop }
            } else {
                at = nil
                if !keeps { stop = Stop.home(for: child) }
            }
        }
        .onAppear { if selected, place == nil { place = stop } }
        .onChange(of: place) { _, _ in follow(stops) }
        .onChange(of: keeps) { _, _ in follow(stops) }
        // A sleep started is now the Asleep stop, and so on; anything else gone goes to the first.
        .onChange(of: stops) { _, now in
            if keeps, !selected { follow(now); return }
            guard !now.contains(stop) else { return }
            let next = stop.twin.flatMap { now.contains($0) ? $0 : nil } ?? Stop.home(for: child)
            if reduceMotion { stop = next } else { withAnimation { stop = next } }
        }
        .onChange(of: child.lastBottleML) { _, last in if let last { bottle = last } }
        .sheet(isPresented: $choosingWhen) {
            NavigationStack { WhenPicker(child: child, at: $at, earliest: stop == .sleep ? child.lastWoke : (stop == .feed ? child.lastFeed : nil)) }
                .tint(Tone.closeButton)
        }
        .sheet(isPresented: $choosingBottle) {
            NavigationStack { BottleChoice(child: child, ounces: ounces) }.tint(Tone.closeButton)
        }
    }

    /// What the crown has turned to. Start sleep and Asleep are one page to it (`slot`): as two, the page showing
    /// was taken away when a sleep started, and the pages went back to the top, on Next.
    private var turned: Binding<Stop> {
        Binding(get: { stop.slot }, set: { slot in
            stop = Stop.shown(for: child).first { $0.slot == slot } ?? slot
        })
    }

    /// Out of sight, on to the page that goes with the one showing for the other child.
    private func follow(_ stops: [Stop]) {
        guard keeps, !selected else { return }
        stop = place?.nearest(in: stops) ?? Stop.home(for: child)
    }

    /// The child's colour at the top fading to black, night for a sleep and honey for a feed, as on the pages.
    private func ground(_ one: Stop) -> LinearGradient {
        let colour: Color = switch one {
        case .asleep: Tone.night
        case .feeding: Tone.honey
        default: tint.opacity(0.28)
        }
        return LinearGradient(colors: [colour, .black], startPoint: .top, endPoint: .bottom)
    }

    // MARK: A stop

    @ViewBuilder
    private func page(_ one: Stop) -> some View {
        let showing = selected && stop == one
        VStack(spacing: 4) {
            if NextTrial.option == "d", one != .next, one != .asleep, one != .feeding {
                NextPill(child: child, stop: one, stops: Stop.shown(for: child)) { due in jump(due) }
            }
            middle(one)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            // The buttons take their full size first; the words above have what is left.
            buttons(one, showing: showing)
                .fixedSize(horizontal: false, vertical: true)
                .layoutPriority(1)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.horizontal, 6)
        // Down to just above the dots that count the children: the space under the buttons was going spare
        // while the words above were squeezed small (Tom, on his Watch, 7 December 2026).
        .padding(.bottom, Self.foot)
        .ignoresSafeArea(.container, edges: .bottom)
        .accessibilityElement(children: .contain)
    }

    /// To the action something due belongs to.
    private func jump(_ due: NextTrial.Due) {
        guard let to = due.stop(in: Stop.shown(for: child)) else { return }
        if reduceMotion { stop = to } else { withAnimation { stop = to } }
    }

    @ViewBuilder
    private func middle(_ one: Stop) -> some View {
        switch one {
        case .next:
            NextScreen(child: child, chevrons: NextTrial.option == "b") { due in jump(due) }
                .padding(.horizontal, 4)
        case .asleep:
            if let since = child.asleepSince {
                VStack(spacing: 0) {
                    Rising(systemName: "moon.stars.fill")
                    TimelineView(.periodic(from: since, by: 60)) { context in
                        if context.date.timeIntervalSince(since) < 60 {
                            Text("Just now")
                        } else {
                            Text(.dateRange(startingAt: since), format: .components(style: .narrow, fields: [.hour, .minute]))
                        }
                    }
                    .rounded(40, .bold)
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    Text("\(child.name), asleep")
                        .font(.system(.body, design: .rounded).weight(.semibold))
                        .opacity(0.85)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                .foregroundStyle(Tone.moon)
            }
        case .feeding:
            if let since = child.feedingSince {
                VStack(spacing: 0) {
                    Group {
                        if child.feedSide == nil {
                            Text(child.feedBanked.map { Duration.seconds($0).formatted(.time(pattern: .minuteSecond)) } ?? "Paused")
                        } else {
                            let from = child.feedBanked.flatMap { banked in child.feedSideSince?.addingTimeInterval(-banked) } ?? since
                            Text(timerInterval: from...Date.distantFuture, countsDown: false)
                        }
                    }
                    .rounded(40, .bold)
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    Text(child.feedSide.map { "\(child.name), feeding \($0.lowercased())" } ?? "\(child.name), feed paused")
                        .font(.system(.body, design: .rounded).weight(.semibold))
                        .opacity(0.85)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                .foregroundStyle(Tone.cream)
            }
        default:
            TimelineView(.periodic(from: .now, by: 30)) { context in
                let words = words(one, now: context.date)
                // The words at a size to read at arm's length. Where they and the picture do not all fit (the
                // bottle on a small Watch), the picture goes and the words stay as they are.
                ViewThatFits(in: .vertical) {
                    if one == .bottle {
                        // The button names the action, so the amount has the room (see `amountBox`).
                        facts(words, picture: false, title: false, now: context.date)
                        facts(words, picture: false, title: false, brief: true, now: context.date)
                    } else {
                        facts(words, picture: true, now: context.date)
                        facts(words, picture: false, now: context.date)
                    }
                }
                .accessibilityElement(children: .combine)
            }
        }
    }

    /// `brief` is one line: what is due if anything is, else the fact.
    private func facts(_ words: Words, picture: Bool, title: Bool = true, brief: Bool = false, now: Date) -> some View {
        let due = at == nil ? words.next : nil
        return VStack(spacing: 0) {
            if picture {
                Image(systemName: words.image)
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(tint)
                    .frame(height: 26)
                    .accessibilityHidden(true)
            }
            if title {
                Text(words.title)
                    .font(.system(.title3, design: .rounded).weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            // Whose it is, and its own fact: "Ollie, awake 1h 11m".
            if !(brief && due != nil) {
                Text(at.map { "\(child.name), at \(When.words($0, now: now))" } ?? "\(child.name), \(words.fact)")
                    .font(.system(.body, design: .rounded))
                    .foregroundStyle(at == nil ? Color.white.opacity(0.8) : tint)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            // What is due, in the child's colour so it is the line found first.
            if let next = due {
                Text(brief ? "\(child.name), \(next.prefix(1).lowercased() + next.dropFirst())" : next)
                    .font(.system(.body, design: .rounded).weight(.semibold))
                    .foregroundStyle(tint)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
        }
    }

    private struct Words {
        var image: String
        var title: String
        var fact: String
        var next: String?
    }

    private func words(_ one: Stop, now: Date) -> Words {
        func ago(_ date: Date?) -> String {
            guard let date else { return "nothing yet" }
            return now.timeIntervalSince(date) < 60 ? "just now" : "\(Elapsed.short(from: date, to: now)) ago"
        }
        func due(_ kind: String, _ word: String) -> String? {
            (child.coming ?? []).filter { $0.kind == kind && $0.at > now }.map(\.at).min()
                .map { "\(word) due \($0.formatted(date: .omitted, time: .shortened))" }
        }
        switch one {
        case .sleep:
            if model.recent(child.id, .wokeUp) != nil {
                return Words(image: "moon.fill", title: "Resume sleep", fact: "woke just now")
            }
            let awake = child.lastWoke.map { now.timeIntervalSince($0) < 60 ? "awake just now" : "awake \(Elapsed.short(from: $0, to: now))" }
            return Words(image: "moon.fill", title: "Start sleep", fact: awake ?? "awake", next: due("sleep", "Sleep"))
        case .feed:
            if model.recent(child.id, .finishFeed) != nil {
                return Words(image: "timer", title: "Resume feed", fact: "stopped just now")
            }
            return Words(image: "timer", title: "Start feed", fact: "fed \(ago(child.lastFeed))", next: due("feed", "Feed"))
        case .bottle:
            return Words(image: "waterbottle.fill", title: "Log bottle", fact: "fed \(ago(child.lastFeed))", next: due("feed", "Feed"))
        case .meal:
            return Words(image: "fork.knife", title: "Log meal", fact: "ate \(ago(child.lastSolids))")
        case .nappy:
            return Words(image: "drop.fill", title: "Log \(Terms.nappyLower)", fact: ago(child.lastNappy), next: due("nappy", Terms.nappy))
        case .potty:
            return Words(image: "toilet.fill", title: "Log potty", fact: ago(child.lastPotty))
        case .asleep, .feeding, .next:
            return Words(image: "", title: "", fact: "")
        }
    }

    // MARK: Its buttons

    @ViewBuilder
    private func buttons(_ one: Stop, showing: Bool) -> some View {
        // Double tap presses the main button of the stop showing, but not twice within two seconds.
        let gesture = showing && !model.settling
        Group {
            switch one {
            case .next:
                EmptyView()
            case .asleep:
                // For a minute after Start sleep, the same button takes it back.
                if let last = model.recent(child.id, .startSleep) {
                    wide("Cancel sleep", systemImage: "arrow.uturn.backward", fill: Tone.moon, ink: Tone.night) { model.takeBack(last) }
                        .handGestureShortcut(.primaryAction, isEnabled: gesture)
                } else {
                    wide("Woke up", systemImage: "sun.max.fill", fill: Tone.moon, ink: Tone.night) { send(.wokeUp) }
                        .handGestureShortcut(.primaryAction, isEnabled: gesture)
                }
            case .feeding:
                VStack(spacing: 6) {
                    HStack(spacing: 6) {
                        side("Left", .feedLeft)
                        side("Right", .feedRight)
                    }
                    .opacity(dimmed ? 0 : 1)
                    if let last = model.recent(child.id, .feedLeft, .feedRight) {
                        wide("Cancel feed", systemImage: "arrow.uturn.backward", fill: Tone.milk, ink: Tone.ink) { model.takeBack(last) }
                            .handGestureShortcut(.primaryAction, isEnabled: gesture)
                    } else {
                        wide("Stop feed", systemImage: "stop.fill", fill: Tone.milk, ink: Tone.ink) { send(.finishFeed) }
                            .handGestureShortcut(.primaryAction, isEnabled: gesture)
                    }
                }
            case .sleep:
                if let last = model.recent(child.id, .wokeUp) {
                    round(systemImage: "arrow.uturn.backward", label: "Resume sleep", main: true) { model.takeBack(last) }
                        .handGestureShortcut(.primaryAction, isEnabled: gesture)
                } else {
                    round(systemImage: "play.fill", label: "Start sleep", main: true) { send(.startSleep) }
                        .handGestureShortcut(.primaryAction, isEnabled: gesture)
                }
            case .feed:
                if let last = model.recent(child.id, .finishFeed) {
                    round(systemImage: "arrow.uturn.backward", label: "Resume feed", main: true) { model.takeBack(last) }
                        .handGestureShortcut(.primaryAction, isEnabled: gesture)
                } else {
                    // The side after the last feed's is the large one.
                    let next = Sides.next(after: child.lastFeedSide)
                    HStack {
                        round("Left", label: "Start left", main: next == "Left") { send(.feedLeft) }
                        Spacer(minLength: 0)
                        round("Right", label: "Start right", main: next != "Left") { send(.feedRight) }
                            .handGestureShortcut(.primaryAction, isEnabled: gesture && next != "Left")
                    }
                }
            case .nappy:
                HStack {
                    round("Dirty", label: "Dirty \(Terms.nappyLower)") { send(.nappy, detail: "Dirty") }
                    Spacer(minLength: 0)
                    round("Wet", label: "Wet \(Terms.nappyLower)", main: true) { send(.nappy, detail: "Wet") }
                        .handGestureShortcut(.primaryAction, isEnabled: gesture)
                    Spacer(minLength: 0)
                    round("Both", label: "Wet and dirty \(Terms.nappyLower)") { send(.nappy, detail: "Both") }
                }
            case .bottle:
                // After the Activity app's Stand goal (Tom's screenshot, 7 December 2026): the amount large in
                // a box with less and more either side, and one wide button under it.
                VStack(spacing: 6) {
                    amountBox
                    wide("Log bottle", systemImage: "checkmark", fill: tint, ink: Tone.ink, height: 44) {
                        model.send(WatchLink.Request(action: .bottle, childID: child.id, at: at ?? .now, ml: bottle))
                        at = nil
                    }
                    .handGestureShortcut(.primaryAction, isEnabled: gesture)
                }
            case .meal:
                round(systemImage: "checkmark", label: "Save meal", main: true) { send(.meal) }
                    .handGestureShortcut(.primaryAction, isEnabled: gesture)
            case .potty:
                // Four do not fit across as circles on the small Watch, so they are two rows of two.
                VStack(spacing: 5) {
                    HStack(spacing: 5) {
                        short("Wee", main: true) { send(.potty, detail: "Wee") }
                            .handGestureShortcut(.primaryAction, isEnabled: gesture)
                        short("Poo") { send(.potty, detail: "Poo") }
                    }
                    HStack(spacing: 5) {
                        short("Tried") { send(.potty, detail: "Tried") }
                        short("Accident") { send(.potty, detail: "Accident") }
                    }
                }
            }
        }
        .padding(.horizontal, 4)
    }

    private var amountBox: some View {
        // "150 ml" as its number and its unit.
        let parts = WidgetSnapshot.volume(bottle, ounces: ounces).split(separator: " ", maxSplits: 1)
        return HStack(spacing: 0) {
            stepper("minus", label: "Less") { step(-1) }
            // Tapped, the amount opens with the crown to turn it a long way.
            Button { Haptic.tap(); choosingBottle = true } label: {
                VStack(spacing: -4) {
                    Text(parts.first.map(String.init) ?? "")
                        .rounded(38, .bold)
                        .monospacedDigit()
                        .contentTransition(.numericText(value: Double(bottle)))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    Text(parts.count > 1 ? String(parts[1]) : "")
                        .font(.system(.footnote, design: .rounded).weight(.semibold))
                        .foregroundStyle(tint)
                }
                .frame(maxWidth: .infinity)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Amount, \(WidgetSnapshot.volume(bottle, ounces: ounces))")
            .accessibilityHint("Opens the amount to turn with the crown")
            stepper("plus", label: "More") { step(1) }
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 2)
        .background(Color.white.opacity(dimmed ? 0 : 0.08), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(tint.opacity(dimmed ? 0.3 : 0.55), lineWidth: 1.5) }
    }

    private func stepper(_ systemImage: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 16, weight: .heavy))
                .foregroundStyle(dimmed ? tint : Tone.ink)
                .frame(width: 34, height: 34)
                .background(dimmed ? Color.white.opacity(0.06) : tint, in: Circle())
                // A larger place to tap than the circle drawn.
                .frame(width: 44, height: 52)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    /// Ten millilitres a tap, or half an ounce.
    private func step(_ direction: Int) {
        Haptic.tap()
        let by = ounces ? WidgetSnapshot.mlPerOz / 2 : 10
        withAnimation(.snappy(duration: 0.2)) {
            bottle = min(max(Int((Double(bottle) + Double(direction) * by).rounded()), 10), 400)
        }
    }

    private func send(_ action: WatchLink.Request.Action, detail: String? = nil) {
        model.send(WatchLink.Request(action: action, childID: child.id, at: at ?? .now, detail: detail))
        at = nil
    }

    /// A round button: the main one larger and in the child's colour, the others quiet.
    private func round(_ title: String? = nil, systemImage: String? = nil, label: String, main: Bool = false,
                       action: @escaping () -> Void) -> some View {
        let size: CGFloat = main ? 56 : 48
        return Button(action: action) {
            Group {
                if let systemImage {
                    Image(systemName: systemImage).font(.system(size: main ? 22 : 17, weight: .bold))
                } else {
                    Text(title ?? "")
                        .font(.system(size: main ? 16 : 14, weight: .bold, design: .rounded))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .padding(.horizontal, 3)
                }
            }
            .foregroundStyle(main && !dimmed ? Tone.ink : (main ? tint : Color.white))
            .frame(width: size, height: size)
            .background {
                if main && !dimmed { Circle().fill(tint) }
                else if main { Circle().strokeBorder(tint.opacity(0.6), lineWidth: 1.5) }
                else { Circle().fill(Color.white.opacity(dimmed ? 0.06 : 0.16)) }
            }
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    /// A short capsule, two to a row.
    private func short(_ title: String, main: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(.body, design: .rounded).weight(.bold))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .foregroundStyle(main && !dimmed ? Tone.ink : Color.white)
                .frame(maxWidth: .infinity, minHeight: 36)
                .background(main && !dimmed ? tint : Color.white.opacity(dimmed ? 0.06 : 0.16), in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    /// The full-width button of a sleep or feed that is running. An outline when the screen is dimmed.
    private func wide(_ title: String, systemImage: String, fill: Color, ink: Color, height: CGFloat = 48,
                      action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .font(.system(.headline, design: .rounded))
                .foregroundStyle(dimmed ? fill : ink)
                .frame(maxWidth: .infinity, minHeight: height)
                .background {
                    if dimmed { Capsule().strokeBorder(fill.opacity(0.6), lineWidth: 1.5) } else { Capsule().fill(fill) }
                }
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private func side(_ name: String, _ action: WatchLink.Request.Action) -> some View {
        let on = child.feedSide == name
        let title = on ? "Pause" : (child.feedSide == nil ? "Start" : "Switch to")
        return Button { model.send(WatchLink.Request(action: action, childID: child.id)) } label: {
            Text("\(title) \(name.lowercased())")
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .frame(maxWidth: .infinity, minHeight: 38)
                .foregroundStyle(Tone.cream)
                .background(Tone.cream.opacity(on ? 0.3 : 0.14), in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

// MARK: Across the children

/// Whether swiping to another child stays on the same page. On unless switched off at the foot of the overview,
/// which goes back to how it was before: each child left goes back to their first page.
enum Across {
    static let key = "keepsPage"
    static var keeps: Bool { UserDefaults.standard.object(forKey: key) == nil || UserDefaults.standard.bool(forKey: key) }
}

/// The overview, a child to a page, swiped across as the app itself is. `page` is the app's own, so closing it
/// leaves the child last looked at.
struct OverviewSheet: View {
    let children: [WidgetSnapshot.Child]
    @Binding var page: String
    /// The page it was opened from. Its entries are listed, for each child their own kind.
    let from: Stop?

    var body: some View {
        let showing = children.first { $0.id == page } ?? children.first
        NavigationStack {
            Group {
                if children.count > 1 {
                    TabView(selection: $page) {
                        ForEach(children) { child in sheet(child).tag(child.id) }
                    }
                    .tabViewStyle(.page)
                } else if let showing {
                    sheet(showing)
                }
            }
            .navigationTitle { Text(showing?.name ?? "").foregroundStyle(Tone.child(showing?.colourIndex ?? 0)) }
        }
        .tint(Tone.closeButton)
    }

    private func sheet(_ child: WidgetSnapshot.Child) -> some View {
        TodaySheet(child: child, stop: from?.nearest(in: Stop.shown(for: child)) ?? Stop.home(for: child), swiped: children.count > 1)
    }
}

// MARK: Today

/// Behind the chart: how they are at a glance, today's entries of the stop's kind (swiped to remove one), and
/// the pages that were turned to before.
struct TodaySheet: View {
    let child: WidgetSnapshot.Child
    let stop: Stop
    /// Swiped between children, so an entry is tapped to remove it: swiping its row would do both.
    var swiped = false
    @EnvironmentObject private var model: WatchModel
    @AppStorage("actionScroll") private var scroll = true
    @AppStorage(Across.key) private var keeps = true
    @State private var removing: WidgetSnapshot.Mark?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        // The child as they are now, so a removed entry goes from the list at once.
        let child = model.snapshot?.children.first { $0.id == self.child.id } ?? self.child
        let figures = DayFigures(child: child)
        List {
            Section {
                TimelineView(.periodic(from: .now, by: 60)) { context in
                    VStack(alignment: .leading, spacing: 2) {
                        ForEach(glance(child, now: context.date), id: \.0) { word, value in
                            HStack(spacing: 4) {
                                Text(word).foregroundStyle(.secondary)
                                Text(value).fontWeight(.semibold)
                            }
                            .font(.system(.footnote, design: .rounded))
                            .accessibilityElement(children: .combine)
                        }
                    }
                }
                .listRowBackground(Color.clear)
            }
            if NextTrial.option == "c" {
                Section {
                    NextScreen(child: child)
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets())
                }
            }
            if let kind = stop.mark {
                Section(heading(kind)) {
                    let marks = figures.marks.filter { $0.kind == kind }.sorted { $0.at > $1.at }
                    if marks.isEmpty {
                        Text("Nothing yet today").foregroundStyle(.secondary)
                    }
                    ForEach(marks, id: \.self) { mark in
                        let time = Text(mark.at.formatted(date: .omitted, time: .shortened)).monospacedDigit()
                        if swiped {
                            Button { removing = mark } label: { time }
                                .accessibilityHint("Asks whether to remove it")
                        } else {
                            time.swipeActions {
                                Button(role: .destructive) { model.remove(mark, childID: child.id) } label: {
                                    Label("Remove", systemImage: "trash")
                                }
                            }
                        }
                    }
                }
            }
            Section {
                NavigationLink {
                    SleepTodayPage(child: child, figures: figures)
                        .containerBackground(Tone.night.gradient, for: .navigation)
                        .navigationTitle("Sleep today")
                } label: { Label("Sleep today", systemImage: "moon.fill") }
                NavigationLink {
                    NextPage(child: child, figures: figures)
                        .containerBackground(Tone.night.gradient, for: .navigation)
                        .navigationTitle("Next")
                } label: { Label("Next", systemImage: "clock") }
                NavigationLink {
                    FortnightPage(child: child, figures: figures)
                        .containerBackground(Tone.night.gradient, for: .navigation)
                        .navigationTitle("Last 14 days")
                } label: { Label("Last 14 days", systemImage: "chart.bar.fill") }
            }
            if swiped {
                Section {
                    Toggle("Stay on the same page", isOn: $keeps).tint(.green)
                } footer: {
                    Text(keeps ? "Swiping to another child keeps the page you're on." : "Swiping to another child opens their first page.")
                }
            }
            Section {
                Button("Use the earlier layout") {
                    scroll = false
                    dismiss()
                }
                .foregroundStyle(.secondary)
            }
        }
        .confirmationDialog(removing.map { "Remove \($0.at.formatted(date: .omitted, time: .shortened)) for \(child.name)?" } ?? "",
                            isPresented: Binding(get: { removing != nil }, set: { if !$0 { removing = nil } }),
                            titleVisibility: .visible, presenting: removing) { mark in
            Button("Remove", role: .destructive) { model.remove(mark, childID: child.id) }
            Button("Keep it", role: .cancel) {}
        }
    }

    private func heading(_ kind: String) -> String {
        switch kind {
        case "feed": "Feeds today"
        case "meal": "Meals today"
        case "potty": "Potty today"
        default: "\(Terms.nappy) today"
        }
    }

    /// "Awake 1h 11m", "Fed 1h 29m ago", "Nappy 40m ago": all three together, as the Now page had them.
    private func glance(_ child: WidgetSnapshot.Child, now: Date) -> [(String, String)] {
        func ago(_ date: Date) -> String { now.timeIntervalSince(date) < 60 ? "just now" : "\(Elapsed.short(from: date, to: now)) ago" }
        var rows: [(String, String)] = []
        if let since = child.asleepSince {
            rows.append(("Asleep", now.timeIntervalSince(since) < 60 ? "just now" : Elapsed.short(from: since, to: now)))
        } else if let woke = child.lastWoke {
            rows.append(("Awake", now.timeIntervalSince(woke) < 60 ? "just now" : Elapsed.short(from: woke, to: now)))
        }
        if child.usesMilk != false, let fed = child.lastFeed { rows.append(("Fed", ago(fed))) }
        if child.usesMilk == false, let ate = child.lastSolids { rows.append(("Ate", ago(ate))) }
        if child.pottyTraining == true {
            if let potty = child.lastPotty { rows.append(("Potty", ago(potty))) }
        } else if child.usesNappies, let nappy = child.lastNappy {
            rows.append((Terms.nappy, ago(nappy)))
        }
        return rows
    }
}
