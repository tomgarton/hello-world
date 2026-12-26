import SwiftUI
import WatchKit

/// The day as one strip: a line every six hours, a block for each stretch asleep, a row of dots for feeds
/// and meals, a row of squares for nappies and the potty, and a marker.
/// On "Sleep today" the marker is now. Opened up (`DayScrub`) it is wherever the crown has been turned to.
struct DayStrip: View {
    let sleeps: [WidgetSnapshot.Stretch]
    var marks: [WidgetSnapshot.Mark] = []
    let now: Date
    /// How much of the blocks is drawn, from the left: 0 to 1. They fill in when the page arrives.
    var drawn: CGFloat = 1
    /// Where the crown is. Nil on the page, where the marker is now.
    var marker: Date?
    /// The sleep under the marker, which stays bright while the rest dim.
    var bright: Int?
    /// The mark the marker is on, drawn larger.
    var near: WidgetSnapshot.Mark?

    /// Feeds and meals are dots in the yellow of milk; nappies and the potty are squares in sea green.
    static func isFood(_ mark: WidgetSnapshot.Mark) -> Bool { mark.kind == "feed" || mark.kind == "meal" }

    var body: some View {
        let midnight = Calendar.current.startOfDay(for: now)
        // 23 or 25 hours on the days the clocks change.
        let day = (Calendar.current.date(byAdding: .day, value: 1, to: midnight) ?? midnight.addingTimeInterval(86400)).timeIntervalSince(midnight)
        GeometryReader { box in
            let width = box.size.width
            // Under the blocks: two rows of marks when there are any, then the hours.
            let rows: CGFloat = marks.isEmpty ? 0 : 16
            let barHeight = box.size.height - 16 - rows
            let x: (Date) -> CGFloat = { width * CGFloat(min(max($0.timeIntervalSince(midnight) / day, 0), 1)) }
            ZStack(alignment: .topLeading) {
                // A line and its hour every six hours.
                ForEach([0, 6, 12, 18], id: \.self) { hour in
                    let left = x(Calendar.current.date(bySettingHour: hour, minute: 0, second: 0, of: midnight) ?? midnight.addingTimeInterval(Double(hour) * 3600))
                    Rectangle().fill(.white.opacity(0.22)).frame(width: 1, height: box.size.height).offset(x: left)
                    Text(String(format: "%02d", hour))
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundStyle(.secondary)
                        .offset(x: left + 3, y: barHeight + rows + 2)
                }
                Rectangle().fill(.white.opacity(0.22)).frame(width: 1, height: box.size.height).offset(x: width - 1)
                ZStack(alignment: .topLeading) {
                    ForEach(sleeps, id: \.self) { sleep in
                        let left = x(sleep.start), right = x(sleep.end ?? now)
                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                            .fill(Tone.moon)
                            .opacity(marker == nil || bright == sleep.sleep ? 1 : 0.45)
                            .frame(width: max(right - left, 3), height: barHeight - 8)
                            .offset(x: left, y: 4)
                    }
                    ForEach(marks, id: \.self) { mark in
                        let food = Self.isFood(mark)
                        let size: CGFloat = near == mark ? 8 : 5
                        Group {
                            if food { Circle().fill(Tone.milk) } else { RoundedRectangle(cornerRadius: 1.5, style: .continuous).fill(Tone.sea) }
                        }
                        .frame(width: size, height: size)
                        .opacity(marker == nil || near == mark ? 1 : 0.6)
                        .offset(x: x(mark.at) - size / 2, y: barHeight + (food ? 4 : 12) - size / 2)
                    }
                }
                .frame(width: width, height: barHeight + rows, alignment: .topLeading)
                .mask(alignment: .leading) { Rectangle().frame(width: width * drawn + 4).offset(x: -4) }
                // Now: the marker on the page, a faint line once the crown has its own.
                Capsule().fill(.white.opacity(marker == nil ? 1 : 0.35)).frame(width: 2, height: barHeight).offset(x: x(now) - 1)
                if let marker {
                    Capsule().fill(.white).frame(width: 2, height: barHeight + rows).offset(x: x(marker) - 1)
                    Circle().fill(Tone.night).stroke(.white, lineWidth: 2).frame(width: 9, height: 9)
                        .offset(x: x(marker) - 4.5, y: barHeight / 2 - 4.5)
                }
            }
        }
        .accessibilityHidden(true)
    }
}

