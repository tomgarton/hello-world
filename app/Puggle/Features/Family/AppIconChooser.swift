import SwiftUI
import UIKit

/// The app icons: the one everyone has, and fifteen a tip opens (20 December 2026). Each raw value is the name
/// of an Icon Composer document in Resources/Icons, made by tools/make_extra_icons.py, with a small picture
/// of it in the asset catalogue as "IconChoice-<name>".
enum AppIconChoice: String, CaseIterable, Identifiable {
    case wattle = "Wattle"
    case sky = "Sky", blush = "Blush", sage = "Sage", lilac = "Lilac", paper = "Paper", night = "Night", blue = "Blue"
    case beanie = "Beanie", sunHat = "SunHat", rainHat = "RainHat", hearts = "Hearts"
    case holo = "Holo", holoSticker = "HoloSticker", cosmos = "Cosmos", glitter = "Glitter"

    var id: String { rawValue }

    /// What iOS calls it. The icon everyone has is no alternate at all.
    var alternateName: String? { self == .wattle ? nil : rawValue }

    var label: String {
        switch self {
        case .wattle: "Wattle"
        case .sky: "Sky"
        case .blush: "Blush"
        case .sage: "Sage"
        case .lilac: "Lilac with sparkles"
        case .paper: "Paper"
        case .night: "Asleep at night"
        case .blue: "Deep blue"
        case .beanie: "Beanie"
        case .sunHat: "Sun hat and sunnies"
        case .rainHat: "Rain hat"
        case .hearts: "Heart sunnies"
        case .holo: "Holo"
        case .holoSticker: "Holo sticker"
        case .cosmos: "Cosmos"
        case .glitter: "Glitter"
        }
    }

    /// Whether these tips open it. Any tip opens all but cosmos, which is kept for the largest
    /// (Tom, 20 December 2026: "Cosmos for largest").
    func isOpen(given: Set<String>) -> Bool {
        switch self {
        case .wattle: true
        case .cosmos: given.contains(TipJar.ids[TipJar.ids.count - 1])
        default: !given.isEmpty
        }
    }
}

/// The icons on the tip jar page: all of them shown, the ones not yet open faint.
struct AppIconChooser: View {
    let given: Set<String>
    @State private var current = UIApplication.shared.alternateIconName
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 12), count: 4)

    var body: some View {
        VStack(spacing: 14) {
            VStack(spacing: 4) {
                Text("App icons").font(.headline).foregroundStyle(Palette.ink)
                Text(caption)
                    .font(.footnote).foregroundStyle(Palette.muted)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            LazyVGrid(columns: columns, spacing: 14) {
                ForEach(AppIconChoice.allCases) { icon in
                    let open = icon.isOpen(given: given)
                    let chosen = icon.alternateName == current
                    Button { choose(icon) } label: {
                        Image("IconChoice-\(icon.rawValue)")
                            .resizable().scaledToFit()
                            .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
                            .opacity(open ? 1 : 0.5)
                            .padding(4)
                            .overlay {
                                if chosen {
                                    RoundedRectangle(cornerRadius: 19, style: .continuous).strokeBorder(Palette.ink, lineWidth: 2.5)
                                }
                            }
                            .frame(maxWidth: 76)
                    }
                    .buttonStyle(.plain)
                    .disabled(!open)
                    .accessibilityLabel("\(icon.label) icon")
                    .accessibilityValue(chosen ? "Chosen" : open ? "" : icon == .cosmos ? "Opens with the largest tip" : "Opens with a tip")
                    .accessibilityAddTraits(chosen ? .isSelected : [])
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity)
        .background(Palette.paper, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var caption: String {
        if given.isEmpty { return "Any tip opens these. The cosmos icon comes with the largest." }
        if AppIconChoice.cosmos.isOpen(given: given) { return "Choose the one for your Home Screen." }
        return "Choose the one for your Home Screen. The cosmos icon comes with the largest tip."
    }

    private func choose(_ icon: AppIconChoice) {
        guard icon.alternateName != current else { return }
        UIApplication.shared.setAlternateIconName(icon.alternateName) { error in
            Task { @MainActor in
                if error == nil { current = icon.alternateName }
            }
        }
    }
}

/// The row in Settings, under Look and feel (Tom, 20 December 2026: "Add a row in Settings for the app icons").
/// Like the tip jar's row it waits for the tips to exist: until then there is nothing to open the icons with.
struct AppIconRow: View {
    @ObservedObject private var jar = TipJar.shared
    @State private var current = UIApplication.shared.alternateIconName

    var body: some View {
        if jar.available || !jar.given.isEmpty {
            NavigationLink { AppIconView() } label: {
                LabeledContent("App icon", value: AppIconChoice.allCases.first { $0.alternateName == current }?.label ?? "Wattle")
            }
            .onAppear { current = UIApplication.shared.alternateIconName }
        }
    }
}

/// The icons on a page of their own, with the way to the tip jar for someone who has not tipped.
struct AppIconView: View {
    @ObservedObject private var jar = TipJar.shared

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                AppIconChooser(given: jar.given)
                if !AppIconChoice.cosmos.isOpen(given: jar.given), jar.available {
                    NavigationLink { TipJarView(icons: false) } label: {
                        Text("Open the tip jar")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Palette.ink)
                            .padding(.horizontal, 20).frame(minHeight: 44)
                            .background(Palette.ink.opacity(0.08), in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 130)
        }
        .background(Palette.sand)
        .navigationTitle("App icon")
        .navigationBarTitleDisplayMode(.inline)
        .task { await jar.load() }
    }
}
