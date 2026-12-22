import SwiftUI

@main
struct PuggleWatchApp: App {
    @StateObject private var model = WatchModel.shared

    var body: some Scene {
        WindowGroup {
            RootView().environmentObject(model)
        }
    }
}

/// Puggle's colours on the Watch, as on the Lock Screen card.
enum Tone {
    static let night = Color(red: 0x1B / 255, green: 0x24 / 255, blue: 0x40 / 255)
    static let moon = Color(red: 0xF3 / 255, green: 0xE0 / 255, blue: 0xB8 / 255)
    static let cream = Color(red: 0xFB / 255, green: 0xF6 / 255, blue: 0xE9 / 255)
    static let ink = Color(red: 0x3A / 255, green: 0x2A / 255, blue: 0x20 / 255)
    /// A feed running: the warm yellow of the scenes' sun, for words and buttons.
    static let milk = Color(red: 0xF4 / 255, green: 0xC9 / 255, blue: 0x5D / 255)
    /// And the screen behind them: a deep honey, dark enough that the Watch's white clock still reads on it
    /// (the clock is always white; Tom, 20 November 2026).
    static let honey = Color(red: 0x7A / 255, green: 0x4E / 255, blue: 0x10 / 255)

    /// Behind the white cross that closes a sheet. A sheet takes the child's colour as its tint otherwise,
    /// and a white cross on pale pink or blue could not be read (Tom, 26 November 2026).
    static let closeButton = Color(red: 0x3A / 255, green: 0x43 / 255, blue: 0x60 / 255)
    /// Marks under the day strip: feeds and meals in the yellow of milk, nappies and the potty in a sea green.
    static let sea = Color(red: 0x8F / 255, green: 0xD3 / 255, blue: 0xCF / 255)

    /// The children's colours, as in the app (Sky, Shell, Mint, Sun, Lilac, Rose, Sea, Stone).
    private static let children: [UInt32] = [0xBFD9F5, 0xF3D9C9, 0xCFE5D2, 0xF4E7B0, 0xE2D4F1, 0xF6CFDC, 0xC4E6E4, 0xDDD8D0]