/// What the dots and squares under the strip are, with how many: "● 4 feeds  ■ 3 nappies".
struct MarkKey: View {
    let marks: [WidgetSnapshot.Mark]

    var body: some View {
        let count: (String) -> Int = { kind in marks.filter { $0.kind == kind }.count }
        let some: (Int, String, String) -> String? = { n, one, many in n == 0 ? nil : (n == 1 ? "1 \(one)" : "\(n) \(many)") }
        let food = [some(count("feed"), "feed", "feeds"), some(count("meal"), "meal", "meals")].compactMap { $0 }.joined(separator: ", ")
        let changes = [some(count("nappy"), Terms.nappyLower, Terms.nappiesLower), some(count("potty"), "potty trip", "potty trips")].compactMap { $0 }.joined(separator: ", ")
        if !marks.isEmpty {
            HStack(spacing: 10) {
                if !food.isEmpty {
                    HStack(spacing: 4) { Circle().fill(Tone.milk).frame(width: 6, height: 6); Text(food) }
                }
                if !changes.isEmpty {
                    HStack(spacing: 4) { RoundedRectangle(cornerRadius: 1.5, style: .continuous).fill(Tone.sea).frame(width: 6, height: 6); Text(changes) }
                }
            }
            .font(.system(.footnote, design: .rounded))
            .foregroundStyle(.secondary)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .accessibilityElement(children: .combine)
        }
    }
}

/// "Sleep today", opened: turning the Digital Crown moves along the day, and the words under the strip say
/// what was happening then. A tick on the wrist at each falling asleep and each waking. After a tides app
/// Tom showed (26 November 2026).
struct DayScrub: View {
    let child: WidgetSnapshot.Child
    let sleeps: [WidgetSnapshot.Stretch]
    var marks: [WidgetSnapshot.Mark] = []

    var body: some View {
        // The day goes on while it is open: it used to stop at the moment it opened and still say "Now".
        TimelineView(.periodic(from: .now, by: 30)) { context in
            DayScrubbing(child: child, sleeps: sleeps, marks: marks, now: context.date)
        }
    }
}

private struct DayScrubbing: View {
    let child: WidgetSnapshot.Child
    let sleeps: [WidgetSnapshot.Stretch]
    let marks: [WidgetSnapshot.Mark]
    private let now: Date
    private let midnight: Date
    /// Where the crown is, in half hours of turning, landing on whole minutes. The crown's sensitivity is
    /// how far it turns between two whole numbers, so the size of one decides how fast the day goes by: at a
    /// minute each it took hundreds of steps to cross a morning, "incredibly slow" beside a tides app
    /// (Tom, 26 November 2026). For checking: "-previewScrub 600" opens at 10:00.
    @State private var turn: Double
    private static let step = 30.0
    /// At that speed a quick turn jumped past a nappy just after a feed (Tom, 27 November 2026). So the marker
    /// now holds at each falling asleep, waking, feed, meal, nappy and potty trip for this much turning, as
    /// minutes of turning, while the day goes by as fast as before in between.
    private static let hold = 20.0
    /// The moments it holds at, in minutes after midnight, the earliest first, one to a minute.
    private let stops: [Double]
    private var minute: Double { Self.minute(turning: turn * Self.step, stops: stops) }
    /// When the last tick was played. Ticks closer together than this cut each other off.
    @State private var lastTick = Date.distantPast
    @State private var turned = false

