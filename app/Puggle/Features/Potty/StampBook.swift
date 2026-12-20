import SwiftUI

/// A sticker a child has earned. Stickers are for things that happened:
/// finished cards, firsts, new foods tried, milestones and potty days in total.
/// There are no streaks, nothing expires, and nothing is earned for logging.
struct EarnedSticker: Identifiable {
    let id: String
    let title: String
    var style = StickerStyle()
    /// What it was for, on the back.
    var detail = ""
    /// Who earned it and when, engraved on the back.
    var child = ""
    var earnedOn: Date?
}

extension FamilyStore {
    func earnedStickers(for child: Child) -> [EarnedSticker] {
        let events = Array(child.events ?? []).sorted { ($0.startedAt ?? .distantPast) < ($1.startedAt ?? .distantPast) }
        var earned: [EarnedSticker] = []
        func add(_ id: String, _ title: String, _ style: StickerStyle, _ detail: String, on date: Date?) {
            earned.append(EarnedSticker(id: id, title: title, style: style, detail: detail, child: child.displayName, earnedOn: date))
        }

        // Finished stamp cards: earned when the last stamp of that card went on.
        let stamps = stickers(for: child)
        let cards = stamps.count / Stamp.perCard
        func cardDone(_ count: Int) -> Date? { stamps[count * Stamp.perCard - 1].startedAt }
        if cards >= 1 { add("card-1", "First card", .card(0), "Five stamps on a card, and the shiny one on the end.", on: cardDone(1)) }
        for count in [5, 10, 25, 50] where cards >= count {
            add("card-\(count)", "\(count) cards", .card(count), "\(count) stamp cards filled.", on: cardDone(count))
        }

        // Firsts on the potty.
        let potty = events.filter { $0.kind == .potty }
        if let wee = potty.first(where: { $0.detail == "Wee" }) {
            add("wee", "First wee on the potty", StickerStyle(shape: "shape-pebble", foil: nil, colour: Color(hex: 0xCFE5D2), emblem: "icon-potty"),
                "The first wee on the potty.", on: wee.startedAt)
        }
        if let poo = potty.first(where: { $0.detail == "Poo" }) {
            add("poo", "First poo on the potty", StickerStyle(shape: "shape-pebble", foil: nil, colour: Color(hex: 0xF3D9C9), emblem: "icon-potty"),
                "The first poo on the potty.", on: poo.startedAt)
        }

        // Days with a wee or a poo on the potty, in total (never in a row). An accident
        // on the same day changes nothing: an accident never takes anything away.
        var days: [Date: (success: Bool, accident: Bool)] = [:]
        for event in potty {
            guard let at = event.startedAt else { continue }
            let day = Calendar.current.startOfDay(for: at)
            var entry = days[day] ?? (false, false)
            if event.detail == "Accident" { entry.accident = true }
            if event.detail == "Wee" || event.detail == "Poo" { entry.success = true }
            days[day] = entry
        }
        let dryDays = days.filter { $0.value.success }.keys.sorted()
        let sea = StickerStyle(shape: "shape-soft-square", foil: .sea, emblem: "sun", finish: .holo)
        if !dryDays.isEmpty { add("dry-1", "First potty day", sea, "A day with a wee or a poo on the potty.", on: dryDays[0]) }
        for count in [3, 7, 14, 30] where dryDays.count >= count {
            add("dry-\(count)", "\(count) potty days", sea, "\(count) days on the potty, in total.", on: dryDays[count - 1])
        }

        // New foods tried, in the order they were first tried.
        var seen = Set<String>()
        var firstTried: [Date] = []
        for event in events where event.kind == .solids {
            let name = (event.detail ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            if !name.isEmpty, seen.insert(name).inserted, let at = event.startedAt { firstTried.append(at) }
        }
        let gold = StickerStyle(shape: "shape-soft-hexagon", foil: .gold, emblem: "icon-solids", finish: .glitter)
        if !firstTried.isEmpty { add("food-1", "First food", gold, "A first taste of something new.", on: firstTried[0]) }
        for count in [5, 10, 20, 50] where firstTried.count >= count {
            add("food-\(count)", "\(count) new foods", gold, "\(count) different foods tried.", on: firstTried[count - 1])
        }

        // Milestones.
        for event in milestones(for: child) {
            // A first the book already gave a sticker for ("First food") is not given a second one.
            let title = (event.detail ?? "Milestone").lowercased()
            if earned.contains(where: { $0.title.lowercased() == title }) { continue }
            add(event.objectID.uriRepresentation().absoluteString, event.detail ?? "Milestone",
                StickerStyle(shape: "shape-blossom", foil: .sunset, emblem: "icon-milestone",
                             finish: .milestone(event.detail ?? "")), "", on: event.startedAt)
        }
        return earned
    }
}

/// The stickers a child has earned, large, three to a row, each with its name
/// and when it was earned, like a cabinet of awards. Only earned ones are
/// shown, so nothing looks missing. Tap one to hold it and turn it over.
struct EarnedStickersGrid: View {
    let stickers: [EarnedSticker]
    @State private var looking: EarnedSticker?

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12, alignment: .top), count: 3), spacing: 26) {
            ForEach(stickers) { sticker in
                Button { looking = sticker } label: {
                    VStack(spacing: 8) {
                        GeometryReader { geometry in
                            StickerView(style: sticker.style, size: geometry.size.width)
                        }
                        .aspectRatio(1, contentMode: .fit)
                        VStack(spacing: 2) {
                            Text(sticker.title)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Palette.ink)
                                .lineLimit(2)
                            if let date = sticker.earnedOn {
                                Text(date.formatted(.dateTime.day().month(.abbreviated).year()))
                                    .font(.caption)
                                    .foregroundStyle(Palette.muted)
                                    .monospacedDigit()
                            }
                        }
                        .multilineTextAlignment(.center)
                    }
                }
                .buttonStyle(PressStyle())
                .accessibilityElement(children: .combine)
                .accessibilityLabel("\(sticker.title) sticker")
                .accessibilityHint("Opens it large")
            }
        }
        .padding(.vertical, 4)
        .sheet(item: $looking) { StickerDetailView(sticker: $0) }
    }
}