    static func child(_ index: Int) -> Color {
        let hex = children[((index % children.count) + children.count) % children.count]
        return Color(red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
}

/// A child's initial on their colour.
struct Badge: View {
    let child: WidgetSnapshot.Child
    var size: CGFloat = 26

    var body: some View {
        Text(String(child.name.prefix(1)).uppercased())
            .font(.system(size: size * 0.5, weight: .bold, design: .rounded))
            .foregroundStyle(Tone.ink)
            .frame(width: size, height: size)
            .background(Tone.child(child.colourIndex), in: Circle())
            .accessibilityHidden(true)
    }
}

struct RootView: View {
    @EnvironmentObject private var model: WatchModel
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.isLuminanceReduced) private var dimmed
    /// The scroll of actions (7 December 2026), or the pages before it. "-actionScroll 0" launches on the pages.
    @AppStorage("actionScroll") private var scroll = true
    /// The child showing. For checking, "-previewChild 1" opens on the second.
    @State private var page: String = {
        let children = WatchModel.shared.snapshot?.children ?? []
        let index = UserDefaults.standard.integer(forKey: "previewChild")
        return children.indices.contains(index) ? children[index].id : (children.first?.id ?? "")
    }()
    /// The page last turned to in the scroll of actions, and in the earlier pages, for all the children.
    @State private var place: Stop?
    @State private var leaf = Pages.first
    @State private var overview = UserDefaults.standard.bool(forKey: "previewToday")

    var body: some View {
        Group {
            if let children = model.snapshot?.children, !children.isEmpty {
                // One page each, side by side; the title says whose it is.
                // In a navigation stack, so what scrolls up fades under the clock instead of running behind it.
                if scroll {
                    // Each child a scroll of actions, turned with the crown; side by side as before.
                    TabView(selection: $page) {
                        ForEach(children) { child in
                            ScrollChild(child: child, selected: page == child.id, place: $place) { overview = true }.tag(child.id)
                        }
                    }
                    .tabViewStyle(.page)
                    .sheet(isPresented: $overview) { OverviewSheet(children: children, page: $page, from: place) }
                } else if Pages.on {
                    // The paged trial: each child has pages of their own, turned with the crown.
                    TabView(selection: $page) {
                        ForEach(children) { child in
                            PagedChild(child: child, selected: page == child.id, leaf: $leaf).tag(child.id)
                        }
                    }
                    .tabViewStyle(.page)
                } else {
                NavigationStack {
                    TabView(selection: $page) {
                        ForEach(children) { child in
                            ChildPage(child: child, showing: page == child.id).tag(child.id)
                        }
                    }
                    .tabViewStyle(.page)
                }
                }
            } else {
                VStack(spacing: 8) {
                    Image(systemName: "iphone")
                        .font(.title2)
                        .foregroundStyle(Tone.moon)
                    Text("Open Puggle on your iPhone")
                        .font(.system(.headline, design: .rounded))
                        .multilineTextAlignment(.center)
                    Text("Your children appear here once it has run.")
                        .font(.system(.footnote, design: .rounded))
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding()
            }
        }
        // Something logged (a nappy, bottle, meal or potty trip) fills the screen with a tick for a moment, with
        // Undo under it, as Apple Pay and Shortcuts say "done" (Tom, 7 December 2026). It names the child:
        // a nappy logged for Ollie can show over Bea's page.
        .overlay {
            if let last = model.undoable, last.request.action.isEntry, !dimmed {
                SavedTick(last: last, undo: { model.undo() }, close: { model.closeUndo() })
                    .id(last.id)
                    .transition(.opacity)
            }
        }
        // For a few seconds after a timer's tap, Undo at the foot of the screen.
        .overlay(alignment: .bottom) {
            // In the scroll of actions the main button takes a timer's tap back instead.
            if let last = model.undoable, !last.request.action.isEntry, !dimmed, !scroll {
                UndoBar(words: last.words) { model.undo() }
                    .id(last.id)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.snappy(duration: 0.3), value: model.undoable?.id)
        // The iPhone only sends a summary when something is logged, so the Watch asks as it comes to the front.
        .onChange(of: scenePhase, initial: true) { _, phase in
            if phase == .active { model.refresh() }
        }
        .alert(model.trouble ?? "", isPresented: Binding(get: { model.trouble != nil }, set: { if !$0 { model.trouble = nil } })) {
            Button("Close", role: .cancel) {}
        } message: {
            Text("Keep your iPhone nearby, then try again.")
        }
    }
}

/// "Wet nappy saved" and an Undo button, over the foot of the screen for a few seconds after a tap.
struct UndoBar: View {
    let words: String
    let undo: () -> Void

    var body: some View {
        HStack(spacing: 6) {
            Text(words)
                .font(.system(.footnote, design: .rounded).weight(.medium))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button(action: undo) {
                Text("Undo")
                    .font(.system(.footnote, design: .rounded).weight(.bold))
                    .foregroundStyle(Tone.ink)
                    .padding(.horizontal, 12)
                    .frame(minHeight: 32)
                    .background(Tone.moon, in: Capsule())
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Undo, \(words)")
        }
        .padding(.leading, 12)
        .padding(.trailing, 4)
        .padding(.vertical, 4)
        .background(.ultraThinMaterial, in: Capsule())
        .padding(.horizontal, 6)
        .padding(.bottom, 2)
    }
}

/// A tick, what was logged, whose and when, and Undo: the whole screen for a few seconds, or until tapped.
struct SavedTick: View {
    let last: WatchModel.Undoable
    let undo: () -> Void
    let close: () -> Void

    var body: some View {
        VStack(spacing: 4) {
            Spacer(minLength: 0)
            Image(systemName: "checkmark")
                .font(.system(size: 26, weight: .bold))
                .foregroundStyle(Tone.ink)
                .frame(width: 52, height: 52)
                .background(Tone.sea, in: Circle())
                .accessibilityHidden(true)
            Text(last.title)
                .font(.system(.headline, design: .rounded))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text("\(last.who), \(last.request.at.formatted(date: .omitted, time: .shortened))")
                .font(.system(.footnote, design: .rounded))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Spacer(minLength: 0)
            Button(action: undo) {
                Text("Undo")
                    .font(.system(.headline, design: .rounded))
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(Color.white.opacity(0.16), in: Capsule())
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Undo, \(last.title) for \(last.who)")
        }
        .padding(.horizontal, 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.ignoresSafeArea())
        .contentShape(Rectangle())
        .onTapGesture(perform: close)
        .accessibilityAddTraits(.isModal)
    }
}