    init(child: WidgetSnapshot.Child, sleeps: [WidgetSnapshot.Stretch], marks: [WidgetSnapshot.Mark] = [], now: Date = .now) {
        self.child = child
        self.sleeps = sleeps
        self.marks = marks
        self.now = now
        let midnight = Calendar.current.startOfDay(for: now)
        self.midnight = midnight
        let upTo = now.timeIntervalSince(midnight) / 60
        let edges = sleeps.flatMap { [$0.start] + ($0.end.map { [$0] } ?? []) } + marks.map(\.at)
        // One logged in the last half minute rounds up past now: it is held at now rather than left out.
        let stops = Array(Set(edges.map { ($0.timeIntervalSince(midnight) / 60).rounded() }.filter { $0 >= 0 && $0 <= upTo.rounded(.up) }
            .map { min($0, upTo) })).sorted()
        self.stops = stops
        let asked = UserDefaults.standard.double(forKey: "previewScrub")
        _turn = State(initialValue: Self.turning(at: asked > 0 ? min(asked, upTo) : upTo, stops: stops) / Self.step)
    }

    /// The time the marker is at, in minutes after midnight, for so many minutes of turning: the day goes by
    /// a minute a minute, and stands still at each stop for `hold`.
    private static func minute(turning: Double, stops: [Double]) -> Double {
        var held = 0.0
        for stop in stops {
            if turning < stop + held { break }
            if turning < stop + held + hold { return stop }
            held += hold
        }
        return turning - held
    }

    /// The turning that puts the marker at a time: on a stop, at the end of its hold.
    private static func turning(at minute: Double, stops: [Double]) -> Double {
        minute + hold * Double(stops.filter { $0 <= minute }.count)
    }

    /// Which stretch of turning the crown is in: even between stops, odd holding at one.
    private static func stretch(turning: Double, stops: [Double]) -> Int {
        var count = 0
        for (index, stop) in stops.enumerated() {
            let start = stop + hold * Double(index)
            if turning >= start { count += 1 }
            if turning >= start + hold { count += 1 }
        }
        return count
    }

    /// What the marker is on.
    private struct Moment: Equatable {
        var label: String
        var from: Date
        var to: Date?
        /// The sleep it is in, to keep bright. Nil when awake.
        var sleep: Int?
        /// Seconds to show large.
        var length: TimeInterval
    }

    private var time: Date { midnight.addingTimeInterval(minute * 60) }

    private func moment(at time: Date) -> Moment {
        // The night is a sleep that started from 17:00 to 05:00, so the evening's bedtime is not a nap.
        let night: (Int?) -> Bool = { index in
            sleeps.first(where: { $0.sleep == index }).map { WidgetSnapshot.isNight($0.start) } ?? false
        }
        if let under = sleeps.first(where: { $0.start <= time && time < ($0.end ?? now.addingTimeInterval(1)) }) {
            let whole = sleeps.filter { $0.sleep == under.sleep }
            let from = whole.first?.start ?? under.start
            let to = whole.last?.end
            let asleep = whole.reduce(0) { $0 + ($1.end ?? now).timeIntervalSince($1.start) }
            return Moment(label: night(under.sleep) ? "Night" : "Nap", from: from, to: to, sleep: under.sleep, length: asleep)
        }
        let before = sleeps.last(where: { ($0.end ?? .distantFuture) <= time })
        let after = sleeps.first(where: { $0.start > time })
        let from = before?.end ?? midnight
        let to = after?.start
        // Between two stretches of one sleep: a waking in it.
        let waking = before != nil && before?.sleep == after?.sleep
        return Moment(label: waking ? "Awake in the \(night(before?.sleep) ? "night" : "nap")" : "Awake",
                      from: from, to: to, sleep: waking ? before?.sleep : nil, length: (to ?? now).timeIntervalSince(from))
    }

