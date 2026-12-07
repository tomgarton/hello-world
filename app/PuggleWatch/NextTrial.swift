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
                Text("\(child.name), next")
                    .font(.system(.body, design: .rounded).weight(.semibold))
                    .foregroundStyle(tint)
                    // Centred, clear of the chart button in the corner.
                    .frame(maxWidth: .infinity)
                if due.isEmpty {
                    Text("Nothing due yet").font(.system(.body, design: .rounded)).foregroundStyle(.secondary).frame(maxWidth: .infinity)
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
