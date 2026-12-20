import SwiftUI

/// A card that rises from the foot of the screen the first time something matters, with a small drawing of
/// the thing itself, one headline, one sentence or two and one button (Tom, 9 December 2026). One idea to a
/// card; a flow is a few cards with dots. Each shows once on this iPhone, one at most each time the app is
/// opened, and never over a sheet.
///
/// The copy follows `docs/writing-guide.md`: "the app", never "we"; buttons start with a verb; headings are
/// two lines broken by hand, and the last two words of the text stay together, so no word is left alone on
/// a line.
///
/// To see one at will: "-debugIntro running", "-debugIntro hold" or "-debugIntro tin", with
/// "-debugIntroPage 1" or 2 for the later cards of the tin's flow.
struct IntroPage: Identifiable {
    let id: Int
    let picture: AnyView
    let title: String
    let words: String
    let button: String

    /// The text with its last two words tied, so the last line is never one word.
    var tied: String {
        guard let space = words.lastIndex(of: " ") else { return words }
        return words.replacingCharacters(in: space...space, with: "\u{00A0}")
    }
}

enum Intro: String, Identifiable {
    case running, hold, tin
    var id: String { rawValue }

    /// The one asked for at launch, for pictures and checking.
    static var debug: Intro? { UserDefaults.standard.string(forKey: "debugIntro").flatMap(Intro.init) }
    /// The automated audit opens the sample family and wants no card in its way. "-debugIntroLive 1" lets
    /// the cards come up by themselves there, for checking.
    static var live: Bool {
        UserDefaults.standard.string(forKey: "uitest") != "1" || UserDefaults.standard.bool(forKey: "debugIntroLive")
    }

    private var key: String { "introSeen.\(rawValue)" }
    var seen: Bool { UserDefaults.standard.bool(forKey: key) }
    func markSeen() { UserDefaults.standard.set(true, forKey: key) }

    var pages: [IntroPage] {
        switch self {
        case .running:
            return [IntroPage(id: 0, picture: AnyView(RunningPicture()), title: "A running feed or sleep\nstays in reach",
                              words: "It sits above the menu on every page. Tap it to open the timer.",
                              button: "Continue")]
        case .hold:
            return [IntroPage(id: 0, picture: AnyView(HoldPicture()), title: "Touch and hold\nfor shortcuts",
                              words: "Hold a tile to log the usual thing in one go. A tap still opens everything.",
                              button: "Continue")]
        case .tin:
            return [
                IntroPage(id: 0, picture: AnyView(TinPicture(step: 0)), title: "Take a photo of\nthe table on the tin",
                          words: "The app copies out the water, scoops and feeds for each age.",
                          button: "Continue"),
                IntroPage(id: 1, picture: AnyView(TinPicture(step: 1)), title: "Check each number\nagainst the tin",
                          words: "A round tin is hard to read. The app marks any number it isn't sure of.",
                          button: "Continue"),
                IntroPage(id: 2, picture: AnyView(TinPicture(step: 2)), title: "See the day\nbeside the tin",
                          words: "Today's bottles show next to what the tin suggests. It's a guide, and every baby is different.",
                          button: "Read the tin"),
            ]
        }
    }
}

extension Intro {
    /// What Help calls it (20 December 2026).
    var helpTitle: String {
        switch self {
        case .hold: "Show touch and hold"
        case .running: "Show the bar above the menu"
        case .tin: "Show reading a tin"
        }
    }

    /// The same cards for Help, where the last button leads nowhere but back: it says Close.
    var pagesAgain: [IntroPage] {
        var all = pages
        if let last = all.last {
            all[all.count - 1] = IntroPage(id: last.id, picture: last.picture, title: last.title, words: last.words, button: "Close")
        }
        return all
    }
}

struct IntroCard: View {
    let pages: [IntroPage]
    @State var page: Int = 0
    let onDone: () -> Void
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// How far the card has been pulled down. Past a third of the way it closes.
    @State private var pulled: CGFloat = 0
    /// The words arrive a moment after the card.
    @State private var landed = false

