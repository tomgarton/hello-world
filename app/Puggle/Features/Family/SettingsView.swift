import SwiftUI
import CoreData

/// The keys for what a person chooses for themselves, on their own phone.
enum Setting {
    static let yourName = "yourName"
    static let appearance = "appearance"
    static let justLog = "justLog"
    /// How Today is laid out: "children" (the default) or "tiles". See `TodayLayout`.
    static let todayLayout = "todayLayout"
    /// A notice two days before a child reaches a new row on a saved tin.
    static let rowNotices = "rowNotices"
    static let pottyStickers = "pottyStickers"
    /// Play and potty stamps wait until a child is 18 months old; this brings them out sooner.
    static let playEarly = "playEarly"
    /// On the play pad, a stamp fades and stops after eight presses until an ink pad is pressed. Off unless chosen.
    static let stampInkRunsOut = "stampInkRunsOut"
    static let lockScreenGlance = "lockScreenGlance"
    static let lockScreenInitials = "lockScreenInitials"
    static let haptics = "haptics"
    static let tilesCustom = "tilesCustom"
    static let tilesMain = "tilesMain"
    static let tilesHidden = "tilesHidden"
    static let appLock = "appLock"
    /// The fill in the activity icons: "yellow", "own" or "child". See `IconColour`.
    static let iconColour = "iconColour"
    /// The person's own colour for the icons, as 0xRRGGBB.
    static let iconColourOwn = "iconColourOwn"
    /// Set by the "Night look" Focus filter, not by a switch in the app.
    static let focusNight = "focusNight"

    /// When the night look comes on by itself: "off", "hours", "sleep" or "both".
    static let nightMode = "nightMode"
    /// The night hours, as minutes after midnight. The range may wrap past midnight.
    static let nightFrom = "nightFrom"
    static let nightUntil = "nightUntil"
    static let nightModeDefault = "hours"
    /// 21:00 to 06:00, so the small hours are covered.
    static let nightFromDefault = 21 * 60
    static let nightUntilDefault = 6 * 60

    /// Stored for later. Entries are still shown in millilitres, grams and Celsius.
    static let volumeUnit = "volumeUnit"           // "ml" or "oz"
    static let weightUnit = "weightUnit"           // "g" or "lb"
    static let temperatureUnit = "temperatureUnit" // "c" or "f"
}

/// Settings, reached from the Family tab.
///
/// Grouped by what a parent is trying to do (Tom, 15 November 2026: it felt crammed and confusing):
/// what Today shows, how the app looks, what shows away from the app, the children, privacy
/// and data, and help. Every section has a heading. A line of help sits inside the row it explains, so it
/// is never read as being about the whole group. Appearance, units, weather and reminders have their own screens.
struct SettingsView: View {
    @Environment(\.dynamicTypeSize) private var rowTextSize
    @EnvironmentObject private var sample: SampleFamily
    @AppStorage(Setting.justLog) private var justLog = false
    @AppStorage(Setting.todayLayout) private var todayLayout = TodayLayout.children.rawValue
    @AppStorage(Setting.pottyStickers) private var stickersOn = true
    @AppStorage(Setting.stampInkRunsOut) private var inkRunsOut = false
    @AppStorage(Setting.playEarly) private var playEarly = false
    @FetchRequest(sortDescriptors: [SortDescriptor(\Child.createdAt)],
                  predicate: NSPredicate(format: "archived != YES")) private var allChildren: FetchedResults<Child>
    /// Whether anyone in the family on screen is old enough for the play pad and potty stamps.
    private var someoneCanPlay: Bool { store.onScreen(allChildren).contains { $0.oldEnoughToPlay } }
    @AppStorage(Setting.lockScreenGlance) private var glanceOn = true
    @AppStorage(Setting.lockScreenInitials) private var initialsOnly = false
    @AppStorage(Setting.haptics) private var hapticsOn = true
    @AppStorage(Setting.appLock) private var lockOn = false
    @AppStorage(Setting.appearance) private var appearance = "system"
    @AppStorage(WeatherWatch.onKey) private var weatherOn = false
    @AppStorage(SpecialDay.onKey) private var specialDaysOn = true
    @EnvironmentObject private var store: FamilyStore

    var body: some View {
        List {
            todaySection
            lookSection
            awaySection
            childrenSection
            privacySection
            helpSection
            testSection
        }
        .listSectionSpacing(28)
        .environment(\.defaultMinListRowHeight, 50)
        .scrollContentBackground(.hidden)
        .background(Palette.sand)
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
    }

