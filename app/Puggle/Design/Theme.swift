import CoreText
import SwiftUI

/// Palette from the spec (§10 Palette and type). Each surface and text
/// colour has a dark twin: warm text on near-black, with no white anywhere.
enum Palette {
    /// True while the night look is on. Set by `NightMode`, on the main thread only.
    /// Colours read the `NightTrait` in preference; this is for code with no traits to hand.
    @MainActor static var isNight = false
    /// When the night look last switched while the app was running.
    @MainActor static var nightChangedAt: Date?
    /// True for a moment after a switch, so the rebuilt root does not replay the splash.
    @MainActor static var nightJustChanged: Bool {
        guard let nightChangedAt else { return false }
        return Date.now.timeIntervalSince(nightChangedAt) < 2
    }

    static let ink = Color(light: 0x3A2A20, dark: 0xEBDDC4, night: 0xC2A988)
    static let paper = Color(light: 0xFBF6E9, dark: 0x2A2420, night: 0x15110E)
    static let sand = Color(light: 0xF2ECDD, dark: 0x14110F, night: 0x0A0807)
    static let field = Color(light: 0xEAE2D2, dark: 0x3B332D, night: 0x221C18)
    /// Behind anything you type into: lighter than paper, never pure white.
    static let input = Color(light: 0xFFFCF6, dark: 0x352E29, night: 0x1C1714)
    static let card = Color(light: 0xECE4D4, dark: 0x1F1A17, night: 0x100D0B)
    static let muted = Color(light: 0x6B5E52, dark: 0xB3A590, night: 0x9C8A72)
    /// The sleeping row. A touch lighter in dark so it still reads as blue.
    static let night = Color(light: 0x1B2440, dark: 0x25315A, night: 0x161C33)
    static let moon = Color(light: 0xF3E0B8, dark: 0xF3E0B8, night: 0xC4B08C)

    /// Ink for UIKit, which draws the navigation titles.
    static let inkUI = UIColor { traits in
        if traits[NightTrait.self] { return UIColor(hex: 0xC2A988) }
        return UIColor(hex: traits.userInterfaceStyle == .dark ? 0xEBDDC4 : 0x3A2A20)
    }

    /// Muted ink for UIKit: the tab bar's unselected items.
    static let mutedUI = UIColor { traits in
        if traits[NightTrait.self] { return UIColor(hex: 0x9C8A72) }
        return UIColor(hex: traits.userInterfaceStyle == .dark ? 0xB3A590 : 0x6B5E52)
    }

    /// The same in light and dark, for text on a coloured ground (night, moon, wattle).
    static let fixedInk = Color(hex: 0x3A2A20)
    /// Dimmed at night only, so nothing near white is left on screen.
    static let fixedPaper = Color(light: 0xFBF6E9, dark: 0xFBF6E9, night: 0xC9BEA8)

    static let wattle = Color(hex: 0xF4BE2C)
    /// The yellow inside the activity icons. Wattle by day. In dark it is Banksia, a deep mustard in the brand
    /// palette, so it sits back from the pale line as Wattle sits back from the dark one (15 November 2026).
    static let iconYellow = Color(light: 0xF4BE2C, dark: 0xB8861B, night: 0x8F6A18)
    static let harbour = Color(hex: 0x2A62B8)
    /// Red for deleting: deep enough to read on paper by day, brighter after dark (4.5:1 or more).
    static let waratah = Color(light: 0xC2412A, dark: 0xFF7A61, night: 0xF07560)
    /// The filled red circle behind a white icon: the same in every look (5:1 with white).
    static let waratahFill = Color(hex: 0xC2412A)
    static let gum = Color(hex: 0x3C9A5F)

