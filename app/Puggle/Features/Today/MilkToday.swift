import SwiftUI

/// How much milk a child has had from bottles today, beside what the family's tin suggests for their age.
/// The tin's figure is a guide to see a day against, not an amount to reach: every baby is different, and
/// the tin says so itself (Clara's ask, 15 November 2026).
struct MilkDay: Equatable {
    /// Millilitres from bottles since midnight.
    let drunk: Double
    let bottles: Int
    let guide: FormulaDay?
    /// Each bottle today with an amount, oldest first, for the bar with a piece for each feed.
    var amounts: [Double] = []

    @MainActor
    init?(child: Child, store: FamilyStore, now: Date = .now) {
        let bottles = store.events(for: child, since: Calendar.current.startOfDay(for: now)).filter { $0.kind == .bottle && $0.isLive }
        let guide = child.birthDate.flatMap { birth in store.formulaGuide()?.table?.formulaDay(birth: birth, now: now) }
        // Nothing to say for a child with no bottles today and no tin to go by.
        guard !bottles.isEmpty || (guide != nil && child.uses(.bottle)) else { return nil }
        self.init(drunk: bottles.reduce(0) { $0 + Double($1.amountML) }, bottles: bottles.count, guide: guide)
        amounts = bottles.sorted { ($0.startedAt ?? .distantPast) < ($1.startedAt ?? .distantPast) }.map { Double($0.amountML) }.filter { $0 > 0 }
    }

    init(drunk: Double, bottles: Int, guide: FormulaDay?) {
        self.drunk = drunk
        self.bottles = bottles
        self.guide = guide
    }

    /// "630 ml today · Tin suggests about 840 ml", for a child's card on Today.
    var line: String? {
        guard drunk > 0 else { return nil }
        let today = "\(Units.volume(drunk)) today"
        return guide.map { "\(today) · Tin suggests about \($0.totalWords)" } ?? today
    }

    /// "630 of 840 ml", or "630 of 840 ml today"; without a tin, "630 ml" or "630 ml today". For the shorter
    /// places the milk can sit (see `MilkPlace`).
    func short(today: Bool) -> String? {
        guard drunk > 0 else { return nil }
        let tail = today ? " today" : ""
        guard let guide else { return Units.volume(drunk) + tail }
        let number = Units.volume(drunk).split(separator: " ").first.map(String.init) ?? Units.volume(drunk)
        // A tin that gives a range ("3-4 feeds"): both ends were too much to take in at a glance (Tom, 9 December
        // 2026). The card says "up to" the top; the sheet behind the line has both ends and the tin's table.
        let top = Units.volume(Double(guide.total))
        guard guide.most > guide.feeds else { return "\(number) of \(top)" + tail }
        switch MilkRange.now {
        case .upTo: return "\(number) of up to \(top)" + tail
        case .alone: return Units.volume(drunk) + tail
        case .both: return "\(number) of \(guide.totalWords)" + tail
        }
    }

    /// "630 ml in 3 bottles".
    var summary: String {
        guard bottles > 0 else { return "No bottles yet today" }
        guard drunk > 0 else { return bottles == 1 ? "1 bottle" : "\(bottles) bottles" }
        return "\(Units.volume(drunk)) in \(bottles == 1 ? "1 bottle" : "\(bottles) bottles")"
    }

    /// "The tin suggests about 840 ml a day at 6 months: 4 feeds of 210 ml, 28 scoops."
    var guideLine: String? {
        guard let guide else { return nil }
        let scoops = guide.scoopsWords.map { ", \($0) scoops" } ?? ""
        return "The tin suggests about \(guide.totalWords) a day at \(guide.age): "
            + "\(guide.feedsWords) feeds of \(Units.volume(Double(guide.water)))\(scoops)."
    }

    /// How far through the tin's day, from 0 to 1. Past it is still 1: there is nothing to go over.
    var share: Double? { guide.map { min(drunk / Double(max($0.total, 1)), 1) } }
}

