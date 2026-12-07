import SwiftUI

/// What is due next, in the scroll of actions. Tom chose it from four places drawn in the app itself
/// (7 December 2026): the app still opens on Start sleep, and the Next screen is one turn of the crown above
/// it, as one large line for the soonest thing and two small for the rest. A line tapped goes to its action.
///
/// The places not chosen are kept, for looking at again: "-nextOption b" makes Next the first screen, "c" puts
/// it at the top of the chart's sheet with a dot on the chart, "d" is a line on every action, and "none" has
/// no Next at all. "-nextLayout 1" draws the screen as a list of three rows.
enum NextTrial {
    static var option: String { UserDefaults.standard.string(forKey: "nextOption") ?? "a" }
    static var large: Bool { UserDefaults.standard.integer(forKey: "nextLayout") != 1 }
    /// How close something is before the chart shows its dot, in minutes.
    static var near: Double { max(UserDefaults.standard.double(forKey: "nextNear"), 20) }

    struct Due: Hashable {
        let kind: String
        let at: Date

        var word: String {
            switch kind {
            case "sleep": "Sleep"
            case "feed": "Feed"
            default: Terms.nappy
            }
        }

        var symbol: String {
            switch kind {
            case "sleep": "moon.fill"
            case "feed": "waterbottle.fill"
            default: "drop.fill"
            }
        }

        var clock: String { at.formatted(date: .omitted, time: .shortened) }

        /// The action it leads to, among those the child has.
        func stop(in stops: [Stop]) -> Stop? {
            let wanted: [Stop] = switch kind {
            case "sleep": [.sleep]
            case "feed": [.feed, .bottle, .meal]
            default: [.nappy, .potty]
            }
            return wanted.first { stops.contains($0) }
        }
    }

    /// The soonest of each kind still to come, soonest first. Nothing for a sleep or feed that is running.
    static func due(for child: WidgetSnapshot.Child, now: Date) -> [Due] {
        var seen = Set<String>()
        return (child.coming ?? []).sorted { $0.at < $1.at }.filter { coming in
            if coming.kind == "sleep", child.asleepSince != nil { return false }
            if coming.kind == "feed", child.feedingSince != nil { return false }
            return coming.at > now && seen.insert(coming.kind).inserted
        }
        .map { Due(kind: $0.kind, at: $0.at) }
    }
}

/// The Next screen: a list, or one large line and two small. A row tapped goes to its action.
struct NextScreen: View {
    let child: WidgetSnapshot.Child
    var chevrons = false
    var go: (NextTrial.Due) -> Void = { _ in }
    @Environment(\.isLuminanceReduced) private var dimmed