    /// A group's heading, with a small icon so the groups can be told apart at a glance (Tom, 15 November 2026).
    private func heading(_ title: String, _ symbol: String) -> some View {
        HStack(spacing: 7) {
            Image(systemName: symbol).font(.footnote.weight(.semibold)).frame(width: 20).accessibilityHidden(true)
            Text(title).font(.subheadline.weight(.semibold))
        }
        .foregroundStyle(Palette.ink)
        .textCase(nil)
        .padding(.bottom, 2)
    }

    /// A row's name with one line of help under it.
    private func named(_ title: String, _ help: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).foregroundStyle(Palette.ink)
            Text(help).font(.footnote).foregroundStyle(Palette.muted).fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, 3)
    }

    /// A setting with a menu beside it. At the largest text sizes the menu goes underneath, where its value
    /// has the whole width: beside the words it was cut to "C…first".
    @ViewBuilder private func menuRow<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        if rowTextSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 4) { content() }
        } else {
            HStack { content() }
        }
    }

    private var todaySection: some View {
        Section {
            menuRow {
                named("Layout", todayLayout == TodayLayout.tiles.rawValue ? "One set of tiles for the family, under the children."
                                                                          : "Each child has their own facts and actions.")
                Spacer(minLength: 8)
                Picker("Layout", selection: $todayLayout) {
                    ForEach(TodayLayout.allCases) { Text($0.title).tag($0.rawValue) }
                }
                .labelsHidden()
                .tint(Palette.muted)
            }
            menuRow {
                named("Show", justLog ? "Only the buttons for logging. Everything is still saved."
                                      : "Timers, the day's totals and Insights.")
                Spacer(minLength: 8)
                Picker("Show", selection: $justLog) {
                    Text("Everything").tag(false)
                    Text("Just logging").tag(true)
                }
                .labelsHidden()
                .tint(Palette.muted)
            }
            .onChange(of: justLog) { _, _ in LiveTimers.shared.sync(with: FamilyStore.live) }
            NavigationLink { WeatherSettingsView() } label: {
                LabeledContent("Weather", value: weatherOn ? "On" : "Off")
            }
            Toggle(isOn: $specialDaysOn) {
                named("Special days", "Fireworks, pumpkins, eggs and lights in the picture, on the days they're marked where you are.")
            }
        } header: {
            heading("Today", "sun.max")
        }
        .listRowBackground(Palette.paper)
    }

    private var lookSection: some View {
        Section {
            NavigationLink { AppearanceSettingsView() } label: {
                LabeledContent("Appearance and night", value: appearance == "light" ? "Light" : appearance == "dark" ? "Dark" : "Same as iPhone")
            }
            NavigationLink("Units and words") { UnitsSettingsView() }
            Toggle(isOn: $hapticsOn) { named("Touch feedback", "A small tap when something is saved.") }
        } header: {
            heading("Look and feel", "paintbrush")
        }
        .listRowBackground(Palette.paper)
    }

    private var awaySection: some View {
        Section {
            if !justLog {
                Toggle(isOn: $glanceOn) {
                    named("Last feed on the Lock Screen", "Also in the Dynamic Island. Sleep and feed timers always show.")
                }
                .onChange(of: glanceOn) { _, _ in LiveTimers.shared.sync(with: FamilyStore.live) }
            }
            // For a Lock Screen others can see (Tom, 20 November 2026).
            Toggle(isOn: $initialsOnly) {
                named("Initials only on the Lock Screen", "A first letter instead of a name, there and in the Dynamic Island. The app shows full names.")
            }
            .onChange(of: initialsOnly) { _, _ in LiveTimers.shared.sync(with: FamilyStore.live) }
            NavigationLink("Reminders") { RemindersView() }
            NavigationLink("Siri and shortcuts") { SiriView() }
        } header: {
            heading("Away from the app", "iphone")
        }
        .listRowBackground(Palette.paper)
    }

    private var childrenSection: some View {
        Section {
            if !someoneCanPlay {
                Toggle(isOn: $playEarly) { named("Play and stamps now", "They appear by themselves once a child is 18 months old.") }
            }
            if someoneCanPlay || playEarly {
                Toggle(isOn: $stickersOn) { named("Stamps after the potty", "Five stamps earn a sticker.") }
                Toggle(isOn: $inkRunsOut) { named("Stamps run out of ink", "On the play pad, a stamp fades until an ink pad is pressed again.") }
            }
        } header: {
            heading("Children", "figure.and.child.holdinghands")
        }
        .listRowBackground(Palette.paper)
    }

    private var privacySection: some View {
        Section {
            Toggle(isOn: Binding(get: { lockOn }, set: { wanted in
                // Ask before changing it either way, so only the phone's owner can.
                Task {
                    if await AppLock.authenticate(reason: wanted ? "Turn on the lock" : "Turn off the lock") {
                        lockOn = wanted
                    }
                }
            })) {
                named("Lock with Face ID", "Asked each time the app opens. Siri and Lock Screen timers still work.")
            }
            SyncRow()
            NavigationLink("Your data") { YourDataView() }
        } header: {
            heading("Privacy and data", "lock")
        }
        .listRowBackground(Palette.paper)
    }

    private var helpSection: some View {
        Section {
            NavigationLink("Help and about") { HelpView() }
            Button { if sample.isOn { sample.leave() } else { sample.start() } } label: {
                sample.isOn
                    ? named("Leave the sample family", "Your own family comes back.")
                    : named("Try out a sample family", "2 made-up children and 2 weeks of entries. Your family is untouched.")
            }
        } header: {
            heading("Help", "questionmark.circle")
        }
        .listRowBackground(Palette.paper)
    }

    @State private var readingBook = false
    @State private var readingPassport = false
    @AppStorage("slidingTabBar") private var slidingTabBar = false

    @ViewBuilder private var testSection: some View {
        if TesterDetail.on {
            Section {
                NavigationLink { FeedbackView() } label: {
                    LabeledContent("Feedback notes", value: FeedbackNotes.load().isEmpty ? "" : "\(FeedbackNotes.load().count)")
                }
                NavigationLink("iCloud check") { CloudCheckView() }
                // Every scene and room at each time of day, with any weather, season and moon (Tom, 20 November 2026).
                NavigationLink("Every scene") { SceneBrowserView() }
                // A first try at a board book, to get a feel for the pages and flaps (Tom, 16 November 2026).
                Button { readingBook = true } label: {
                    named("Board book", "One Boot, as a rough storyboard. Turn the pages and lift the flaps.")
                }
                .fullScreenCover(isPresented: $readingBook) { BoardBookView(book: .oneBoot) }
                // A trial of the book of firsts as a passport (Tom, 3 December 2026).
                Button { readingPassport = true } label: {
                    named("Passport book", "A trial. Each first is a stamp on a page. Tap a stamp to open its drawing.")
                }
                .fullScreenCover(isPresented: $readingPassport) { PassportBookTrial() }
                // A trial of Puggle's own bar at the bottom (Tom, 28 November 2026).
                Toggle(isOn: $slidingTabBar) {
                    named("Sliding bar", "A trial. Rest a finger on the bar at the bottom and slide to change page.")
                }
                #if DEBUG
                NavigationLink("Developer") { DeveloperView() }
                #endif
            } header: {
                heading("Test builds only", "hammer")
            }
            .listRowBackground(Palette.paper)
        }
    }
}