    /// The feed, meal, nappy or potty trip the marker is holding at, or else one within eight minutes of
    /// it, the nearest first.
    private func mark(near time: Date) -> WidgetSnapshot.Mark? {
        let crown = turn * Self.step
        if Self.stretch(turning: crown, stops: stops) % 2 == 1,
           let on = marks.last(where: { abs($0.at.timeIntervalSince(midnight) / 60 - minute) < 0.5 }) { return on }
        return marks.filter { abs($0.at.timeIntervalSince(time)) <= 8 * 60 }
            .min { abs($0.at.timeIntervalSince(time)) < abs($1.at.timeIntervalSince(time)) }
    }

    private func words(_ mark: WidgetSnapshot.Mark) -> String {
        let what = switch mark.kind {
        case "feed": "Fed"
        case "meal": "Ate"
        case "potty": "Potty"
        default: Terms.nappy
        }
        return "\(what) at \(clock(mark.at))"
    }

    var body: some View {
        let moment = moment(at: time)
        let near = mark(near: time)
        let tint = Tone.child(child.colourIndex)
        // At now the Watch's own clock already says the time, so the title says "Now".
        let atNow = abs(time.timeIntervalSince(now)) < 90
        VStack(alignment: .leading, spacing: 8) {
            DayStrip(sleeps: sleeps, marks: marks, now: now, marker: time, bright: moment.sleep, near: near)
                // A fixed height: on a small Watch a flexible one was squeezed until the blocks were lines.
                .frame(height: 68)
            VStack(alignment: .leading, spacing: 0) {
                Text(moment.label)
                    .font(.system(.footnote, design: .rounded).weight(.semibold))
                    .foregroundStyle(Tone.moon)
                Text(Elapsed.short(from: moment.from, to: moment.from.addingTimeInterval(moment.length)))
                    .rounded(34, .semibold)
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .contentTransition(.numericText())
                // On a feed or a nappy the line under says so; otherwise when this stretch began and ended.
                if let near {
                    Text(words(near))
                        .font(.system(.footnote, design: .rounded).weight(.semibold))
                        .foregroundStyle(DayStrip.isFood(near) ? Tone.milk : Tone.sea)
                } else {
                    Text(moment.to.map { "\(clock(moment.from)) – \(clock($0))" } ?? "Since \(clock(moment.from))")
                        .font(.system(.footnote, design: .rounded))
                        .foregroundStyle(.secondary)
                        .contentTransition(.numericText())
                }
            }
            .animation(.snappy(duration: 0.25), value: moment)
            .animation(.snappy(duration: 0.2), value: near)
            .accessibilityElement(children: .combine)
            // Said until the crown is first turned.
            if !turned { CrownHint() }
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .padding(.horizontal, 6)
        .onChange(of: now) { old, new in
            // Left at now, it stays at now.
            if minute >= old.timeIntervalSince(midnight) / 60 - 1.5 {
                turn = Self.turning(at: new.timeIntervalSince(midnight) / 60, stops: stops) / Self.step
            } else { turned = true }
        }
        .onChange(of: turn) { old, new in
            // A tick on reaching each stop, from either side, and one for any passed over in a single turn.
            let from = Self.stretch(turning: old * Self.step, stops: stops), to = Self.stretch(turning: new * Self.step, stops: stops)
            if from != to, to % 2 == 1 || abs(to - from) > 1, Date.now.timeIntervalSince(lastTick) > 0.12 {
                lastTick = .now
                WKInterfaceDevice.current().play(.click)
            }
            if abs(new - old) * Self.step < 1.5, abs(minute - now.timeIntervalSince(midnight) / 60) < 1.5 { return }
            turned = true
        }
        .containerBackground(LinearGradient(colors: [Tone.night, .black], startPoint: .top, endPoint: .bottom), for: .navigation)
        .navigationTitle { Text(atNow ? "Now" : clock(time)).foregroundStyle(tint).monospacedDigit() }
        .focusable()
        .digitalCrownRotation($turn, from: 0, through: max(Self.turning(at: now.timeIntervalSince(midnight) / 60, stops: stops), 1) / Self.step,
                              by: 1 / Self.step, sensitivity: .high, isContinuous: false, isHapticFeedbackEnabled: false)
        // The ticks are played as the crown turns, above: one kind of tick from one place, and never two
        // within a moment, as the Watch stops a tick to start the next, so two together were felt as none.
        .accessibilityLabel("Today, \(clock(time))")
    }

    private func clock(_ date: Date) -> String { date.formatted(date: .omitted, time: .shortened) }
}

/// "Last 14 days", opened: the crown moves from day to day, a click each, and the day it is on is bright.
struct FortnightScrub: View {
    let child: WidgetSnapshot.Child
    let days: [Double?]
    /// Which day, 0 the oldest. Starts on yesterday. For checking: "-previewScrubDay 5".
    @State private var day: Double = {
        let asked = UserDefaults.standard.string(forKey: "previewScrubDay").flatMap(Double.init)
        return min(max(asked ?? 13, 0), 13)
    }()