    private var tint: Color { Tone.child(child.colourIndex) }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 30)) { context in
            let due = NextTrial.due(for: child, now: context.date)
            VStack(alignment: .leading, spacing: 5) {
                Text(due.isEmpty ? "\(child.name), now" : "\(child.name), next")
                    .font(.system(.body, design: .rounded).weight(.semibold))
                    .foregroundStyle(tint)
                    // Centred, clear of the chart button in the corner.
                    .frame(maxWidth: .infinity)
                if due.isEmpty {
                    // Nothing is guessed (an older child, or too little logged yet). Rather than an empty
                    // screen, how they are now, drawn the same way (Tom, 7 December 2026).
                    now(context.date)
                } else if NextTrial.large {
                    large(due, now: context.date)
                } else {
                    ForEach(Array(due.prefix(3).enumerated()), id: \.element) { index, one in
                        row(one, first: index == 0, now: context.date)
                    }
                }
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }

    private func row(_ one: NextTrial.Due, first: Bool, now: Date) -> some View {
        Button { Haptic.tap(); go(one) } label: {
            HStack(spacing: 5) {
                Image(systemName: one.symbol).font(.system(size: 14, weight: .semibold)).frame(width: 20)
                Text("\(one.word) \(one.clock)").font(.system(.body, design: .rounded).weight(.semibold)).monospacedDigit()
                Spacer(minLength: 0)
                if chevrons {
                    Image(systemName: "chevron.right").font(.system(size: 12, weight: .bold)).opacity(0.6)
                } else {
                    Text(Elapsed.short(from: now, to: one.at)).font(.system(.footnote, design: .rounded)).opacity(0.7)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .foregroundStyle(first && !dimmed ? Tone.ink : Color.white)
            .padding(.horizontal, 10)
            .frame(maxWidth: .infinity, minHeight: 38)
            .background(first && !dimmed ? tint : Color.white.opacity(dimmed ? 0.06 : 0.14), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(one.word) due \(one.clock), in \(Elapsed.short(from: now, to: one.at))")
    }

    @ViewBuilder
    private func large(_ due: [NextTrial.Due], now: Date) -> some View {
        if let first = due.first {
            Button { Haptic.tap(); go(first) } label: {
                VStack(alignment: .leading, spacing: 0) {
                    Text("\(first.word) \(first.clock)").rounded(30, .bold).monospacedDigit().lineLimit(1).minimumScaleFactor(0.6)
                    Text("in \(Elapsed.short(from: now, to: first.at))")
                        .font(.system(.body, design: .rounded)).foregroundStyle(Color.white.opacity(0.8))
                }
                .padding(.leading, 4)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            Spacer(minLength: 0)
            HStack(spacing: 5) {
                ForEach(due.dropFirst().prefix(2), id: \.self) { one in
                    Button { Haptic.tap(); go(one) } label: {
                        VStack(spacing: 0) {
                            Text(one.word).font(.system(.footnote, design: .rounded)).opacity(0.75)
                            Text(one.clock).font(.system(.body, design: .rounded).weight(.semibold)).monospacedDigit()
                        }
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(Color.white.opacity(dimmed ? 0.06 : 0.14), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

extension NextScreen {
    /// One thing about now: "Awake" and "1h 11m", and the kind of action it belongs to.
    struct Fact: Hashable {
        let word: String
        let value: String
        let kind: String
    }

    func facts(now: Date) -> [Fact] {
        func ago(_ date: Date) -> String { now.timeIntervalSince(date) < 60 ? "just now" : "\(Elapsed.short(from: date, to: now)) ago" }
        func long(_ date: Date) -> String { now.timeIntervalSince(date) < 60 ? "just now" : Elapsed.short(from: date, to: now) }
        var facts: [Fact] = []
        if let since = child.asleepSince {
            facts.append(Fact(word: "Asleep", value: long(since), kind: "sleep"))
        } else if let woke = child.lastWoke {
            facts.append(Fact(word: "Awake", value: long(woke), kind: "sleep"))
        }
        if child.usesMilk != false, let fed = child.lastFeed { facts.append(Fact(word: "Fed", value: ago(fed), kind: "feed")) }
        if child.usesMilk == false, let ate = child.lastSolids { facts.append(Fact(word: "Ate", value: ago(ate), kind: "feed")) }
        if child.pottyTraining == true {
            if let potty = child.lastPotty { facts.append(Fact(word: "Potty", value: ago(potty), kind: "nappy")) }
        } else if child.usesNappies, let nappy = child.lastNappy {
            facts.append(Fact(word: Terms.nappy, value: ago(nappy), kind: "nappy"))
        }
        return facts
    }

    @ViewBuilder
    func now(_ date: Date) -> some View {
        let facts = facts(now: date)
        if let first = facts.first {
            Button { Haptic.tap(); go(NextTrial.Due(kind: first.kind, at: date)) } label: {
                VStack(alignment: .leading, spacing: 0) {
                    Text("\(first.word) \(first.value)").rounded(30, .bold).monospacedDigit().lineLimit(1).minimumScaleFactor(0.6)
                    Text("Nothing due yet")
                        .font(.system(.body, design: .rounded)).foregroundStyle(Color.white.opacity(0.8))
                }
                .padding(.leading, 4)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            Spacer(minLength: 0)
            HStack(spacing: 5) {
                ForEach(facts.dropFirst().prefix(2), id: \.self) { fact in
                    Button { Haptic.tap(); go(NextTrial.Due(kind: fact.kind, at: date)) } label: {
                        VStack(spacing: 0) {
                            Text(fact.word).font(.system(.footnote, design: .rounded)).opacity(0.75)
                            Text(fact.value).font(.system(.body, design: .rounded).weight(.semibold)).monospacedDigit()
                        }
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .padding(.horizontal, 4)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(Color.white.opacity(0.14), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(fact.word) \(fact.value)")
                }
            }
        } else {
            // Nothing logged at all.
            VStack(spacing: 4) {
                Image(systemName: "moon.stars.fill").font(.system(size: 26, weight: .semibold)).foregroundStyle(Tone.child(child.colourIndex))
                Text("Nothing due yet").font(.system(.body, design: .rounded).weight(.semibold))
                Text("Turn the crown to log").font(.system(.footnote, design: .rounded)).foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

/// Option D: the soonest thing of all, small at the top of every action that is not its own.
struct NextPill: View {
    let child: WidgetSnapshot.Child
    let stop: Stop
    let stops: [Stop]
    var go: (NextTrial.Due) -> Void

    var body: some View {
        TimelineView(.periodic(from: .now, by: 30)) { context in
            if let first = NextTrial.due(for: child, now: context.date).first, first.stop(in: stops) != stop {
                Button { Haptic.tap(); go(first) } label: {
                    Text("Next: \(first.word.lowercased()) \(first.clock)")
                        .font(.system(.footnote, design: .rounded).weight(.semibold))
                        .foregroundStyle(Tone.child(child.colourIndex))
                        .padding(.horizontal, 10)
                        .frame(minHeight: 22)
                        .background(Color.white.opacity(0.14), in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
    }
}