    var body: some View {
        let shown = pages[min(page, pages.count - 1)]
        let big = textSize.isAccessibilitySize
        VStack(spacing: 0) {
            ZStack(alignment: .topLeading) {
                LinearGradient(colors: [Palette.harbour.opacity(0.10), Palette.harbour.opacity(0.30)], startPoint: .top, endPoint: .bottom)
                // A trial: slow, soft shapes behind the drawing. "-debugDrift 1".
                if DriftField.trial, !big { DriftField(tint: Palette.paper, count: 8, strength: 0.5) }
                if !big {
                    shown.picture
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .id(shown.id)
                        .transition(.opacity)
                        .accessibilityHidden(true)
                }
                Button(action: onDone) {
                    Image(systemName: "xmark")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Palette.ink)
                        .frame(width: 40, height: 40)
                        .background(Palette.input, in: Circle())
                        .overlay(Circle().stroke(Palette.ink.opacity(0.12)))
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(PressStyle(scale: 0.9))
                .accessibilityLabel("Close")
                .padding(12)
            }
            .frame(height: big ? 68 : 230)
            .background(Palette.paper)
            VStack(spacing: 8) {
                Text(big ? shown.title.replacingOccurrences(of: "\n", with: " ") : shown.title)
                    .displayFont(24)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityLabel(shown.title.replacingOccurrences(of: "\n", with: " "))
                    .id("title \(shown.id)")
                    .transition(.opacity.combined(with: .offset(y: 6)))
                // Room for three lines on every card, so the button never moves between cards.
                Text(shown.tied)
                    .font(.callout)
                    .foregroundStyle(Palette.muted)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(minHeight: big ? 0 : 64, alignment: .top)
                    .id("words \(shown.id)")
                    .transition(.opacity.combined(with: .offset(y: 6)))
                if pages.count > 1 {
                    HStack(spacing: 6) {
                        ForEach(pages) { one in
                            // The dot for this card is a short bar.
                            Capsule().fill(Palette.ink.opacity(one.id == shown.id ? 0.9 : 0.25))
                                .frame(width: one.id == shown.id ? 16 : 6, height: 6)
                        }
                    }
                    .accessibilityElement()
                    .accessibilityLabel("Card \(shown.id + 1) of \(pages.count)")
                }
                Button {
                    Haptics.tap()
                    if page + 1 < pages.count {
                        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.25)) { page += 1 }
                    } else {
                        onDone()
                    }
                } label: {
                    Text(shown.button)
                        .font(.headline)
                        .foregroundStyle(Palette.paper)
                        .frame(maxWidth: .infinity, minHeight: 52)
                        .background(Palette.ink, in: Capsule())
                        .contentTransition(.opacity)
                }
                .buttonStyle(PressStyle(scale: 0.97))
                .padding(.top, 10)
            }
            .foregroundStyle(Palette.ink)
            .opacity(landed ? 1 : 0)
            .offset(y: landed ? 0 : 10)
            .padding(.horizontal, 24)
            .padding(.top, 22)
            .padding(.bottom, 24)
            .background(Palette.paper)
        }
        .clipShape(RoundedRectangle(cornerRadius: 40, style: .continuous))
        .padding(.horizontal, 8)
        .padding(.bottom, 8)
        .offset(y: pulled)
        // Pulled down it follows the finger, and lets go past a third of the way. Pulled up it barely gives.
        .gesture(DragGesture(minimumDistance: 8)
            .onChanged { drag in pulled = drag.translation.height > 0 ? drag.translation.height : drag.translation.height / 8 }
            .onEnded { drag in
                if drag.translation.height > 130 || drag.predictedEndTranslation.height > 320 {
                    onDone()
                } else {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) { pulled = 0 }
                }
            })
        .onAppear {
            Haptics.tap()
            guard !reduceMotion else { landed = true; return }
            withAnimation(.easeOut(duration: 0.35).delay(0.18)) { landed = true }
        }
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape, onDone)
    }
}

