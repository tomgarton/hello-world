import CloudKit
import CoreData
import SwiftUI
import UIKit

@main
struct PuggleApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var store = FamilyStore.live
    @StateObject private var sample = SampleFamily()
    @StateObject private var lock = AppLock()
    @StateObject private var night = NightMode(anyChildAsleep: PuggleApp.anyChildAsleep(in: FamilyStore.live))
    @AppStorage(Setting.focusNight) private var focusNight = false
    @AppStorage(Setting.appearance) private var appearance = "system"
    @AppStorage(Setting.nightMode) private var nightSetting = Setting.nightModeDefault
    @Environment(\.scenePhase) private var scenePhase

    init() {
        // Navigation titles are drawn by UIKit; give them the warm ink too.
        let bar = UINavigationBar.appearance()
        // UIKit's titles and tab labels do not follow SwiftUI's font design, so they are given the rounded face here.
        // `upTo` stops a title growing past that text size: iOS keeps its own bar titles small, and at the
        // largest sizes ours were cut to "Ollie's bo…".
        func rounded(_ style: UIFont.TextStyle, _ weight: UIFont.Weight, upTo cap: UIContentSizeCategory? = nil) -> UIFont {
            var size = UIFont.preferredFont(forTextStyle: style).pointSize
            if let cap {
                size = min(size, UIFont.preferredFont(forTextStyle: style, compatibleWith: UITraitCollection(preferredContentSizeCategory: cap)).pointSize)
            }
            let plain = UIFont.systemFont(ofSize: size, weight: weight)
            return plain.fontDescriptor.withDesign(.rounded).map { UIFont(descriptor: $0, size: size) } ?? plain
        }
        bar.largeTitleTextAttributes = [.foregroundColor: Palette.inkUI, .font: rounded(.largeTitle, .bold)]
        bar.titleTextAttributes = [.foregroundColor: Palette.inkUI, .font: rounded(.headline, .semibold, upTo: .extraExtraLarge)]
        UITabBarItem.appearance().setTitleTextAttributes([.font: rounded(.caption2, .medium)], for: .normal)
        // Unselected tabs in warm muted ink, so nothing is near-white at night.
        UITabBar.appearance().unselectedItemTintColor = Palette.mutedUI
        // The Lock Screen buttons run here, even when the app is opened in the background for them.
        MedicineRules.onSet = { name, gap, limit in
            Task { @MainActor in FamilyStore.live.shareRule(name: name, gap: gap, limit: limit) }
        }
        TimerActions.perform = { action, childID in
            FamilyStore.live.handleTimerAction(action, childID: childID)
        }
        // Taps from the Watch, which can open the app in the background.
        WatchBridge.shared.start()
        // Time to finish sending to iCloud after the app is closed.
        BackgroundSync.register()
    }

    private var scheme: ColorScheme? {
        // The night look, or a Focus with the Night look filter, wins over the usual choice.
        if night.isNight || focusNight { return .dark }
        switch appearance {
        case "light": return .light
        case "dark": return .dark
        default: return nil
        }
    }

    /// For the night look: whether any child on Today has a sleep running.
    @MainActor private static func anyChildAsleep(in store: FamilyStore) -> Bool {
        let request = NSFetchRequest<Child>(entityName: "Child")
        request.predicate = NSPredicate(format: "archived != YES")
        request.predicate = store.scoped(request.predicate)
        let children = (try? store.context.fetch(request)) ?? []
        return children.contains { store.activeSleep(for: $0) != nil }
    }

    @MainActor private func refreshNight(with store: FamilyStore) {
        night.refresh(anyChildAsleep: PuggleApp.anyChildAsleep(in: store))
    }

    var body: some Scene {
        WindowGroup {
            // The sample family is a separate, in-memory store swapped in whole.
            let active = sample.store ?? store
            RootView()
                .id(sample.isOn)
                // The rounded San Francisco throughout: easier to read at a glance (Tom, 16 November 2026).
                // Headings keep the display type.
                .fontDesign(.rounded)
                // The night look reaches every colour as a trait, so the app is not rebuilt.
                .environment(\.puggleNight, night.isNight)
                .environment(\.managedObjectContext, active.persistence.viewContext)
                .environmentObject(active)
                .environmentObject(sample)
                .environmentObject(night)
                .environment(\.appLocked, lock.isLocked)
                .overlay {
                    if lock.isLocked {
                        LockedView { lock.unlock() }
                    }
                }
                .preferredColorScheme(scheme)
                // A sleep starting or ending, or the sample family swapping in, may change the night look.
                .onReceive(store.objectWillChange) { _ in
                    // A feed logged here or on another phone moves the "time since a feed" reminder.
                    Task { @MainActor in
                        ReminderStore.shared.reschedule(with: store)
                        WidgetFeed.update(from: store)
                    }
                }
                .onReceive(active.objectWillChange) { _ in
                    // Only looked up when sleep is part of the setting.
                    guard night.usesSleep else { return }
                    Task { @MainActor in refreshNight(with: active) }
                }
                .onChange(of: nightSetting) { _, _ in refreshNight(with: active) }
                .onChange(of: sample.isOn) { _, _ in
                    Task { @MainActor in refreshNight(with: sample.store ?? store) }
                }
                .onChange(of: scenePhase) { _, phase in
                    switch phase {
                    case .active:
                        if !lock.isLocked { PrivacyShield.shared.hide() }
                        BackgroundSync.backOnScreen()
                        LiveTimers.shared.sync(with: store)
                        ReminderStore.shared.reschedule(with: store)
                        WidgetFeed.update(from: store)
                        // Only does anything if the parent has switched the weather on.
                        WeatherWatch.shared.refresh()
                        // Who this person is in the family, and their name and photo for the others.
                        Me.refreshCloudID()
                        store.refreshRole()
                        store.reconcilePeople()
                        store.shareMyDetails()
                        store.syncMedicineRules()
                        store.backUpIfDue()
                        refreshNight(with: active)
                        lock.unlock()
                        PuggleShortcuts.updateAppShortcutParameters()
                    case .background:
                        BackgroundSync.leftScreen()
                        lock.lockIfNeeded()
                        if AppLock.isOn { PrivacyShield.shared.show(lock: lock) }
                    case .inactive:
                        // Covered as soon as the app leaves the front, so nothing shows in the app switcher.
                        if AppLock.isOn { PrivacyShield.shared.show(lock: lock) }
                    @unknown default:
                        break
                    }
                }
                .onChange(of: lock.isLocked) { _, locked in
                    if !locked, scenePhase == .active { PrivacyShield.shared.hide() }
                }
                .tint(Palette.ink)
                // The standard iOS switch, in its usual green; the app's ink tint would turn it brown.
                .toggleStyle(SwitchToggleStyle(tint: Color(.systemGreen)))
                // Warm ink everywhere by default, so nothing falls back to white in dark.
                .foregroundStyle(Palette.ink)
        }
    }
}