    /// Soft fields: one per child.
    static let childColours: [Color] = [
        Color(light: 0xBFD9F5, dark: 0x2C4763, night: 0x1F3246), // Sky
        Color(light: 0xF3D9C9, dark: 0x5E4234, night: 0x422E25), // Shell
        Color(light: 0xCFE5D2, dark: 0x33523C, night: 0x243A2B), // Mint
        Color(light: 0xF4E7B0, dark: 0x5C5024, night: 0x40381A), // Sun
        Color(light: 0xE2D4F1, dark: 0x46395E, night: 0x30283F), // Lilac
        Color(light: 0xF6CFDC, dark: 0x5E3542, night: 0x42252E), // Rose
        Color(light: 0xC4E6E4, dark: 0x2C514F, night: 0x1F3937), // Sea
        Color(light: 0xDDD8D0, dark: 0x4A4540, night: 0x34302D), // Stone
    ]
    static let childColourNames = ["Sky", "Shell", "Mint", "Sun", "Lilac", "Rose", "Sea", "Stone"]

    static func childColour(_ index: Int16) -> Color {
        childColours[Int(index) % childColours.count]
    }
}

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255,
                  green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255,
                  alpha: 1)
    }
}

extension Color {
    /// A colour that follows the phone's light or dark appearance, with an
    /// optional dimmer value for the night look (see `Palette.isNight`).
    init(light: UInt32, dark: UInt32, night: UInt32? = nil) {
        self.init(uiColor: UIColor { traits in
            if let night, traits[NightTrait.self] { return UIColor(hex: night) }
            return UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }

    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}

/// Display type: the logotype, big numbers and screen titles.
///
/// Bricolage Grotesque once its font file is added (see README); until then
/// the system rounded face stands in. Either way the size is the optical size:
/// - The system face picks its own optical size and tracking for each point size.
/// - Bricolage is a variable font with an optical-size axis. It is set to the
///   point size being drawn, so 64 pt numerals get the display cut and 26 pt
///   titles get the sturdier text cut, instead of one cut stretched to every size.
/// Sizes also follow Dynamic Type, up to a limit so the big numbers still fit.
enum DisplayType {
    private static let opticalSize = 0x6F70_737A // 'opsz'
    private static let weight = 0x7767_6874      // 'wght'
    private static let width = 0x7764_7468       // 'wdth'

    private static let family = "Bricolage Grotesque"
    /// The face to start from, by its exact name, or nil if the font file is not in the app.
    /// Looked up by name: asking for the family alone falls back to the system font.
    private static let faceName: String? = {
        let names = UIFont.fontNames(forFamilyName: family)
        return names.first { !$0.contains("_") } ?? names.first
    }()

    static func font(_ size: CGFloat) -> Font {
        guard let faceName, let base = UIFont(name: faceName, size: size) else {
            return .system(size: size, weight: .heavy, design: .rounded)
        }
        // Which axes this file has; a static cut has none and is used as it is.
        let axes = (CTFontCopyVariationAxes(base) as? [[String: Any]] ?? [])
            .compactMap { $0[kCTFontVariationAxisIdentifierKey as String] as? Int }
        guard !axes.isEmpty else { return Font(base) }
        var variation: [Int: CGFloat] = [:]
        if axes.contains(opticalSize) { variation[opticalSize] = min(max(size, 12), 96) }
        if axes.contains(weight) { variation[weight] = 800 }
        if axes.contains(width) { variation[width] = 100 }
        let key = UIFontDescriptor.AttributeName(rawValue: kCTFontVariationAttribute as String)
        return Font(UIFont(descriptor: base.fontDescriptor.addingAttributes([key: variation]), size: size))
    }
}

private struct DisplayFont: ViewModifier {
    @ScaledMetric private var scaled: CGFloat
    private let base: CGFloat

    init(size: CGFloat) {
        base = size
        _scaled = ScaledMetric(wrappedValue: size, relativeTo: .largeTitle)
    }

    func body(content: Content) -> some View {
        // Grows with the reader's text size, but not past half as big again.
        content.font(DisplayType.font(min(scaled, base * 1.5)))
    }
}

extension View {
    /// Display type at a design size in points. See `DisplayType`.
    func displayFont(_ size: CGFloat) -> some View { modifier(DisplayFont(size: size)) }
}

/// Filled pill, no outline or hard shadow (Refined Puggle).
struct PillButtonStyle: ButtonStyle {
    var primary = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .frame(maxWidth: .infinity, minHeight: 54)
            .foregroundStyle(primary ? Palette.paper : Palette.ink)
            .background(primary ? Palette.ink : Palette.field, in: Capsule())
            .opacity(configuration.isPressed ? 0.8 : 1)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.spring(duration: 0.2, bounce: 0), value: configuration.isPressed)
    }
}

