import CoreData
import SwiftUI

/// While a feed or a sleep is running, a bar just above the menu says so on every tab, like the "now playing"
/// bar of a music app (Tom, 8 December 2026). It is a glass capsule with the child's avatar and two lines of
/// words. A tap opens the sheet that feed or sleep already has. A feed has one button, to pause; a sleep has
/// none, so nothing just above the menu can end a sleep by a stray touch.
/// While that child's card is on screen on Today the bar steps away, since the card already says it; it comes
/// back, rising softly, once the card is scrolled off or another tab is showing.
/// Kept: launch with "-debugRunningBand 1" for the first look, a band round the menu in the shape of the sample
/// family's (the child's colour for a feed, the night's for a sleep, never the sample's yellow), and
/// "-debugRunningBand 0" for no bar at all.
enum RunningTrial {
    static var style: Int {
        UserDefaults.standard.object(forKey: "debugRunningBand") == nil ? 2 : UserDefaults.standard.integer(forKey: "debugRunningBand")
    }
    static var on: Bool { style > 0 }
    static var capsule: Bool { style == 2 }
    /// How much room the pages leave at their foot while something runs.
    static var room: Double { capsule ? 66 : SampleWrap.lip }
}

/// Whether the band is up, for the pages (which leave room at their foot) and the sample family's notice
/// (which steps aside to its small pill).
@MainActor
final class RunningNow: ObservableObject {
    static let shared = RunningNow()
    @Published var showing = false
    /// The bar itself is on screen (it is not, on Today, for a child whose card is showing).
    @Published var barUp = false
    /// The children whose cards are on screen on Today.
    @Published var cards: Set<NSManagedObjectID> = []
}

/// Tells the band when a child's card on Today is on screen, so the two never say the same thing at once.
struct CardSeen: ViewModifier {
    let child: NSManagedObjectID
    /// Kept here too: leaving Today's tab takes the card off screen and coming back puts it on, with no
    /// change of place to report.
    @State private var seen = false

    func body(content: Content) -> some View {
        if RunningTrial.on {
            content
                .onGeometryChange(for: Bool.self) { proxy in
                    // Its name and tiles are clear of the top of the screen and of the menu at the foot.
                    let frame = proxy.frame(in: .global)
                    return frame.minY < UIScreen.main.bounds.height - 190 && frame.maxY > 150
                } action: { now in
                    seen = now
                    if now { RunningNow.shared.cards.insert(child) } else { RunningNow.shared.cards.remove(child) }
                }
                .onAppear { if seen { RunningNow.shared.cards.insert(child) } }
                .onDisappear { RunningNow.shared.cards.remove(child) }
        } else {
            content
        }
    }
}

/// One thing that is running: a child's feed or sleep.
struct Running: Identifiable {
    let child: Child
    let event: Event
    let isFeed: Bool
    var id: NSManagedObjectID { event.objectID }

    /// "Ollie feeding · Left · 6 min", "Ollie's feed · Paused", "Bea asleep · 1h 12m".
    func line(now: Date) -> String {
        let name = child.displayName
        if isFeed {
            guard let side = event.runningSide else { return "\(name)'s feed · Paused" }
            return "\(name) feeding · \(side) · \(Elapsed.minutes(event.feedSeconds(side, now: now)))"
        }
        let seconds = event.startedAt.map { event.asleepSeconds(from: $0, to: now) } ?? 0
        return "\(name) asleep · \(Elapsed.short(seconds: seconds))"
    }

    /// The same in two lines, for the capsule: "Ollie feeding" over "Left · 6 min".
    var title: String { isFeed ? "\(child.displayName) feeding" : "\(child.displayName) asleep" }
    func detail(now: Date) -> String {
        if isFeed {
            guard let side = event.runningSide else { return "Paused" }
            return "\(side) · \(Elapsed.minutes(event.feedSeconds(side, now: now)))"
        }
        return Elapsed.short(seconds: event.startedAt.map { event.asleepSeconds(from: $0, to: now) } ?? 0)
    }
}

