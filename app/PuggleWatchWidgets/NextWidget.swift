import SwiftUI
import WidgetKit

/// What is due next, for the Smart Stack and the watch face (7 December 2026). The scroll of actions opens on
/// Start sleep, so the Now page's "what comes next" is no longer the first thing seen; Tom asked for it back
/// without opening the app. Up to three lines, soonest first, across the children: "Sleep 15:01", with the
/// child's name when there is more than one. It rises in the Smart Stack from twenty minutes before something
/// is due until twenty minutes after. A tap opens the Watch app.
struct PuggleNextWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "PuggleNext", provider: NextProvider()) { entry in
            NextView(entry: entry)
                .containerBackground(.clear, for: .widget)
        }
        .configurationDisplayName("Due next")
        .description("The next sleep, feed and nappy that are due.")
        .supportedFamilies([.accessoryRectangular, .accessoryInline])
    }
}

struct NextEntry: TimelineEntry {
    let date: Date
    let lines: [NextLine]
    /// Whether to name the child on each line.
    let named: Bool
    var relevance: TimelineEntryRelevance?
}

struct NextLine: Hashable {
    let kind: String
    let name: String
    let at: Date
}

struct NextProvider: TimelineProvider {
    /// How long before and after a due time the card counts as wanted.
    static let near: TimeInterval = 20 * 60

    func placeholder(in context: Context) -> NextEntry { Self.sample() }

    func getSnapshot(in context: Context, completion: @escaping (NextEntry) -> Void) {
        completion(context.isPreview ? Self.sample() : Self.entry(at: .now, from: WidgetSnapshot.load()))
    }

    /// An entry now, and one as each due time comes near, arrives and is well past, so the lines and the card's
    /// place in the Smart Stack keep up without the app.
    func getTimeline(in context: Context, completion: @escaping (Timeline<NextEntry>) -> Void) {
        let snapshot = WidgetSnapshot.load()
        let now = Date.now
        let due = Self.lines(from: snapshot, at: now).map(\.at)
        let times = [now] + due.flatMap { [$0.addingTimeInterval(-Self.near), $0, $0.addingTimeInterval(Self.near)] }
        let entries = Set(times).filter { $0 >= now }.sorted().prefix(30).map { Self.entry(at: $0, from: snapshot) }
        completion(Timeline(entries: Array(entries), policy: .after(now.addingTimeInterval(2 * 3600))))
    }

    /// What is still to come at a time, soonest first. Something due stays for twenty minutes, as "now".
    static func lines(from snapshot: WidgetSnapshot?, at date: Date) -> [NextLine] {
        (snapshot?.children ?? []).flatMap { child in
            (child.coming ?? []).filter { coming in
                // A sleep or feed that is running has nothing due to start.
                if coming.kind == "sleep", child.asleepSince != nil { return false }
                if coming.kind == "feed", child.feedingSince != nil { return false }
                return coming.at > date.addingTimeInterval(-near)
            }
            .map { NextLine(kind: $0.kind, name: child.name, at: $0.at) }
        }
        .sorted { $0.at < $1.at }
    }

    static func entry(at date: Date, from snapshot: WidgetSnapshot?) -> NextEntry {
        let lines = lines(from: snapshot, at: date)
        let soon = lines.contains { abs($0.at.timeIntervalSince(date)) <= near }
        return NextEntry(date: date, lines: Array(lines.prefix(3)), named: (snapshot?.children.count ?? 0) > 1,
                         relevance: lines.isEmpty ? TimelineEntryRelevance(score: 0)
                             : TimelineEntryRelevance(score: soon ? 80 : 10, duration: soon ? near : 0))
    }

    static func sample() -> NextEntry {
        NextEntry(date: .now, lines: [
            NextLine(kind: "sleep", name: "Ollie", at: Date.now.addingTimeInterval(25 * 60)),
            NextLine(kind: "feed", name: "Ollie", at: Date.now.addingTimeInterval(80 * 60)),
            NextLine(kind: "nappy", name: "Ollie", at: Date.now.addingTimeInterval(95 * 60)),
        ], named: false)
    }
}

struct NextView: View {
    let entry: NextEntry
    @Environment(\.widgetFamily) private var family

    private func symbol(_ kind: String) -> String {
        switch kind {
        case "sleep": "moon.fill"
        case "feed": "waterbottle.fill"
        default: "drop.fill"
        }
    }

    private func word(_ kind: String) -> String {
        switch kind {
        case "sleep": "Sleep"
        case "feed": "Feed"
        default: Terms.nappy
        }
    }

    /// "15:01", or "now" once it is due.
    private func time(_ line: NextLine) -> String {
        line.at <= entry.date ? "now" : line.at.formatted(date: .omitted, time: .shortened)
    }

    var body: some View {
        switch family {
        case .accessoryInline:
            if let first = entry.lines.first {
                Text(entry.named ? "\(first.name) · \(word(first.kind)) \(time(first))" : "\(word(first.kind)) due \(time(first))")
            } else {
                Text("Puggle")
            }
        default:
            VStack(alignment: .leading, spacing: 1) {
                if entry.lines.isEmpty {
                    Label("Puggle", systemImage: "moon.stars.fill").fontWeight(.semibold).widgetAccentable()
                    Text("Nothing due yet").foregroundStyle(.secondary)
                }
                ForEach(Array(entry.lines.enumerated()), id: \.offset) { index, line in
                    HStack(spacing: 4) {
                        Image(systemName: symbol(line.kind)).frame(width: 16)
                        Text(word(line.kind))
                        Text(time(line)).fontWeight(.semibold).monospacedDigit()
                        if entry.named { Text(line.name).foregroundStyle(.secondary) }
                    }
                    .lineLimit(1)
                    // The soonest stands out; the rest are quieter.
                    .opacity(index == 0 ? 1 : 0.75)
                    .widgetAccentable(index == 0)
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("\(entry.named ? line.name + ", " : "")\(word(line.kind)) due \(time(line))")
                }
            }
            .font(.system(.footnote, design: .rounded))
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