/// A child's stickers, on their page.
struct EarnedStickersView: View {
    @EnvironmentObject private var store: FamilyStore
    @ObservedObject var child: Child

    var body: some View {
        let stickers = store.earnedStickers(for: child)
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                if stickers.isEmpty {
                    Text("Stickers appear as \(child.displayName) earns them: a first food, a milestone, a full card.")
                        .foregroundStyle(Palette.muted)
                } else {
                    EarnedStickersGrid(stickers: stickers)
                }
                Text("A sticker is never taken away.")
                    .font(.footnote)
                    .foregroundStyle(Palette.muted)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Palette.sand)
        .foregroundStyle(Palette.ink)
        .navigationTitle("\(child.displayName)'s stickers")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// The stamp book: the card being filled, the finished cards, and the
/// stickers earned. It only ever adds up.
struct StampBookView: View {
    @EnvironmentObject private var store: FamilyStore
    @Environment(\.dismiss) private var dismiss
    let children: [Child]
    @State private var playing = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    // Back to the stamps, crayons and pens, just to play.
                    Button { playing = true } label: {
                        HStack(spacing: 12) {
                            StampMark(stamp: .star, ink: .red, size: 40)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Stamps, crayons and pens").font(.headline)
                                Text("Play and colour in. Nothing here counts.")
                                    .font(.footnote)
                                    .foregroundStyle(Palette.muted)
                            }
                            Spacer(minLength: 0)
                            Image(systemName: "chevron.right").font(.footnote).foregroundStyle(Palette.muted)
                        }
                        .padding(14)
                        .foregroundStyle(Palette.ink)
                        .background(Palette.paper, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    }
                    .buttonStyle(PressStyle(scale: 0.98))
                    ForEach(children) { child in
                        book(for: child)
                    }
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .background(Palette.sand)
            .protectedCover(isPresented: $playing) { PlayPadView() }
            .navigationTitle("Stamp book")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
        .foregroundStyle(Palette.ink)
    }