/// The card in a child's day: the total, a quiet bar against the tin, and the tin's own figures.
struct MilkTodayCard: View {
    let day: MilkDay

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Milk today").font(.footnote.weight(.semibold)).foregroundStyle(Palette.muted)
            Text(day.summary).font(.title3.weight(.semibold)).monospacedDigit()
            // The bar used to fill towards the tin's figure, which can read as an amount to reach (review,
            // 4 December 2026). Tom's choice: the bar runs on past the tin's figure and breaks into two pieces
            // there, so nothing looks unfinished. Kept: "-debugMilkBar tick" marks the place with a line,
            // "words" leaves the bar out, and "bar" is the bar as it was.
            let style = UserDefaults.standard.string(forKey: "debugMilkBar") ?? "split"
            if style == "split", let guide = day.guide {
                let whole = max(Double(guide.total) * 1.35, day.drunk * 1.1, 1)
                GeometryReader { geometry in
                    let wide = geometry.size.width, gap: CGFloat = 4
                    let at = wide * Double(guide.total) / whole
                    let pieces = HStack(spacing: gap) {
                        Capsule().frame(width: max(at - gap / 2, 0))
                        Capsule()
                    }
                    ZStack(alignment: .leading) {
                        pieces.foregroundStyle(Palette.field)
                        Capsule().fill(Palette.iconYellow)
                            .frame(width: day.drunk > 0 ? max(wide * day.drunk / whole, 8) : 0)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .mask { pieces }
                    }
                }
                .frame(height: 8)
                .accessibilityHidden(true)
            } else if style == "tick", let guide = day.guide {
                let whole = max(Double(guide.total) * 1.35, day.drunk * 1.1, 1)
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Palette.field).frame(height: 8)
                        Capsule().fill(Palette.iconYellow).frame(width: day.drunk > 0 ? max(geometry.size.width * day.drunk / whole, 8) : 0, height: 8)
                        Rectangle().fill(Palette.muted).frame(width: 2, height: 16)
                            .offset(x: geometry.size.width * Double(guide.total) / whole - 1)
                    }
                    .frame(height: 16)
                }
                .frame(height: 16)
                .accessibilityHidden(true)
            } else if style == "bar", let share = day.share {
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Palette.field)
                        Capsule().fill(Palette.iconYellow).frame(width: max(geometry.size.width * share, share > 0 ? 8 : 0))
                    }
                }
                .frame(height: 8)
                .accessibilityHidden(true)
            }
            if let guide = day.guideLine {
                Text(guide)
                    .font(.footnote)
                    .foregroundStyle(Palette.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.paper, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

/// How the card words a tin that gives a range of feeds: "510 of up to 900 ml today".
/// Kept: launch with "-debugMilkRange 1" for "510 ml today" with the bar alone, 2 for both ends ("510 of 720 to 900 ml today").
enum MilkRange: Int {
    case upTo, alone, both
    static var now: MilkRange { MilkRange(rawValue: UserDefaults.standard.integer(forKey: "debugMilkRange")) ?? .upTo }
}

/// Behind the milk line on a child's card: the day against the tin, and the tin's own table. One sheet, with
/// nothing opened over it.
struct MilkSheet: View {
    @EnvironmentObject private var store: FamilyStore
    @Environment(\.dismiss) private var dismiss
    let child: Child

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(child.displayName)'s milk").displayFont(28)
                        if let line = child.ageLine() { Text(line).foregroundStyle(Palette.muted) }
                    }
                    if let day = MilkDay(child: child, store: store) { MilkTodayCard(day: day) }
                    if let tin = store.formulaGuide(), let table = tin.table, !table.rows.isEmpty {
                        TableCard(table: table, heading: "From the tin: \(tin.name ?? "Formula")")
                    }
                    Text("The tin is a guide. Every baby is different, and some days they take more or less.")
                        .font(.footnote)
                        .foregroundStyle(Palette.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(20)
            }
            .background(Palette.sand.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
            }
        }
    }
}

/// Where the milk today sits on a child's card: a short line under the tiles ("510 of 900 ml today") with a bar
/// in pieces, one for each bottle and the rest in even pieces for the tin's feeds still to come (Tom, 8 December
/// 2026). Without a tin there is no bar, only "510 ml today".
/// Kept: launch with "-debugMilkLine 0" for the line as it was ("510 ml today · Tin suggests about 900 ml"),
/// 1 inside the Fed tile, 2 a chip, 3 under the name, 4 the short line with a plain bar, 5 the short line alone,
/// 6 not on the card, 8 the tin's feeds as even slots that fill across.
enum MilkPlace: Int {
    case line, inFed, chip, underName, bar, short, none, pieces, slots
    static var now: MilkPlace {
        guard UserDefaults.standard.object(forKey: "debugMilkLine") != nil else { return .pieces }
        return MilkPlace(rawValue: UserDefaults.standard.integer(forKey: "debugMilkLine")) ?? .pieces
    }
}