/// Child chip: soft colour, used to label entries and pick children.
struct ChildChip: View {
    let child: Child
    var selected = true
    /// For pickers: selection shows as a tick and a border as well as the colour.
    var ticked = false
    /// Picker size: tall enough to tap, and the same as the buttons beside it.
    var large = false

    var body: some View {
        HStack(spacing: 4) {
            if ticked {
                Image(systemName: "checkmark").font(.caption2.weight(.bold))
            }
            Text(child.displayName)
        }
        .font((large ? Font.subheadline : .footnote).weight(.semibold))
        .padding(.horizontal, large ? 14 : 10)
        .frame(minHeight: large ? 40 : 26)
        .background(selected ? Palette.childColour(child.colourIndex) : Palette.field, in: Capsule())
        .overlay(Capsule().strokeBorder(Palette.ink, lineWidth: ticked ? 1.5 : 0))
        .foregroundStyle(Palette.ink)
    }
}

/// Placeholder avatar until photos and characters are added.
struct ChildAvatar: View {
    let child: Child
    var size: CGFloat = 48

    var body: some View {
        Circle()
            .fill(Palette.childColour(child.colourIndex))
            .frame(width: size, height: size)
            .overlay(Text(child.initial).font(.system(size: size * 0.42, weight: .bold, design: .rounded)))
            .foregroundStyle(Palette.ink)
            .accessibilityLabel(child.displayName)
    }
}

/// The night look, as a trait iOS knows about. Changing it re-resolves every
/// colour in place, so nothing is rebuilt and open sheets stay open.
struct NightTrait: UITraitDefinition {
    static let defaultValue = false
    static let affectsColorAppearance = true
    static let name = "PuggleNight"
}

private struct NightKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    /// Set once at the root from `NightMode`; flows down to UIKit as `NightTrait`.
    var puggleNight: Bool {
        get { self[NightKey.self] }
        set { self[NightKey.self] = newValue }
    }
}

extension NightKey: UITraitBridgedEnvironmentKey {
    static func read(from traitCollection: UITraitCollection) -> Bool { traitCollection[NightTrait.self] }
    static func write(to mutableTraits: inout UIMutableTraits, value: Bool) { mutableTraits[NightTrait.self] = value }
}


// MARK: Sheets that fit what is in them

/// How tall a sheet's contents are.
struct SheetContentHeight: PreferenceKey {
    static let defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = max(value, nextValue()) }
}

extension View {
    /// On a sheet's contents, inside its scroll view: reports how tall they are.
    func measuredForSheet() -> some View {
        background(GeometryReader { geometry in
            Color.clear.preference(key: SheetContentHeight.self, value: geometry.size.height)
        })
    }

    /// On the sheet itself: it opens at the height of its contents (see `measuredForSheet`) plus `chrome`, the
    /// title bar and anything pinned below, so nothing waits under the edge and there is no pulling up for a few
    /// rows (Tom, 20 November 2026). Taller than the screen, or at the largest text sizes, it opens full height.
    func fittedSheet(chrome: CGFloat = 64, full: Bool = false) -> some View {
        modifier(FittedSheet(chrome: chrome, full: full))
    }
}

extension View {
    /// On a sheet's list or form: reports how tall its rows are (iOS 18 and later; before, the sheet keeps half
    /// and full height).
    func measuredListForSheet() -> some View { modifier(ListMeasure()) }
}

private struct SheetHeightReport: EnvironmentKey {
    nonisolated(unsafe) static let defaultValue: (CGFloat) -> Void = { _ in }
}