    @State private var turned = false

    var body: some View {
        let index = min(max(Int(day.rounded()), 0), days.count - 1)
        let top = max(days.compactMap { $0 }.max() ?? 1, 1)
        let known = days.compactMap { $0 }
        let mean = known.isEmpty ? nil : known.reduce(0, +) / Double(known.count)
        let today = Calendar.current.startOfDay(for: .now)
        let date = Calendar.current.date(byAdding: .day, value: index - days.count, to: today) ?? today
        VStack(alignment: .leading, spacing: 8) {
            GeometryReader { box in
                // A little air between the two weeks, and every bar the same width.
                HStack(alignment: .bottom, spacing: 9) {
                    ForEach([0, 7], id: \.self) { first in
                        HStack(alignment: .bottom, spacing: 3) {
                            ForEach(Array(days.enumerated()).filter { $0.offset >= first && $0.offset < first + 7 }, id: \.offset) { offset, hours in
                                RoundedRectangle(cornerRadius: 2, style: .continuous)
                                    .fill(offset == index ? Tone.moon : Color.white.opacity(0.35))
                                    .frame(height: max(box.size.height * CGFloat((hours ?? 0) / top), 2))
                                    .opacity(hours == nil && offset != index ? 0.35 : 1)
                                    .frame(maxWidth: .infinity)
                            }
                        }
                    }
                }
                .frame(maxHeight: .infinity, alignment: .bottom)
                .animation(.snappy(duration: 0.2), value: index)
            }
            .frame(height: 60)
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 0) {
                Text(date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated)))
                    .font(.system(.footnote, design: .rounded).weight(.semibold))
                    .foregroundStyle(Tone.moon)
                    .contentTransition(.numericText())
                Text(days[index].map { Elapsed.short(from: Date(timeIntervalSinceReferenceDate: 0), to: Date(timeIntervalSinceReferenceDate: $0 * 3600)) } ?? "–")
                    .rounded(34, .semibold)
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .contentTransition(.numericText())
                Text(days[index] == nil ? "No sleep logged" : (mean.map { "14-day average \(Elapsed.short(from: Date(timeIntervalSinceReferenceDate: 0), to: Date(timeIntervalSinceReferenceDate: $0 * 3600)))" } ?? "Asleep"))
                    .font(.system(.footnote, design: .rounded))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .animation(.snappy(duration: 0.25), value: index)
            .accessibilityElement(children: .combine)
            if !turned { CrownHint() }
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .padding(.horizontal, 6)
        .onChange(of: index) { turned = true }
        .containerBackground(LinearGradient(colors: [Tone.night, .black], startPoint: .top, endPoint: .bottom), for: .navigation)
        .navigationTitle { Text("Day by day").foregroundStyle(Tone.child(child.colourIndex)) }
        .focusable()
        .digitalCrownRotation($day, from: 0, through: Double(days.count - 1), by: 1, sensitivity: .low, isContinuous: false, isHapticFeedbackEnabled: true)
    }
}