/// Shown wherever the sample family is on screen, so it is never mistaken for real entries.
struct SampleBanner: View {
    @EnvironmentObject private var sample: SampleFamily
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        if sample.isOn, SampleStrip.style == "card" {
            // At the largest text sizes the button goes underneath, so words don't break.
            let layout = textSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
                                                      : AnyLayout(HStackLayout(spacing: 10))
            layout {
                Image(systemName: "eye")
                VStack(alignment: .leading, spacing: 1) {
                    Text("Sample family").font(.subheadline.weight(.semibold))
                    Text("Made-up entries. Your own are untouched.").font(.footnote)
                }
                Spacer(minLength: 0)
                // The size goes inside the label, so the whole capsule can be tapped.
                Button { sample.leave() } label: {
                    Text("Leave")
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 14)
                        .frame(minWidth: 44, minHeight: 44)
                        .background(Palette.bannerButton, in: Capsule())
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Leave the sample family")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.leading, 14)
            .padding(.trailing, 8)
            .padding(.vertical, 6)
            .foregroundStyle(Palette.bannerText)
            .background(Palette.banner, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Palette.wattle.opacity(0.6), lineWidth: 1))
            .accessibilityElement(children: .contain)
        }
    }
}

/// The sample family's notice on every tab. Tom chose the pill (28 November 2026): a small capsule at the top.
/// The others are kept behind "-debugBanner": "card" (the old card in Today and Family), "top" (a strip under
/// the status bar) and "bottom" (a strip above the tab bar).
struct SampleStrip: ViewModifier {
    static var style: String { UserDefaults.standard.string(forKey: "debugBanner") ?? "pill" }
    @EnvironmentObject private var sample: SampleFamily
    /// On Today the pill sits to the left, clear of the faces in the picture.
    var overScene = false
    /// On Milestones the foot of the screen belongs to the book and its page arrows, so the pill stays up.
    var staysHigh = false
    /// On History the "Deleted" bar rises from the foot of the screen. While it shows, the pill moves to the
    /// top: it used to sit over the bar's words (seen 4 December 2026).
    var barBelow = false
    @EnvironmentObject private var store: FamilyStore