struct RootView: View {
    @FetchRequest(sortDescriptors: []) private var children: FetchedResults<Child>
    @EnvironmentObject private var sample: SampleFamily
    @EnvironmentObject private var store: FamilyStore
    @AppStorage("hasOnboarded") private var hasOnboarded = false
    @AppStorage(Setting.justLog) private var justLog = false
    /// The tab showing. For screenshots it can start elsewhere: "-debugTab 2" (0 Today, 1 History, 2 Insights, 3 Family).
    @State private var tab = UserDefaults.standard.integer(forKey: "debugTab")
    @State private var inFirstRun = false
    /// The page under a finger sliding along Puggle's own bar.
    @State private var sliding: Int?
    @State private var splashing = !Palette.nightJustChanged
    @ObservedObject private var invites = InviteCenter.shared
    /// Asked once per family joined: whether to bring this phone's own children in.
    @AppStorage("bringInAskedFor") private var bringInAskedFor = ""
    @State private var askingBringIn = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.appLocked) private var appLocked

    var body: some View {
        content
            .modifier(SampleStrip(overScene: tab == 0, staysHigh: tab == 4, barBelow: tab == 1))
            // A bar above the menu while a feed or a sleep is running. "-debugRunningBand 0" is without it.
            .modifier(RunningBand(tab: $tab, children: Array(children)))
            // First-time cards, each shown once: the running bar, and touch and hold. "-debugIntro running" shows one at will.
            .modifier(IntroHook(tab: tab, hasChildren: !children.isEmpty))
            // A mock-up of a first that waits for a tap: "-debugFirst show".
            .modifier(FirstMockHook(children: Array(children)))
            // A mock-up of one book per child: "-debugBook Bea".
            .modifier(ChildBookMockHook())
            .environment(\.splashing, splashing)
            .overlay {
                // The shape of Today while the sample family is being made.
                if sample.loading {
                    TodaySkeleton().transition(.opacity)
                }
            }
            .animation(.easeOut(duration: 0.25), value: sample.loading)
            .fullScreenCover(item: $invites.invite) { JoinView(invite: $0) }
            // A fact tapped in a widget or on the Lock Screen: Today opens its sheet.
            .onOpenURL { OpenedLink.shared.open($0) }
            .onReceive(OpenedLink.shared.$pending) { if $0 != nil { tab = 0 } }
            .sheet(isPresented: $askingBringIn) { BringInView() }
            .onChange(of: children.count) { _, _ in checkBringIn() }
            .onAppear { checkBringIn() }
            // The family arrived after an invite: no first run to go through.
            .onChange(of: children.count) { _, count in
                guard count > 0, invites.joinedAt != nil else { return }
                invites.stopWaiting()
                hasOnboarded = true
            }
            .alert("You're no longer in this family", isPresented: $store.removedNotice) {
                Button("Close") {}
            } message: {
                Text("Whoever started it has removed you or stopped sharing. Their children have come off this iPhone. What you logged is still with them.")
            }
            .overlay {
                if splashing {
                    SplashView().transition(.opacity)
                }
            }
            #if DEBUG
            // For the automated audit: "-uitest 1" opens the sample family with no splash.
            .task {
                // For reviewing the drawings: "-debugSheet 1" saves every scene to Documents.
                if UserDefaults.standard.string(forKey: "debugSheet") == "1" {
                    RefinementSheets.writeAll()
                    SceneGalleryView.writeWardrobe(name: "wardrobe.png")
                    SceneGalleryView.writePortraits(name: "portraits.png")
                    SceneGalleryView.writeCast(name: "cast.png")
                    SceneGalleryView.writeFirework(name: "firework.png")
                    SceneGalleryView.writeRooms(pull: 240, name: "rooms-pulled.png")
                    SceneGalleryView.writeRooms(pull: 0, name: "rooms.png")
                    SceneGalleryView.writeOptions(name: "options.png")
                    SceneGalleryView.writeWeather(name: "weather.png", dark: false)
                    SceneGalleryView.writeWeather(name: "weather-night.png", dark: true)
                    // The pulled-down sky in every weather, where a seam once showed on grey days.
                    SceneGalleryView.writeWeather(name: "weather-pulled.png", dark: false, pull: 260)
                    SceneGalleryView.writeWeather(name: "weather-night-pulled.png", dark: true, pull: 260)
                    SceneGalleryView.writeSeasons(name: "seasons.png")
                    // Set "-debugMoon full -debugMeteors 1" for the night row.
                    SceneGalleryView.writeSkyEvents(name: "sky-events.png")
                    SceneGalleryView.writeStormStrip(name: "storm-strip.png")
                    SceneGalleryView.writeStrip(move: "splash", seconds: 1.3, every: 0.1, name: "strip-splash.png")
                    SceneGalleryView.writeDrawingStyles(name: "drawing.png")
                    SceneGalleryView.writeLineStyles(name: "lines.png")
                    SceneGalleryView.writeStrip(move: "greet", seconds: 1.8, every: 0.1, name: "strip-greet.png")
                    SceneGalleryView.writeStrip(move: "nod", seconds: 0.8, every: 0.05, name: "strip-nod.png")
                    SceneGalleryView.writeStrip(move: "proud", seconds: 2.2, every: 0.1, name: "strip-proud.png")
                    SceneGalleryView.writeStrip(move: "celebrate", seconds: 2.2, every: 0.1, name: "strip-celebrate.png")
                    SceneGalleryView.writeStrip(move: "wake", seconds: 1.6, every: 0.1, name: "strip-wake.png")
                    SceneGalleryView.writeStrip(move: "asleep", seconds: 0.25, every: 0.1, name: "strip-asleep.png")
                    SceneGalleryView.writeStrip(move: "walk", seconds: 0.7, every: 0.08, name: "strip-walk.png")
                    SceneGalleryView.writeStrip(move: "greet", seconds: 1.8, every: 0.1, name: "film-greet.png", clear: true)
                    SceneGalleryView.writeStrip(move: "celebrate", seconds: 2.2, every: 0.1, name: "film-celebrate.png", clear: true)
                    SceneGalleryView.writeStrip(move: "nod", seconds: 0.8, every: 0.05, name: "film-nod.png", clear: true)
                    SceneGalleryView.writeSheet(pull: 220, name: "scenes-empty.png", empty: true)
                    SceneGalleryView.writeStrip(move: "hatch", seconds: 4.75, every: 0.25, name: "strip-hatch.png",
                                                rig: "hatchling", frame: CGSize(width: 200, height: 134), ground: Color(hex: 0x8FA7C4))
                    SceneGalleryView.writeSheet(pull: 0, name: "scenes.png")
                    SceneGalleryView.writeSheet(pull: 220, name: "scenes-pulled.png")
                }
            }
            .task {
                guard UserDefaults.standard.string(forKey: "uitest") == "1" else { return }
                splashing = false
                // "-debugRole helper" (or viewer) shows the sample family as that person sees it.
                sample.start(as: UserDefaults.standard.string(forKey: "debugRole").flatMap(Role.init(rawValue:)))
            }
            #endif
            // The splash waits behind the lock, so it is seen once Face ID is done.
            .task(id: appLocked) {
                guard splashing, !appLocked else { return }
                try? await Task.sleep(for: .seconds(reduceMotion ? 0.6 : 1.5))
                withAnimation(.easeOut(duration: 0.35)) { splashing = false }
            }
    }

    /// A phone that joined a family while holding children of its own is asked, once, what to do with them.
    private func checkBringIn() {
        guard !sample.isOn, let joined = store.existingFamily(), store.hasJoinedFamily,
              !store.ownChildrenBesideJoined.isEmpty else { return }
        let key = joined.id?.uuidString ?? "joined"
        guard bringInAskedFor != key, !(joined.children ?? []).isEmpty else { return }
        bringInAskedFor = key
        askingBringIn = true
    }

    @ViewBuilder private var content: some View {
        #if DEBUG
        // For checking the play pad: launch with "-debugPad 1".
        if UserDefaults.standard.string(forKey: "debugAnimTest") == "1" {
            // For comparing how she moves now with the proposed refinements: "-debugAnimTest 1".
            AnimationTestView()
        } else if UserDefaults.standard.string(forKey: "debugFirstRun") == "1" {
            // For checking the first-run demo: launch with "-debugFirstRun 1".
            OnboardingDemoView()
        } else if let join = UserDefaults.standard.string(forKey: "debugJoin") {
            // For checking the join screens: "-debugJoin ask" (or viewer, joined, used, noICloud, offline).
            let invite = Invite(inviter: "Alex", familyTitle: "Ollie and Bea's family", lookOnly: join == "viewer")
            JoinView(invite: invite,
                     stage: join == "joined" ? .joined : JoinProblem(rawValue: join).map { .failed($0) } ?? .asking)
        } else if let look = UserDefaults.standard.string(forKey: "debugImport"), sample.isOn {
            // For checking the import screen with the sample family ("-uitest 1"): "-debugImport overlaps"
            // (a file already read, some of it overlapping), "list" (the pairs) or "catching" (waiting for iCloud).
            NavigationStack { ImportView(debug: look) }
        } else if let screen = UserDefaults.standard.string(forKey: "debugSettings") {
            // For checking Settings: "-debugSettings main", "weather" or "you".
            if screen == "you" { YouView() } else if screen == "family" { FamilyView() } else if screen == "addchild" { AddChildView() }
            else { NavigationStack { if screen == "weather" { WeatherSettingsView() } else if screen == "feedback" { FeedbackView() } else if screen == "tips" { TipJarView() } else if screen == "icons" { AppIconView() } else { SettingsView() } } }
        } else if let whose = UserDefaults.standard.string(forKey: "debugBackup"), let made = sample.store {
            // For checking what a backup says, with the sample family: "-debugBackup mine", "another" or "old".
            NavigationStack { BackupsView() }.onAppear { made.fillBackupsForChecking(whose) }
        } else if UserDefaults.standard.string(forKey: "debugSync") != nil {
            // For checking the sync screen part-way through a send: "-debugSync 0.4" (or 1 for up to date).
            NavigationStack { SyncView() }
        } else if UserDefaults.standard.string(forKey: "debugBox") != nil, sample.isOn {
            // For checking how a wide table reads in the box reader, with the sample family: "-debugBox 1".
            BoxReaderDebug()
        } else if UserDefaults.standard.string(forKey: "debugAppearance") == "1" {
            // For checking the icon colour setting: "-debugAppearance 1" (with "-iconColour own" or child).
            NavigationStack { AppearanceSettingsView() }
        } else if let look = UserDefaults.standard.string(forKey: "debugFoods"), let made = sample.store {
            // For checking the foods page with the sample family: "-debugFoods page", a food's name to open it, or
            // one of the mock-ups: "weeks", "stickers", "sheet", "landing".
            let children = (made.existingFamily()?.children ?? []).sorted { ($0.birthDate ?? .distantPast) > ($1.birthDate ?? .distantPast) }
            let index = UserDefaults.standard.integer(forKey: "debugFoodsChild")
            if look == "sheet" { FoodDrawingsSheet() } else if children.indices.contains(index) {
                let child = children[index]
                NavigationStack {
                    switch look {
                    case "page": FoodsView(child: child)
                    case "weeks": FoodsByWeekMock(child: child)
                    case "stickers": PassportFoodsMock(child: child)
                    case "landing": FoodLandingDebug(child: child)
                    default: FoodView(child: child, id: look.lowercased())
                    }
                }
                .environmentObject(made)
            }
        } else if UserDefaults.standard.string(forKey: "debugPad") == "1" {
            PlayPadView()
        } else if let start = UserDefaults.standard.string(forKey: "debugBook") {
            // For trying the board book: "-debugBook 1".
            let _ = start
            BoardBookView(book: .oneBoot)
        } else if let page = UserDefaults.standard.string(forKey: "debugFx").flatMap(Int.init) {
            // For recording the icons drawing themselves: "-debugFx 1", or 2 for every icon.
            EffectsDemoView(page: page)
        } else if let page = UserDefaults.standard.string(forKey: "debugDrawSheet").flatMap(Int.init) {
            // For checking each icon's drawing against its picture, with its strokes marked: "-debugDrawSheet 0" (or 1).
            IconDrawSheet(page: page)
        } else if UserDefaults.standard.string(forKey: "debugMoves") == "1" {
            // For checking her moves: launch with "-debugMoves 1".
            NavigationStack { MovesGalleryView() }
        } else if UserDefaults.standard.string(forKey: "debugBrowser") == "1" {
            // For checking the testers' scene page: "-debugBrowser 1".
            NavigationStack { SceneBrowserView() }
        } else if let scene = UserDefaults.standard.string(forKey: "debugGallery").flatMap(Int.init) {
            // For checking the scenes: launch with "-debugGallery 0" (to 3).
            SceneGalleryView(kind: SceneKind(rawValue: scene) ?? .hills)
        } else if UserDefaults.standard.string(forKey: "debugStickerBook") == "potty" {
            // For choosing the potty week's finish: the same sticker in holo and in cosmos, large and at
            // the size it has on a child's page. "-debugStickerBook potty".
            VStack(spacing: 28) {
                HStack(spacing: 24) {
                    ForEach([StickerFinish.holo, .cosmos], id: \.self) { finish in
                        VStack(spacing: 10) {
                            StickerView(style: StickerStyle(shape: "shape-soft-square", foil: .sea, emblem: "sun", finish: finish), size: 160)
                            Text(finish.title).font(.headline)
                        }
                    }
                }
                HStack(spacing: 14) {
                    ForEach([(1, StickerFinish.holo), (3, .holo), (7, .cosmos), (14, .holo), (30, .holo)], id: \.0) { count, finish in
                        VStack(spacing: 6) {
                            StickerView(style: StickerStyle(shape: "shape-soft-square", foil: .sea, emblem: "sun", finish: finish), size: 62)
                            Text("\(count)").font(.footnote.weight(.semibold))
                        }
                    }
                }
                Text("Below: the five potty-day stickers with 7 in cosmos").font(.footnote).foregroundStyle(Palette.muted)
            }
            .foregroundStyle(Palette.ink)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Palette.sand)
        } else if UserDefaults.standard.string(forKey: "debugStickerBook") == "grid" {
            // For checking kept stickers with their foils, one of each kind: "-debugStickerBook grid".
            ScrollView {
                EarnedStickersGrid(stickers: [
                    EarnedSticker(id: "card-1", title: "First card", style: .card(0), child: "Bea", earnedOn: .now),
                    EarnedSticker(id: "card-5", title: "5 cards", style: .card(1), child: "Bea", earnedOn: .now),
                    EarnedSticker(id: "card-10", title: "10 cards", style: .card(2), child: "Bea", earnedOn: .now),
                    EarnedSticker(id: "dry-1", title: "First potty day", style: .pottyDay, child: "Bea", earnedOn: .now),
                    EarnedSticker(id: "food-1", title: "First food", style: .newFood, child: "Ollie", earnedOn: .now),
                ] + ["The day Bea was born", "First birthday", "First smile", "First tooth", "First steps", "First word",
                     "First bath", "Slept through the night", "Rolled over", "First haircut", "First wave"].map { title in
                    EarnedSticker(id: title, title: title,
                                  style: .milestone(title),
                                  child: "Bea", earnedOn: .now)
                })
                .padding(16)
            }
            .background(Palette.sand)
        } else if UserDefaults.standard.string(forKey: "debugSticker") == "dry" {
            StickerDetailView(sticker: EarnedSticker(id: "dry-1", title: "First potty day",
                                                     style: .pottyDay,
                                                     detail: "A day with a wee or a poo on the potty.", child: "Bea", earnedOn: .now))
        } else if UserDefaults.standard.string(forKey: "debugSticker") == "food" {
            StickerDetailView(sticker: EarnedSticker(id: "food-1", title: "First food",
                                                     style: .newFood,
                                                     detail: "A first taste of something new.", child: "Ollie", earnedOn: .now))
        } else if let title = UserDefaults.standard.string(forKey: "debugStickerTitle") {
            // Any milestone's sticker in the viewer: "-debugStickerTitle 'First steps'".
            StickerDetailView(sticker: EarnedSticker(id: title, title: title, style: .milestone(title), child: "Bea", earnedOn: .now))
        } else if UserDefaults.standard.string(forKey: "debugSticker") == "1" {
            // For checking the sticker viewer: launch with "-debugSticker 1" (or "food").
            StickerDetailView(sticker: EarnedSticker(id: "card-1", title: "First card", style: .card(0),
                                                     detail: "Five stamps on a card, and the shiny one on the end.",
                                                     child: "Bea", earnedOn: .now))
        } else {
            mainContent
        }
        #else
        mainContent
        #endif
    }

    @ViewBuilder private var mainContent: some View {
        if !sample.isOn && invites.awaitingFamily && children.isEmpty {
            // An invite was accepted and the family has not come down from iCloud yet.
            ArrivingView { invites.stopWaiting() }
        } else if !sample.isOn && !hasOnboarded && (children.isEmpty || inFirstRun) {
            // First run shows until it is finished, even once the first child exists.
            OnboardingView {
                hasOnboarded = true
                inFirstRun = false
            }
            .onAppear { inFirstRun = true }
        } else {
            TabView(selection: $tab) {
                TodayView().modifier(PageFade(showing: tab == 0)).modifier(OwnBar(on: slidingBar)).modifier(SampleRoom()).tint(Palette.ink)
                    .tabItem { Label("Today", systemImage: "house") }.tag(0)
                HistoryView().modifier(PageFade(showing: tab == 1)).modifier(OwnBar(on: slidingBar)).modifier(SampleRoom()).tint(Palette.ink)
                    .tabItem { Label("History", systemImage: "calendar") }.tag(1)
                if !justLog {
                    InsightsView().modifier(PageFade(showing: tab == 2)).modifier(OwnBar(on: slidingBar)).modifier(SampleRoom()).tint(Palette.ink)
                        .tabItem { Label("Insights", systemImage: "chart.bar") }.tag(2)
                }
                FamilyView().modifier(PageFade(showing: tab == 3)).modifier(OwnBar(on: slidingBar)).modifier(SampleRoom()).tint(Palette.ink)
                    .tabItem { Label("Family", systemImage: "person.2") }.tag(3)
                // The book of firsts has a page of its own (Tom, 3 December 2026: "we'll need a new tab on the
                // bottom bar"), so a child's mark has somewhere to go when it is made. It shows the passport
                // trial as it stands. Its name is not settled: see `PassportTab`.
                PassportBookTrial(closes: false).modifier(PageFade(showing: tab == 4)).modifier(OwnBar(on: slidingBar)).modifier(SampleRoom()).tint(Palette.ink)
                    .tabItem { Label(PassportTab.name, systemImage: PassportTab.symbol) }.tag(4)
            }
            // The selected tab in honey when the app is dark: there every icon is near-white and the pill behind
            // the selected one is faint (review, 4 December 2026; Tom: "Honey colour"). In light it stays ink.
            // Each page above takes ink back for its own buttons. "-debugTabTint ink" is the bar as it was.
            .tint(UserDefaults.standard.string(forKey: "debugTabTint") == "ink" ? Palette.ink : Palette.tabSelected)
            .overlay {
                // While a finger slides along the bar the page steps back and shows where it would land.
                if let landing = sliding, let item = barItems.first(where: { $0.id == landing }) {
                    Palette.paper.ignoresSafeArea()
                        .overlay {
                            Image(systemName: item.symbol)
                                .symbolVariant(.fill)
                                .font(.system(size: 72))
                                .foregroundStyle(Palette.field)
                                .id(item.id)
                                .transition(.opacity)
                        }
                        .transition(.opacity)
                        .accessibilityHidden(true)
                }
            }
            .animation(.easeOut(duration: 0.2), value: sliding)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if slidingBar {
                    SlidingTabBar(items: barItems, selection: $tab, sliding: $sliding)
                }
            }
        }
    }

    /// A trial of Puggle's own bar, where a finger can slide between pages: "-debugTabBar slide".
    /// It is switched on under Settings, Test builds only.
    @AppStorage("slidingTabBar") private var slidingSetting = false
    /// Only where its switch is: a tester who moves to the App Store's build would have no way to turn it off.
    private var slidingBar: Bool { (slidingSetting && TesterDetail.on) || UserDefaults.standard.string(forKey: "debugTabBar") == "slide" }
    private var barItems: [SlidingTabBar.Item] {
        [.init(id: 0, name: "Today", symbol: "house"), .init(id: 1, name: "History", symbol: "calendar"),
         .init(id: 2, name: "Insights", symbol: "chart.bar"), .init(id: 3, name: "Family", symbol: "person.2"),
         .init(id: 4, name: PassportTab.name, symbol: PassportTab.symbol)]
            .filter { !(justLog && $0.id == 2) }
    }
}

