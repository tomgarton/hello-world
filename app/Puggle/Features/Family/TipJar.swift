import StoreKit
import SwiftUI

/// The tip jar (Tom, 20 December 2026: "Can we add a tip jar section", after Apollo's). A tip unlocks nothing:
/// everything stays free. The sizes are consumable purchases made in App Store Connect under the ids below.
/// Until those exist and load, the row in Settings does not show, so a build can carry this safely.
/// "-debugTips 1" shows the page with made-up prices and a pretend purchase, for looking at.
///
/// A tip also opens extra app icons, as a thank-you (Tom, 20 December 2026: "if someone tips, then they should
/// get access to some other app icon options"). Any tip opens them all but cosmos, which the largest opens.
/// Which sizes someone has given comes from Apple's purchase history (Info.plist's
/// SKIncludeConsumableInAppPurchaseHistory, iOS 18 and later) and from a note on the phone, which is all iOS 17 has.
/// "-debugTipped small,huge" pretends those sizes were given.
@MainActor
final class TipJar: ObservableObject {
    static let shared = TipJar()

    struct Size: Identifiable {
        let id: String
        let name: String
        let price: String
        let product: Product?
    }

    /// Smallest first. The names are what the tip might buy the person who makes the app.
    nonisolated static let ids = ["small", "medium", "large", "huge"].map { "com.tomgarton.puggle.tip.\($0)" }
    private static let names = ["A coffee", "A slice of cake", "A takeaway dinner", "A babysitter"]

    @Published private(set) var sizes: [Size] = []
    /// The size being paid for, while the App Store's sheet is up.
    @Published private(set) var paying: String?
    /// Counts tips given in this visit: each sets off the thank-you.
    @Published private(set) var thanks = 0
    @Published var problem: String?
    /// The ids of the sizes this person has given, as far as the phone and Apple's history know.
    @Published private(set) var given: Set<String> = []

    static var pretend: Bool { UserDefaults.standard.string(forKey: "debugTips") == "1" }

    /// Whether there is anything to show.
    var available: Bool { !sizes.isEmpty }
    /// Whether this person has ever tipped, on this phone.
    var hasTipped: Bool { UserDefaults.standard.integer(forKey: "tipsGiven") > 0 }

    private var updates: Task<Void, Never>?

    private init() {
        given = Set(UserDefaults.standard.stringArray(forKey: "tipSizesGiven") ?? [])
        if let pretended = UserDefaults.standard.string(forKey: "debugTipped") {
            given = Set(pretended.split(separator: ",").map { "com.tomgarton.puggle.tip.\($0)" })
        }
        // A tip approved later (Ask to Buy, a bank's check) still arrives, and is finished here.
        updates = Task { [weak self] in
            for await result in Transaction.updates {
                if case .verified(let transaction) = result, TipJar.ids.contains(transaction.productID) {
                    await transaction.finish()
                    self?.thank(transaction.productID)
                }
            }
        }
        Task { [weak self] in await self?.readHistory() }
    }

    /// Tips Apple remembers for this Apple Account: a new phone or a reinstall gets its icons back.
    /// Before iOS 18 Apple's history leaves finished tips out, and this finds nothing.
    private func readHistory() async {
        guard !TipJar.pretend else { return }
        var found: Set<String> = []
        for await result in Transaction.all {
            if case .verified(let transaction) = result, TipJar.ids.contains(transaction.productID),
               transaction.revocationDate == nil {
                found.insert(transaction.productID)
            }
        }
        guard !found.isSubset(of: given) else { return }
        given.formUnion(found)
        UserDefaults.standard.set(Array(given), forKey: "tipSizesGiven")
    }

    func load() async {
        guard sizes.isEmpty else { return }
        if TipJar.pretend {
            sizes = zip(TipJar.ids, zip(TipJar.names, ["$1.99", "$4.99", "$9.99", "$19.99"]))
                .map { Size(id: $0, name: $1.0, price: $1.1, product: nil) }
            return
        }
        let products = (try? await Product.products(for: TipJar.ids)) ?? []
        sizes = TipJar.ids.enumerated().compactMap { index, id in
            products.first { $0.id == id }.map { Size(id: id, name: TipJar.names[index], price: $0.displayPrice, product: $0) }
        }
    }

    func tip(_ size: Size) async {
        guard paying == nil else { return }
        paying = size.id
        defer { paying = nil }
        guard let product = size.product else {
            // The pretend purchase.
            try? await Task.sleep(for: .seconds(0.5))
            thank(size.id)
            return
        }
        do {
            switch try await product.purchase() {
            case .success(.verified(let transaction)):
                await transaction.finish()
                thank(size.id)
            case .success(.unverified):
                problem = "The App Store couldn't confirm that. Nothing was charged by the app."
            case .pending, .userCancelled:
                break
            @unknown default:
                break
            }
        } catch {
            problem = "That didn't go through. Nothing was charged. Try again in a moment."
        }
    }

    private func thank(_ id: String) {
        given.insert(id)
        if !TipJar.pretend {
            UserDefaults.standard.set(Array(given), forKey: "tipSizesGiven")
            UserDefaults.standard.set(UserDefaults.standard.integer(forKey: "tipsGiven") + 1, forKey: "tipsGiven")
        }
        Haptics.tap()
        thanks += 1
    }
}

/// The row in Settings. It shows only once the sizes have loaded, which Settings asks for as it opens
/// (a row that is not there yet cannot ask for itself).
struct TipJarRow: View {
    @ObservedObject private var jar = TipJar.shared