    func body(content: Content) -> some View {
        switch sample.isOn ? Self.style : "off" {
        case "top":
            content.safeAreaInset(edge: .top, spacing: 0) {
                strip.background(Palette.banner.ignoresSafeArea(edges: .top))
            }
        case "bottom":
            // Above the tab bar, which is 49 points tall over the home indicator.
            content.overlay(alignment: .bottom) {
                strip.background(Palette.banner, in: Capsule())
                    .padding(.horizontal, 16)
                    .padding(.bottom, 58)
            }
        case "pill":
            // Away from Today the top of the screen belongs to the page: its title, Back, "All firsts", the
            // child picker. There the pill sits low, just above the tab bar, where it covers nothing that can
            // be tapped. "-debugPillPlace top" puts it back at the top.
            let low = !overScene && !staysHigh && UserDefaults.standard.string(forKey: "debugPillPlace") != "top"
                && !(barBelow && store.justDeleted != nil)
            content.overlay(alignment: overScene ? .topLeading : (low ? .bottom : .top)) {
                // The label, then a small button of its own to leave: only the button leaves, so a stray tap on
                // the words does nothing. "-debugPillLeave x" draws it as a cross, "underline" as it first was.
                let leave = UserDefaults.standard.string(forKey: "debugPillLeave") ?? "button"
                HStack(spacing: 8) {
                    Image(systemName: "eye").font(.caption.weight(.semibold)).accessibilityHidden(true)
                    Text("Sample family").font(.footnote.weight(.semibold))
                    Button { sample.leave() } label: {
                        Group {
                            switch leave {
                            case "x":
                                Image(systemName: "xmark").font(.caption2.weight(.bold))
                                    .frame(width: 24, height: 24)
                                    .background(Palette.bannerButton, in: Circle())
                            case "underline":
                                Text("Leave").font(.footnote.weight(.semibold)).underline()
                            default:
                                Text("Leave").font(.caption.weight(.semibold))
                                    .padding(.horizontal, 10)
                                    .frame(minHeight: 24)
                                    .background(Palette.bannerButton, in: Capsule())
                            }
                        }
                        // The touch area is taller and wider than the drawing.
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(PressStyle(scale: 0.94))
                    .accessibilityLabel("Leave the sample family")
                }
                .padding(.leading, 12)
                // The cross is drawn smaller than its touch area, so the area runs past the pill's end.
                .padding(.trailing, leave == "underline" ? 12 : (leave == "x" ? -6 : 4))
                .frame(height: 32)
                .foregroundStyle(Palette.bannerText)
                .background(Palette.banner, in: Capsule())
                .shadow(color: .black.opacity(0.15), radius: 6, y: 2)
                .frame(minHeight: 44)
                .padding(.horizontal, 16)
                .padding(.bottom, low ? 54 : 0)
                // Like a bar title, it stops growing early, so it never covers the page's own heading.
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                .accessibilityElement(children: .contain)
            }
        default:
            content
        }
    }

    private var strip: some View {
        HStack(spacing: 8) {
            Image(systemName: "eye").font(.footnote.weight(.semibold))
            Text("Sample family").font(.footnote.weight(.semibold))
            Text("Made-up entries").font(.footnote).opacity(0.8)
            Spacer(minLength: 0)
            Button { sample.leave() } label: {
                Text("Leave")
                    .font(.footnote.weight(.semibold))
                    .padding(.horizontal, 12)
                    .frame(minHeight: 28)
                    .background(Palette.bannerButton, in: Capsule())
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Leave the sample family")
        }
        .padding(.leading, 16)
        .padding(.trailing, 10)
        .frame(height: 36)
        .foregroundStyle(Palette.bannerText)
    }
}

extension Palette {
    /// The sample family banner: wattle by day, a deep mustard with wattle text after dark.
    static let banner = Color(light: 0xF4BE2C, dark: 0x3A2E0E, night: 0x241D09)
    /// The selected tab: ink by day, the pill's honey when the app is dark.
    static let tabSelected = Color(light: 0x3A2A20, dark: 0xF6D57A, night: 0xD2B466)
    static let bannerText = Color(light: 0x3A2A20, dark: 0xF6D57A, night: 0xD2B466)
    static let bannerButton = Color(light: 0xFBF6E9, dark: 0x564417, night: 0x3A2E10)
}
