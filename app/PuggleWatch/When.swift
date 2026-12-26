import SwiftUI
import WatchKit

/// When something happened, for a tap made late: "Now" under the choices, and tapped, the day strip with the
/// crown moving the time back five minutes a click (Tom, 27 November 2026). Nil is now.
struct WhenRow: View {
    let child: WidgetSnapshot.Child
    @Binding var at: Date?
    var earliest: Date?

    var body: some View {
        NavigationLink {
            WhenPicker(child: child, at: $at, earliest: earliest)
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "clock")
                    .foregroundStyle(Tone.child(child.colourIndex))
                Text(at.map { When.words($0) } ?? "Now")
                    .font(.system(.footnote, design: .rounded).weight(.semibold))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer(minLength: 0)
                Text(at == nil ? "Earlier" : "Change")
                    .font(.system(.footnote, design: .rounded))
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, minHeight: 34)
            .background(Color.white.opacity(0.1), in: Capsule())
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(at.map { "Time, \(When.words($0))" } ?? "Time, now")
        .accessibilityHint("Sets an earlier time")
    }
}

enum When {
    /// How far back a time can be set.
    static let reach: TimeInterval = 12 * 3600
    static let step: TimeInterval = 5 * 60

    /// "10:20, 25m ago".
    static func words(_ date: Date, now: Date = .now) -> String {
        "\(date.formatted(date: .omitted, time: .shortened)), \(Elapsed.short(from: date, to: now)) ago"
    }

    /// The time so many clicks back: none is now, one is the last whole five minutes, then five minutes each.
    static func time(back: Int, now: Date) -> Date {
        guard back > 0 else { return now }
        let whole = (now.timeIntervalSinceReferenceDate / step).rounded(.down) * step
        // A time a moment ago is the same as now, so the first click goes back a step at least.
        let first = now.timeIntervalSinceReferenceDate - whole < 60 ? whole - step : whole
        return Date(timeIntervalSinceReferenceDate: first - Double(back - 1) * step)
    }

    /// How many clicks back reach no further than `earliest`.
    static func most(now: Date, earliest: Date?) -> Int {
        let limit = max(earliest ?? .distantPast, now.addingTimeInterval(-reach))
        var back = 0
        while time(back: back + 1, now: now) >= limit, back < 200 { back += 1 }
        return back
    }
}

/// The day strip with a marker at the chosen time, turned back with the crown. With `button`, it saves from
/// here (the sleep started earlier); without, the time is kept for the sheet it came from.
struct WhenPicker: View {
    let child: WidgetSnapshot.Child
    @Binding var at: Date?
    var earliest: Date?
    var button: String?
    var save: ((Date) -> Void)?
    @Environment(\.dismiss) private var dismiss
    @State private var back: Double
    /// A quick time tapped that is not on the five-minute steps: when they woke.
    @State private var exact: Date?
    private let now: Date

    init(child: WidgetSnapshot.Child, at: Binding<Date?>, earliest: Date? = nil, button: String? = nil, save: ((Date) -> Void)? = nil) {
        self.child = child
        _at = at
        self.earliest = earliest
        self.button = button
        self.save = save
        let now = Date.now
        self.now = now
        // Opens where it was left, or one click back: it was opened to go earlier. For checking: "-previewWhen 6".
        let asked = UserDefaults.standard.integer(forKey: "previewWhen")
        let most = When.most(now: now, earliest: earliest)
        let start = asked > 0 ? asked : (at.wrappedValue.map { a in (0...most).first { When.time(back: $0, now: now) <= a } ?? most } ?? 1)
        _back = State(initialValue: Double(min(start, most)))
    }

    /// Never past `earliest`: with it under five minutes ago the crown still has one click to give.
    private var time: Date { exact ?? When.time(back: min(Int(back.rounded()), When.most(now: now, earliest: earliest)), now: now) }
    private var isNow: Bool { exact == nil && back < 0.5 }

    /// 5, 15 and 30 minutes ago, and when they woke, a tap each; the crown for anything in between
    /// (Tom, 7 December 2026: going back two hours took 24 clicks).
    private var quick: [(label: String, spoken: String, at: Date)] {
        let limit = max(earliest ?? .distantPast, now.addingTimeInterval(-When.reach))
        var all = [5, 15, 30].map { minutes in
            (label: "\(minutes)m", spoken: "\(minutes) minutes ago", at: now.addingTimeInterval(-Double(minutes) * 60))
        }
        if child.asleepSince == nil, let woke = child.lastWoke, woke < now.addingTimeInterval(-60) {
            all.append((label: "Woke", spoken: "When they woke", at: woke))
        }
        return all.filter { $0.at >= limit }
    }

    var body: some View {
        let most = When.most(now: now, earliest: earliest)
        VStack(alignment: .leading, spacing: 4) {
            // The time and how long ago on one line, so the strip keeps its height on the small Watch.
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(isNow ? "Now" : time.formatted(date: .omitted, time: .shortened))
                    .rounded(24, .semibold)
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .lineLimit(1)
                Text(isNow ? "Turn the crown" : "\(Elapsed.short(from: time, to: now)) ago")
                    .font(.system(.footnote, design: .rounded))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .animation(.snappy(duration: 0.2), value: back)
            .animation(.snappy(duration: 0.2), value: exact)
            // At the top right, beside the close button, where a title would be: the strip then starts below
            // the button rather than under it on the small Watch.
            .frame(maxWidth: .infinity, alignment: .trailing)
            .accessibilityElement(children: .combine)
            DayStrip(sleeps: child.sleepsToday ?? [], marks: child.marksToday ?? [], now: now, marker: time)
                .frame(height: 56)
            if !quick.isEmpty {
                HStack(spacing: 4) {
                    ForEach(quick, id: \.label) { choice in
                        let on = exact.map { abs($0.timeIntervalSince(choice.at)) < 1 } ?? false
                        Button {
                            Haptic.tap()
                            let most = When.most(now: now, earliest: earliest)
                            // The crown carries on from the step at or before it.
                            back = Double((0...most).first { When.time(back: $0, now: now) <= choice.at } ?? most)
                            exact = choice.at
                        } label: {
                            Text(choice.label)
                                .font(.system(.footnote, design: .rounded).weight(.semibold))
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                                .frame(maxWidth: .infinity, minHeight: 32)
                                .foregroundStyle(on ? Tone.ink : .primary)
                                .background(on ? Tone.child(child.colourIndex) : Color.white.opacity(0.14), in: Capsule())
                                .contentShape(Capsule())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(choice.spoken)
                    }
                }
            }
            Spacer(minLength: 0)
            Button {
                if let save { save(time) } else { at = isNow ? nil : time }
                dismiss()
            } label: {
                Text(button ?? "Use this time")
                    .font(.system(.headline, design: .rounded))
                    .foregroundStyle(Tone.ink)
                    .frame(maxWidth: .infinity, minHeight: 40)
                    .background(Tone.child(child.colourIndex), in: Capsule())
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 4)
        .focusable()
        // Turned down, the marker goes left along the strip, as on "Sleep today".
        .digitalCrownRotation(Binding(get: { -back }, set: { turned in
            // Only a real turn leaves a quick time: the crown also reports the value it was just given.
            if abs(-turned - back) > 0.01 { exact = nil }
            back = -turned
        }), from: -Double(max(most, 1)), through: 0, by: 1,
                              sensitivity: .medium, isContinuous: false, isHapticFeedbackEnabled: true)
        .accessibilityValue(isNow ? "Now" : When.words(time, now: now))
    }
}