/// The card over whatever it is put on, with the page dimmed behind it. It rises from the foot.
struct IntroOver: ViewModifier {
    @Binding var showing: Intro?
    var startPage = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content.overlay(alignment: .bottom) {
            ZStack(alignment: .bottom) {
                if let intro = showing {
                    Color.black.opacity(0.35).ignoresSafeArea()
                        .onTapGesture { showing = nil }
                        .accessibilityHidden(true)
                        .transition(.opacity)
                    IntroCard(pages: intro.pages, page: startPage) { showing = nil }
                        .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
                        .zIndex(1)
                }
            }
            .animation(reduceMotion ? .easeInOut(duration: 0.2) : .spring(response: 0.45, dampingFraction: 0.86), value: showing)
        }
    }
}

/// Over the whole app: the running bar's card the first time the bar comes up, and touch and hold the first
/// time Today is open with a child to log for.
struct IntroHook: ViewModifier {
    let tab: Int
    let hasChildren: Bool
    @EnvironmentObject private var store: FamilyStore
    @ObservedObject private var running = RunningNow.shared
    @Environment(\.appLocked) private var appLocked
    @State private var showing: Intro?
    /// One card at most each time the app is opened.
    @State private var shownThisLaunch = false

    func body(content: Content) -> some View {
        content
            .modifier(IntroOver(showing: $showing, startPage: UserDefaults.standard.integer(forKey: "debugIntroPage")))
            .task {
                guard let asked = Intro.debug else { return }
                try? await Task.sleep(for: .seconds(1))
                showing = asked
            }
            .task(id: "\(tab) \(hasChildren) \(appLocked)") {
                // Touch and hold: once Today has settled, for someone who can log.
                guard tab == 0, hasChildren, store.canLog else { return }
                try? await Task.sleep(for: .seconds(1.5))
                guard !Task.isCancelled else { return }
                offer(.hold)
            }
            .onChange(of: running.barUp) { _, up in
                guard up else { return }
                Task {
                    // After the bar has come in, so the card points at something already there.
                    try? await Task.sleep(for: .seconds(0.8))
                    if running.barUp { offer(.running) }
                }
            }
    }

    private func offer(_ intro: Intro) {
        guard Intro.live, Intro.debug == nil, !appLocked, showing == nil, !shownThisLaunch, !intro.seen else { return }
        shownThisLaunch = true
        intro.markSeen()
        showing = intro
    }
}

/// Before the camera, the first time a tin is read: the three cards, inside the reader's own sheet.
struct TinIntro: ViewModifier {
    @State private var showing: Intro?

    func body(content: Content) -> some View {
        content
            .modifier(IntroOver(showing: $showing))
            .onAppear {
                guard Intro.live, !Intro.tin.seen else { return }
                Intro.tin.markSeen()
                showing = .tin
            }
    }
}

// MARK: The pictures: small drawings of the thing itself, each with one quiet movement

/// Counts up through a drawing's steps and starts again, for its movement. With Reduce Motion it stays on
/// the last step, where everything is in place.
private struct Steps: ViewModifier {
    @Binding var step: Int
    let count: Int
    /// Seconds each step is held.
    let beat: Double
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content.task {
            guard !reduceMotion else { step = count - 1; return }
            step = 0
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(beat))
                guard !Task.isCancelled else { return }
                withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) { step = (step + 1) % count }
            }
        }
    }
}

/// The foot of a phone: the glass bar for a running feed comes up, and stays while the pages change.
private struct RunningPicture: View {
    /// 0 no bar yet; 1 to 5 the bar is up and the menu moves along a page each time; 6 a rest.
    @State private var step = 0
    private let icons = ["house.fill", "calendar", "chart.bar.fill", "person.2.fill", "book.closed.fill"]