/// The book of firsts' place on the bar. Tom settled on Milestones (3 December 2026): it is the word the app
/// already uses for what a parent logs, so it is "what parents would know to look for", and the page holds
/// more than the passport. "Firsts" stays as the title on the books inside.
enum PassportTab {
    static let name = "Milestones"
    static let symbol = "book.closed"
}

/// Puts the system bar away on a page when Puggle's own bar is showing.
private struct OwnBar: ViewModifier {
    let on: Bool
    func body(content: Content) -> some View {
        if on { content.toolbar(.hidden, for: .tabBar) } else { content }
    }
}

/// Puggle's own bar. A tap changes page; a finger held and slid along it carries a soft highlight
/// and the page's name, and the page changes where the finger lifts.
struct SlidingTabBar: View {
    struct Item: Identifiable, Equatable {
        let id: Int
        let name: String
        let symbol: String
    }

    let items: [Item]
    @Binding var selection: Int
    /// The page under a sliding finger; nil when no finger is sliding.
    @Binding var sliding: Int?
    @State private var fingerX: CGFloat?
    @State private var under: Int?
    @State private var named: Int?
    @State private var nameTask: Task<Void, Never>?
    @State private var keyboardUp = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let height: CGFloat = 58

    var body: some View {
        if !keyboardUp {
            GeometryReader { geo in
                let slot = geo.size.width / CGFloat(max(items.count, 1))
                let lit = under ?? selection
                let litIndex = items.firstIndex { $0.id == lit } ?? 0
                let rest = (CGFloat(litIndex) + 0.5) * slot
                let centre = fingerX.map { min(max($0, slot / 2), geo.size.width - slot / 2) } ?? rest
                ZStack(alignment: .topLeading) {
                    Capsule()
                        .fill(Palette.field)
                        .frame(width: slot - 10, height: Self.height - 10)
                        .scaleEffect(x: fingerX == nil || reduceMotion ? 1 : 1.12, y: fingerX == nil || reduceMotion ? 1 : 0.94)
                        .position(x: centre, y: Self.height / 2)
                    HStack(spacing: 0) {
                        ForEach(items) { item in
                            VStack(spacing: 3) {
                                Image(systemName: item.symbol)
                                    .symbolVariant(item.id == lit ? .fill : .none)
                                    .font(.system(size: 19, weight: .medium))
                                    .frame(height: 22)
                                Text(item.name)
                                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                                    .lineLimit(1)
                            }
                            .foregroundStyle(item.id == lit ? Palette.ink : Palette.muted)
                            .frame(width: slot, height: Self.height)
                        }
                    }
                    if let named, let item = items.first(where: { $0.id == named }) {
                        Text(item.name)
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundStyle(Palette.paper)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Palette.ink, in: Capsule())
                            .fixedSize()
                            .position(x: centre, y: -20)
                            .transition(.opacity)
                            .allowsHitTesting(false)
                    }
                }
                .contentShape(Capsule())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            let index = min(max(Int(value.location.x / slot), 0), items.count - 1)
                            let moved = abs(value.translation.width) > 8
                            withAnimation(reduceMotion ? nil : .interactiveSpring(response: 0.28, dampingFraction: 0.8)) {
                                if moved || fingerX != nil { fingerX = value.location.x }
                                under = items[index].id
                            }
                            if moved || sliding != nil {
                                sliding = items[index].id
                                nameTask?.cancel()
                                withAnimation(.easeOut(duration: 0.12)) { named = items[index].id }
                            }
                        }
                        .onEnded { value in
                            let index = min(max(Int(value.location.x / slot), 0), items.count - 1)
                            if selection == items[index].id {
                                sliding = nil
                            } else {
                                // The pages swap behind the paper, so the old one is not seen going.
                                selection = items[index].id
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                                    if fingerX == nil { sliding = nil }
                                }
                            }
                            withAnimation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.75)) {
                                fingerX = nil
                                under = nil
                            }
                            // The name stays a moment after the finger lifts.
                            nameTask = Task { @MainActor in
                                try? await Task.sleep(for: .milliseconds(500))
                                guard !Task.isCancelled else { return }
                                withAnimation(.easeOut(duration: 0.25)) { named = nil }
                            }
                        }
                )
                .sensoryFeedback(.selection, trigger: under) { _, new in new != nil }
            }
            .frame(height: Self.height)
            .background(Palette.paper, in: Capsule())
            .overlay(Capsule().strokeBorder(Palette.ink.opacity(0.08)))
            .shadow(color: .black.opacity(0.12), radius: 14, y: 5)
            .padding(.horizontal, 22)
            .padding(.bottom, 2)
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            .accessibilityRepresentation {
                HStack {
                    ForEach(items) { item in
                        Button(item.name) { selection = item.id }
                            .accessibilityAddTraits(item.id == selection ? .isSelected : [])
                    }
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in keyboardUp = true }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in keyboardUp = false }
        } else {
            Color.clear.frame(height: 0)
                .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in keyboardUp = false }
        }
    }
}