extension FamilyStore {
    /// Everything running for these children: feeds first, since a feed is the one being watched.
    func running(for children: [Child]) -> [Running] {
        children.compactMap { child in activeFeed(for: child).map { Running(child: child, event: $0, isFeed: true) } }
            + children.compactMap { child in activeSleep(for: child).map { Running(child: child, event: $0, isFeed: false) } }
    }
}

struct RunningBand: ViewModifier {
    @Binding var tab: Int
    let children: [Child]
    @EnvironmentObject private var store: FamilyStore
    @ObservedObject private var now = RunningNow.shared
    /// The system's floating bar, as `SampleWrap` measures it.
    private let inset = 21.0, height = 62.0, band = 5.0, lip = SampleWrap.lip

    func body(content: Content) -> some View {
        if RunningTrial.on, #available(iOS 26, *) {
            content.overlay {
                TimelineView(.periodic(from: .now, by: 5)) { time in
                    let all = store.running(for: store.onScreen(children))
                    // On Today a child whose card is on screen is left out: the card already says it.
                    let shown = all.filter { !(tab == 0 && now.cards.contains($0.child.objectID)) }
                    Group {
                        if let first = shown.first {
                            Group {
                                if RunningTrial.capsule {
                                    capsule(first, others: Array(shown.dropFirst()), now: time.date)
                                } else {
                                    strip(first, others: Array(shown.dropFirst()), now: time.date)
                                }
                            }
                            .transition(.opacity.combined(with: .offset(y: 16)))
                        }
                    }
                    .animation(.easeInOut(duration: 0.35), value: shown.first?.id)
                    .onChange(of: all.isEmpty, initial: true) { _, none in now.showing = !none }
                    .onChange(of: shown.isEmpty, initial: true) { _, none in now.barUp = !none }
                }
            }
        } else {
            content
        }
    }

    private func strip(_ running: Running, others: [Running], now: Date) -> some View {
        let fill = running.isFeed ? Palette.childColour(running.child.colourIndex) : Palette.night
        let ink = running.isFeed ? Palette.ink : Palette.moon
        return GeometryReader { area in
            let bar = CGRect(x: inset, y: area.size.height - inset - height, width: area.size.width - inset * 2, height: height)
            let ring = bar.insetBy(dx: -band, dy: -band)
            let hole = Path(roundedRect: bar, cornerRadius: height / 2, style: .continuous)
            Path(roundedRect: CGRect(x: ring.minX, y: bar.minY - lip, width: ring.width, height: ring.maxY - bar.minY + lip),
                 cornerRadius: height / 2 + band, style: .continuous)
                .subtracting(hole)
                .fill(fill)
                .shadow(color: .black.opacity(0.12), radius: 6, y: 2)
                .mask(Path(CGRect(origin: .zero, size: area.size)).subtracting(hole))
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            HStack(spacing: 8) {
                HStack(spacing: 8) {
                    ChildAvatar(child: running.child, size: 24)
                        .overlay(Circle().strokeBorder(ink.opacity(0.5), lineWidth: 1))
                        .accessibilityHidden(true)
                    Image((running.isFeed ? EventKind.breastfeed : EventKind.sleep).iconName + "-plain")
                        .renderingMode(.template).resizable().scaledToFit().frame(width: 15, height: 15)
                        .accessibilityHidden(true)
                    Text(running.line(now: now))
                        .font(.subheadline.weight(.semibold))
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    // Something else is running too: its child's face, small.
                    ForEach(others) { other in
                        ChildAvatar(child: other.child, size: 18).opacity(0.85).accessibilityHidden(true)
                    }
                    Spacer(minLength: 0)
                }
                .frame(height: 44, alignment: .bottom)
                .padding(.bottom, 6)
                .contentShape(Rectangle())
                .onTapGesture { open(running) }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(running.line(now: now).replacingOccurrences(of: " · ", with: ", "))
                .accessibilityHint(running.isFeed ? "Opens the feed timers" : "Opens this sleep")
                .accessibilityAddTraits(.isButton)
                if running.isFeed, store.canLog {
                    let side = running.event.runningSide
                    Button {
                        Haptics.tap()
                        if let side { store.tapFeedSide(side, for: running.child) } else { open(running) }
                    } label: {
                        Image(systemName: side == nil ? "play.fill" : "pause.fill")
                            .font(.footnote.weight(.bold))
                            .frame(width: 28, height: 28)
                            .background(ink.opacity(0.14), in: Circle())
                            .frame(minWidth: 44, minHeight: 44, alignment: .bottom)
                            .padding(.bottom, 4)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(PressStyle(scale: 0.94))
                    .accessibilityLabel(side == nil ? "Carry on \(running.child.displayName)'s feed" : "Pause \(running.child.displayName)'s feed")
                }
            }
            .foregroundStyle(ink)
            .padding(.leading, 18)
            .padding(.trailing, 12)
            .frame(width: bar.width, height: 44, alignment: .bottom)
            .position(x: bar.midX, y: bar.minY - 22)
            .dynamicTypeSize(...DynamicTypeSize.xLarge)
        }
        .ignoresSafeArea()
    }

    /// The second look: a capsule of its own just above the menu, as a music app shows what is playing.
    private func capsule(_ running: Running, others: [Running], now: Date) -> some View {
        GeometryReader { area in
            let barTop = area.size.height - inset - height
            HStack(spacing: 10) {
                HStack(spacing: 10) {
                    ChildAvatar(child: running.child, size: 36).accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(running.title).font(.subheadline.weight(.semibold))
                        Text(running.detail(now: now)).font(.caption).monospacedDigit().opacity(0.75)
                    }
                    .lineLimit(1)
                    Spacer(minLength: 0)
                    ForEach(others) { other in
                        ChildAvatar(child: other.child, size: 22).opacity(0.85).accessibilityHidden(true)
                    }
                }
                .frame(maxHeight: .infinity)
                .contentShape(Rectangle())
                .onTapGesture { open(running) }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(running.line(now: now).replacingOccurrences(of: " · ", with: ", "))
                .accessibilityHint(running.isFeed ? "Opens the feed timers" : "Opens this sleep")
                .accessibilityAddTraits(.isButton)
                if running.isFeed, store.canLog {
                    let side = running.event.runningSide
                    Button {
                        Haptics.tap()
                        if let side { store.tapFeedSide(side, for: running.child) } else { open(running) }
                    } label: {
                        Image(systemName: side == nil ? "play.fill" : "pause.fill")
                            .font(.title3)
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(PressStyle(scale: 0.9))
                    .accessibilityLabel(side == nil ? "Carry on \(running.child.displayName)'s feed" : "Pause \(running.child.displayName)'s feed")
                } else {
                    Image(EventKind.sleep.iconName + "-plain")
                        .renderingMode(.template).resizable().scaledToFit().frame(width: 20, height: 20)
                        .frame(width: 44, height: 44)
                        .accessibilityHidden(true)
                }
            }
            .foregroundStyle(Palette.ink)
            .padding(.leading, 10)
            .padding(.trailing, 6)
            .frame(width: area.size.width - inset * 2, height: 56)
            .modifier(Glass())
            .position(x: area.size.width / 2, y: barTop - 8 - 28)
            .dynamicTypeSize(...DynamicTypeSize.xLarge)
        }
        .ignoresSafeArea()
    }

    /// The system's glass where there is any, as the menu itself is drawn.
    private struct Glass: ViewModifier {
        func body(content: Content) -> some View {
            if #available(iOS 26, *) {
                content.glassEffect(.regular, in: Capsule())
            } else {
                content.background(.ultraThinMaterial, in: Capsule())
            }
        }
    }

    /// Goes to Today and opens the sheet the child's card would: the feed timers, or the sleep as itself.
    private func open(_ running: Running) {
        guard let id = running.child.id?.uuidString else { return }
        Haptics.tap()
        tab = 0
        OpenedLink.shared.pending = .init(fact: running.isFeed ? "fed" : "asleep", childID: id)
    }
}