    var body: some View {
        let up = step > 0
        let page = up ? min(step - 1, icons.count - 1) : 0
        VStack(spacing: 10) {
            Spacer(minLength: 0)
            HStack(spacing: 10) {
                Circle().fill(Palette.childColours[0]).frame(width: 30, height: 30)
                    .overlay(Text("O").font(.caption.weight(.bold)).foregroundStyle(Palette.ink))
                VStack(alignment: .leading, spacing: 1) {
                    Text("Ollie is feeding").font(.footnote.weight(.semibold))
                    Text("Left · \(6 + page) min").font(.caption2).monospacedDigit().opacity(0.7)
                        .contentTransition(.numericText())
                }
                Spacer(minLength: 0)
                Image(systemName: "pause.fill").font(.subheadline)
            }
            .foregroundStyle(Palette.ink)
            .padding(.horizontal, 12)
            .frame(height: 46)
            .background(Palette.input, in: Capsule())
            .overlay(Capsule().stroke(Palette.ink.opacity(0.12)))
            .shadow(color: .black.opacity(0.12), radius: 8, y: 3)
            .opacity(up ? 1 : 0)
            .offset(y: up ? 0 : 14)
            .scaleEffect(up ? 1 : 0.96)
            HStack {
                ForEach(Array(icons.enumerated()), id: \.offset) { index, name in
                    Image(systemName: name).font(.body).frame(maxWidth: .infinity)
                        .foregroundStyle(Palette.ink.opacity(index == page ? 0.9 : 0.3))
                        .scaleEffect(index == page ? 1.08 : 1)
                }
            }
            .frame(height: 44)
            .background(Palette.field, in: Capsule())
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 18)
        .frame(width: 250, height: 170)
        .background(Palette.paper, in: UnevenRoundedRectangle(bottomLeadingRadius: 38, bottomTrailingRadius: 38, style: .continuous))
        .overlay(UnevenRoundedRectangle(bottomLeadingRadius: 38, bottomTrailingRadius: 38, style: .continuous).stroke(Palette.harbour.opacity(0.35)))
        .frame(maxHeight: .infinity, alignment: .top)
        .modifier(Steps(step: $step, count: 7, beat: 0.9))
    }
}

/// A tile under a finger: the finger comes down, the tile gives, and the menu opens from it.
private struct HoldPicture: View {
    /// 0 at rest; 1 the finger is down; 2 and 3 the menu is open; 4 a rest.
    @State private var step = 0

    var body: some View {
        let down = step == 1 || step == 2 || step == 3
        let open = step == 2 || step == 3
        HStack(alignment: .top, spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Label("Fed", systemImage: "drop.fill").font(.caption).foregroundStyle(Palette.muted)
                Text("2h 10m").font(.headline).monospacedDigit()
            }
            .foregroundStyle(Palette.ink)
            .padding(12)
            .frame(width: 96, alignment: .leading)
            .background(Palette.field, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .scaleEffect(down ? 0.95 : 1)
            .overlay(alignment: .bottomTrailing) {
                Circle().stroke(Palette.harbour.opacity(0.7), lineWidth: 2).frame(width: 34, height: 34)
                    .background(Circle().fill(Palette.harbour.opacity(down ? 0.32 : 0.12)))
                    .scaleEffect(down ? 0.82 : 1.1)
                    .opacity(step == 4 ? 0 : 1)
                    .offset(x: 8, y: 10)
            }
            .padding(.top, 26)
            VStack(alignment: .leading, spacing: 0) {
                Text("Ollie's feed").font(.caption2).foregroundStyle(Palette.muted).padding(.vertical, 8)
                ForEach(["Same bottle again, 150 ml", "Start breastfeed, left", "Start breastfeed, right"], id: \.self) { row in
                    Divider().opacity(0.5)
                    Text(row).font(.footnote).foregroundStyle(Palette.ink).padding(.vertical, 9)
                }
            }
            .padding(.horizontal, 14)
            .frame(width: 196, alignment: .leading)
            .background(Palette.input, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .shadow(color: .black.opacity(0.14), radius: 10, y: 4)
            .scaleEffect(open ? 1 : 0.86, anchor: .topLeading)
            .opacity(open ? 1 : 0)
        }
        .padding(.top, 34)
        .frame(maxHeight: .infinity, alignment: .top)
        .modifier(Steps(step: $step, count: 5, beat: 0.8))
    }
}

/// The tin's table: under the camera, then with a number to check, then the day's bar beside it.
private struct TinPicture: View {
    let step: Int
    /// The drawing's own movement: the camera closing in, the marked number, the bar filling.
    @State private var beat = 0
    private let rows = [("2 to 4 weeks", "90 ml", "3", "6"), ("1 to 2 months", "120 ml", "4", "5"), ("3 to 5 months", "180 ml", "6", "5")]