    var body: some View {
        // Someone who has tipped keeps the row without the App Store: their icons are chosen on its page.
        if jar.available || !jar.given.isEmpty {
            NavigationLink { TipJarView() } label: {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Tip jar").foregroundStyle(Palette.ink)
                    Text("The app is free. A tip helps keep it going.")
                        .font(.footnote).foregroundStyle(Palette.muted).fixedSize(horizontal: false, vertical: true)
                }
                .padding(.vertical, 3)
            }
        }
    }
}

struct TipJarView: View {
    @ObservedObject private var jar = TipJar.shared
    /// Whether the icons show under the prices. Not when the page was reached from the icons' own page.
    var icons = true

    var body: some View {
        ScrollView {
            VStack(spacing: 22) {
                VStack(spacing: 10) {
                    Text(jar.thanks > 0 ? "Thank you.\nThat means a lot" : "Free to use,\nand staying free")
                        .displayFont(30)
                        .multilineTextAlignment(.center)
                    Text(jar.thanks > 0
                         ? "Your tip goes towards keeping the app on the App Store and making it better."
                         : "There are no ads, and everything the app does is free. If the app has helped, a tip goes towards keeping it on the App Store and making it better.")
                        .font(.body).foregroundStyle(Palette.muted)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, 12)
                .padding(.top, 8)
                .accessibilityElement(children: .combine)

                VStack(spacing: 0) {
                    ForEach(Array(jar.sizes.enumerated()), id: \.element.id) { index, size in
                        if index > 0 { Divider().overlay(Palette.ink.opacity(0.08)).padding(.leading, 58) }
                        TipRow(index: index, size: size, jar: jar)
                        .padding(.horizontal, 16)
                        .frame(minHeight: 64)
                    }
                }
                .background(Palette.paper, in: RoundedRectangle(cornerRadius: 22, style: .continuous))

                Text("A tip is paid once through your Apple Account. It isn't a subscription. As a thank-you, any tip opens extra app icons, and the largest opens one more.")
                    .font(.footnote).foregroundStyle(Palette.muted)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 12)

                if icons { AppIconChooser(given: jar.given) }
            }
            .padding(.horizontal, 16)
            // Room for the last row of icons to clear the sample family's banner.
            .padding(.bottom, 130)
        }
        .background(Palette.sand)
        .overlay {
            // Over the whole screen: held inside the page, the pieces were cut off in a line under the title
            // (Tom, 20 December 2026: "The confetti has a hard line at the top").
            PaperConfetti(trigger: jar.thanks, from: UnitPoint(x: 0.5, y: 0.26), count: 70)
                .ignoresSafeArea()
                .allowsHitTesting(false)
        }
        .navigationTitle("Tip jar")
        .navigationBarTitleDisplayMode(.inline)
        .task { await jar.load() }
        .alert("Tip not sent", isPresented: Binding(get: { jar.problem != nil }, set: { if !$0 { jar.problem = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(jar.problem ?? "")
        }
    }
}

/// One size of tip: its sparkle, its name and the price to tap.
private struct TipRow: View {
    let index: Int
    let size: TipJar.Size
    @ObservedObject var jar: TipJar

    /// How loud the price is. Soft grey chosen; "-debugTipPill ink|soft|outline|colour" keeps the others: four dark pills in a column read as
    /// four main buttons (Tom, 20 December 2026: "I don't think these all need to be primary buttons").
    private let look = UserDefaults.standard.string(forKey: "debugTipPill") ?? "soft"
    private var solid: Bool { look == "ink" }

    @ViewBuilder private var pill: some View {
        switch look {
        case "soft": Capsule().fill(Palette.ink.opacity(0.08))
        case "outline": Capsule().strokeBorder(Palette.ink.opacity(0.35), lineWidth: 1.5)
        case "colour": Capsule().fill(Palette.childColour(Int16(index + 1)).opacity(0.28))
        case "ink": Capsule().fill(Palette.ink)
        default: Capsule().fill(Palette.ink.opacity(0.08))
        }
    }

    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        let side = 14 + CGFloat(index) * 5
        HStack(spacing: 14) {
            // Puggle's own sparkle, one size up for each tip.
            Quatrefoil().fill(Palette.childColour(Int16(index + 1)))
                .frame(width: side, height: side)
                .frame(width: 30)
                .accessibilityHidden(true)
            if textSize.isAccessibilitySize {
                // At the largest text the name and the price each need the row's width.
                VStack(alignment: .leading, spacing: 8) {
                    Text(size.name).foregroundStyle(Palette.ink).fixedSize(horizontal: false, vertical: true)
                    price
                }
                .padding(.vertical, 12)
                Spacer(minLength: 0)
            } else {
                Text(size.name).foregroundStyle(Palette.ink)
                Spacer(minLength: 8)
                price
            }
        }
    }

    private var price: some View {
        Button { Task { await jar.tip(size) } } label: {
            Group {
                if jar.paying == size.id { ProgressView().tint(solid ? Palette.paper : Palette.ink) } else { Text(size.price) }
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(solid ? Palette.paper : Palette.ink)
            .padding(.horizontal, 16).frame(minWidth: 84, minHeight: 40)
            .background { pill }
        }
        .buttonStyle(.plain)
        .disabled(jar.paying != nil)
        .accessibilityLabel("Tip \(size.price), \(size.name.lowercased())")
    }
}