/// A page comes in softly when its tab is chosen, where the system bar would swap it in at once.
/// "-debugPageFade off" brings the plain swap back.
private struct PageFade: ViewModifier {
    let showing: Bool
    @State private var opacity = 1.0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private static let off = UserDefaults.standard.string(forKey: "debugPageFade") == "off"

    func body(content: Content) -> some View {
        content
            .opacity(opacity)
            // The bar's own backing is white, so the page fades up from paper.
            .background(Palette.paper.ignoresSafeArea())
            .onChange(of: showing) { _, now in
                guard now, !reduceMotion, !Self.off else { return }
                opacity = 0
                DispatchQueue.main.async {
                    withAnimation(.easeOut(duration: 0.3)) { opacity = 1 }
                }
            }
    }
}

/// Accepting an invitation arrives through the scene delegate.
final class AppDelegate: NSObject, UIApplicationDelegate {
    /// Upright everywhere, except while the play pad is open.
    func application(_ application: UIApplication, supportedInterfaceOrientationsFor window: UIWindow?) -> UIInterfaceOrientationMask {
        Orientation.landscapeAllowed ? .allButUpsideDown : .portrait
    }

    func application(_ application: UIApplication,
                     configurationForConnecting connectingSceneSession: UISceneSession,
                     options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(name: nil, sessionRole: connectingSceneSession.role)
        configuration.delegateClass = SceneDelegate.self
        return configuration
    }
}