    var body: some View {
        VStack(spacing: 12) {
            if step < 2 {
                VStack(spacing: 0) {
                    row("Age", "Water", "Scoops", "Feeds", head: true)
                    ForEach(Array(rows.enumerated()), id: \.offset) { index, one in
                        Divider().opacity(0.5)
                        row(one.0, one.1, one.2, one.3, doubt: step == 1 && index == 1)
                            // Under the camera the rows are read one at a time.
                            .opacity(step == 0 && beat <= index ? 0.35 : 1)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .frame(width: 270)
                .background(Palette.input, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay {
                    if step == 0 {
                        // The camera's corners, closing in.
                        ForEach(0..<4, id: \.self) { corner in
                            CornerMark().stroke(Palette.harbour, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                                .frame(width: 22, height: 22)
                                .rotationEffect(.degrees(Double(corner) * 90))
                                .frame(maxWidth: .infinity, maxHeight: .infinity,
                                       alignment: [.topLeading, .topTrailing, .bottomTrailing, .bottomLeading][corner])
                                .padding(beat == 0 ? -16 : -8)
                        }
                    }
                }
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    Label("\(min(beat, 3) * 170) of 900 ml today", systemImage: "drop.fill").font(.footnote).foregroundStyle(Palette.muted)
                        .monospacedDigit()
                        .contentTransition(.numericText())
                    HStack(spacing: 3) {
                        ForEach(0..<5, id: \.self) { index in
                            Capsule().fill(Palette.ink.opacity(index < min(beat, 3) ? 0.8 : 0.2)).frame(height: 6)
                        }
                    }
                    Divider().opacity(0.5)
                    row("3 to 5 months", "180 ml", "6", "5")
                }
                .padding(14)
                .frame(width: 270)
                .background(Palette.input, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
        }
        .padding(.top, step < 2 ? 56 : 76)
        .frame(maxHeight: .infinity, alignment: .top)
        .modifier(Steps(step: $beat, count: step == 1 ? 2 : 6, beat: step == 1 ? 0.9 : 0.7))
    }

    private func row(_ age: String, _ water: String, _ scoops: String, _ feeds: String, head: Bool = false, doubt: Bool = false) -> some View {
        HStack(spacing: 0) {
            Text(age).frame(maxWidth: .infinity, alignment: .leading)
            Text(water).frame(width: 52, alignment: .trailing)
            Text(scoops).frame(width: 48, alignment: .trailing)
            Text(feeds)
                .padding(.horizontal, doubt ? 6 : 0)
                .background {
                    if doubt {
                        // The number to check: its ring breathes.
                        RoundedRectangle(cornerRadius: 5).stroke(Palette.harbour, lineWidth: 1.5).padding(.vertical, -2)
                            .background(RoundedRectangle(cornerRadius: 5).fill(Palette.harbour.opacity(beat == 1 ? 0.18 : 0)).padding(.vertical, -2))
                            .scaleEffect(beat == 1 ? 1.12 : 1)
                    }
                }
                .frame(width: 44, alignment: .trailing)
        }
        .font(head ? .caption2.weight(.semibold) : .caption)
        .foregroundStyle(head ? Palette.muted : Palette.ink)
        .monospacedDigit()
        .padding(.vertical, 6)
    }
}

private struct CornerMark: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        return path
    }
}