extension EnvironmentValues {
    fileprivate var reportSheetHeight: (CGFloat) -> Void {
        get { self[SheetHeightReport.self] }
        set { self[SheetHeightReport.self] = newValue }
    }
}

private struct ListMeasure: ViewModifier {
    @Environment(\.reportSheetHeight) private var report

    func body(content: Content) -> some View {
        if #available(iOS 18.0, *) {
            content.onScrollGeometryChange(for: CGFloat.self, of: { $0.contentSize.height }) { _, height in report(height) }
        } else {
            content
        }
    }
}

private struct FittedSheet: ViewModifier {
    let chrome: CGFloat
    /// Full height whatever is in it.
    let full: Bool
    @State private var height: CGFloat = 0
    @Environment(\.dynamicTypeSize) private var textSize

    func body(content: Content) -> some View {
        content
            .environment(\.reportSheetHeight, { new in
                Task { @MainActor in if abs(new - height) > 1 { height = new } }
            })
            .onPreferenceChange(SheetContentHeight.self) { height = $0 }
            .presentationDetents(detents)
            .presentationDragIndicator(.visible)
    }

    private var detents: Set<PresentationDetent> {
        if full || textSize.isAccessibilitySize { return [.large] }
        guard height > 0 else { return [.medium] }
        let total = height + chrome
        return total > UIScreen.main.bounds.height * 0.9 ? [.large] : [.height(total)]
    }
}

// MARK: Rows that scroll sideways

extension View {
    /// On a row of chips that scrolls sideways: the row fades out at an edge while there is more past it, so a
    /// chip cut in half reads as "more this way" (28 November 2026). A row that fits is left alone.
    func fadingSides() -> some View { modifier(FadingSides()) }
}

private struct FadingSides: ViewModifier {
    @State private var before = false
    @State private var after = false

    func body(content: Content) -> some View {
        if #available(iOS 18.0, *) {
            content
                .onScrollGeometryChange(for: [Bool].self, of: { geometry in
                    [geometry.contentOffset.x > 4,
                     geometry.contentOffset.x + geometry.containerSize.width < geometry.contentSize.width - 4]
                }) { _, now in
                    withAnimation(.easeOut(duration: 0.15)) { before = now[0]; after = now[1] }
                }
                .mask {
                    HStack(spacing: 0) {
                        LinearGradient(colors: [.black.opacity(before ? 0 : 1), .black], startPoint: .leading, endPoint: .trailing)
                            .frame(width: 28)
                        Color.black
                        LinearGradient(colors: [.black, .black.opacity(after ? 0 : 1)], startPoint: .leading, endPoint: .trailing)
                            .frame(width: 28)
                    }
                    .environment(\.layoutDirection, .leftToRight)
                }
        } else {
            content
        }
    }
}

// MARK: Rows to type in

extension View {
    /// On a text field that is a row of a list: the row is paper like the others. Before, such rows were always
    /// the lighter colour.
    func typingRow() -> some View { modifier(TypingRow()) }

    /// What VoiceOver calls a text box once it has something in it. A box with nothing but a prompt loses its name
    /// when the prompt goes: "Calpol, text field". While it is empty the prompt is read, so the name is left off
    /// and nothing is said twice (review 2A4, 5 December 2026).
    func spokenName(_ name: String, typed: String) -> some View { accessibilityLabel(typed.isEmpty ? "" : name) }
}

private struct TypingRow: ViewModifier {
    @FocusState private var typing: Bool
    private static let lighter = UserDefaults.standard.string(forKey: "debugTypingRow") == "lighter"

    func body(content: Content) -> some View {
        content
            .focused($typing)
            // Tom tried lighter while typing and found it wasn't needed (28 November 2026): paper always, as
            // iOS keeps every row of a list one colour. "-debugTypingRow lighter" brings the lighter row back.
            .listRowBackground(typing && Self.lighter ? Palette.input : Palette.paper)
            .animation(.easeOut(duration: 0.15), value: typing)
    }
}