final class SceneDelegate: NSObject, UIWindowSceneDelegate {
    /// The invite link opened the app from cold.
    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        // A link from a widget that opened the app from cold.
        if let url = connectionOptions.urlContexts.first?.url { Task { @MainActor in OpenedLink.shared.open(url) } }
        guard let metadata = connectionOptions.cloudKitShareMetadata else { return }
        Task { @MainActor in InviteCenter.shared.received(metadata) }
    }

    /// A link from a widget while the app was running.
    func scene(_ scene: UIScene, openURLContexts contexts: Set<UIOpenURLContext>) {
        guard let url = contexts.first?.url else { return }
        Task { @MainActor in OpenedLink.shared.open(url) }
    }

    /// The invite link was opened while the app was already running.
    func windowScene(_ windowScene: UIWindowScene, userDidAcceptCloudKitShareWith metadata: CKShare.Metadata) {
        Task { @MainActor in InviteCenter.shared.received(metadata) }
    }
}

#Preview {
    let persistence = Persistence.preview
    let store = FamilyStore(persistence: persistence)
    return RootView()
        .environment(\.managedObjectContext, persistence.viewContext)
        .environmentObject(store)
        .environmentObject(SampleFamily())
}

private struct SplashingKey: EnvironmentKey { static let defaultValue = false }
private struct AppLockedKey: EnvironmentKey { static let defaultValue = false }

extension EnvironmentValues {
    /// True while the app lock covers the app.
    var appLocked: Bool {
        get { self[AppLockedKey.self] }
        set { self[AppLockedKey.self] = newValue }
    }
}

extension EnvironmentValues {
    /// True while the splash covers the app, so entrances wait until they can be seen.
    var splashing: Bool {
        get { self[SplashingKey.self] }
        set { self[SplashingKey.self] = newValue }
    }
}