    @ViewBuilder private func book(for child: Child) -> some View {
        let cards = store.stampCards(for: child)
        let current = cards.last.flatMap { $0.count < Stamp.perCard ? $0 : nil }
        let finished = Array(cards.enumerated()).filter { $0.element.count == Stamp.perCard }
        let stickers = store.earnedStickers(for: child)
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                ChildAvatar(child: child, size: 36)
                Text(child.displayName).font(.title3.weight(.semibold))
            }
            // The card being filled, or a fresh one ready to start.
            PlayfulCard(theme: .forCard(current == nil ? cards.count : cards.count - 1), impressions: current ?? [],
                        sticker: .card(current == nil ? cards.count : cards.count - 1))
            Text(current.map { "\(Stamp.perCard - $0.count) to go before the shiny one." } ?? "A new card, ready for its first stamp.")
                .font(.subheadline)
                .foregroundStyle(Palette.muted)

            if !finished.isEmpty {
                SquiggleLabel("Finished cards").padding(.vertical, 4)
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                    ForEach(finished.reversed(), id: \.offset) { index, card in
                        CardCanvas {
                            StampCardFace(theme: .forCard(index), impressions: card, sticker: .card(index), hasSticker: true)
                        }
                        .shadow(color: .black.opacity(0.18), radius: 4, y: 3)
                    }
                }
            }
            if !stickers.isEmpty {
                SquiggleLabel("Stickers earned").padding(.vertical, 4)
                EarnedStickersGrid(stickers: stickers)
            }
        }
    }
}

/// A card that can be played with: drag a corner to fold it over. Fold every
/// corner, or the same corner three times, and it turns over to show Puggle
/// drawn in crayon on the back. Tap to turn it back.
struct PlayfulCard: View {
    let theme: CardTheme
    let impressions: [Impression]
    var sticker = StickerStyle()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var curl: CGFloat = 0
    @State private var corner = CGPoint(x: StampCard.size.width, y: 0)
    @State private var held = false
    @State private var pulls: [String: Int] = [:]
    @State private var flipped = false

    var body: some View {
        CardCanvas {
            ZStack(alignment: .topLeading) {
                StampCardFace(theme: theme, impressions: impressions, sticker: sticker)
                    .modifier(PaperEffects(curl: reduceMotion ? 0 : curl, corner: corner, rippleOrigin: .zero, rippleStart: nil))
                    .opacity(flipped ? 0 : 1)
                    .animation(.linear(duration: 0.01).delay(0.25), value: flipped)
                CardBack(theme: theme)
                    .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
                    .opacity(flipped ? 1 : 0)
                    .animation(.linear(duration: 0.01).delay(0.25), value: flipped)
            }
            .rotation3DEffect(.degrees(flipped ? 180 : 0), axis: (x: 0, y: 1, z: 0), perspective: 0.4)
            .contentShape(Rectangle())
            .gesture(fold, including: flipped || reduceMotion ? .none : .all)
            .onTapGesture {
                if flipped { withAnimation(.easeInOut(duration: 0.5)) { flipped = false } }
            }
        }
        .scaleEffect(held ? 1.02 : 1)
        .shadow(color: .black.opacity(held ? 0.28 : 0.2), radius: held ? 14 : 8, y: held ? 10 : 5)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(flipped ? "The back of the card: a crayon drawing of Puggle"
                                    : "\(theme.name) card, \(impressions.count) of \(Stamp.perCard) stamps")
    }

    private var fold: some Gesture {
        DragGesture(minimumDistance: 6)
            .onChanged { value in
                if !held {
                    held = true
                    let size = StampCard.size
                    corner = CGPoint(x: value.startLocation.x < size.width / 2 ? 0 : size.width,
                                     y: value.startLocation.y < size.height / 2 ? 0 : size.height)
                }
                let centre = CGPoint(x: StampCard.size.width / 2, y: StampCard.size.height / 2)
                let length = hypot(centre.x - corner.x, centre.y - corner.y)
                let inward = (value.translation.width * (centre.x - corner.x) + value.translation.height * (centre.y - corner.y)) / length
                curl = max(0, min(90, inward))
            }
            .onEnded { _ in
                let folded = curl > 30
                withAnimation(.spring(duration: 0.55, bounce: 0.4)) {
                    curl = 0
                    held = false
                }
                guard folded else { return }
                let key = "\(Int(corner.x))-\(Int(corner.y))"
                pulls[key, default: 0] += 1
                if pulls.count == 4 || pulls[key, default: 0] >= 3 {
                    pulls = [:]
                    Haptics.success()
                    withAnimation(.easeInOut(duration: 0.5)) { flipped = true }
                }
            }
    }
}
