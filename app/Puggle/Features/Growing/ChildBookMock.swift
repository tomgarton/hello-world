import CoreData
import SwiftUI

/// A mock-up, not a feature: one book per child that holds the firsts, the stamp cards and the stickers,
/// in place of the milestones list, the stickers grid and the stamp book (30 November 2026).
/// Shown only with "-debugBook Bea" (a child's name); "-debugBookPage 1" opens a later chapter.
/// It reads the real entries and changes nothing.
struct ChildBookMock: View {
    @EnvironmentObject private var store: FamilyStore
    @ObservedObject var child: Child
    @State private var chapter = Chapter(rawValue: UserDefaults.standard.integer(forKey: "debugBookPage")) ?? .firsts

    enum Chapter: Int, CaseIterable, Identifiable {
        case firsts, cards, stickers
        var id: Int { rawValue }
        var title: String {
            switch self {
            case .firsts: "Firsts"
            case .cards: "Stamp cards"
            case .stickers: "Stickers"
            }
        }
    }

    /// A chapter appears once there is something to put in it, so a baby's book has no empty stamp cards.
    private var chapters: [Chapter] {
        Chapter.allCases.filter { $0 != .cards || !store.stampCards(for: child).isEmpty }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack(spacing: 14) {
                    ChildAvatar(child: child, size: 56)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(child.displayName)'s book").displayFont(34)
                        Text(summary).font(.subheadline).foregroundStyle(Palette.muted)
                    }
                }
                .padding(.top, 8)
                HStack(spacing: 8) {
                    ForEach(chapters) { item in
                        Button { chapter = item } label: {
                            Text(item.title)
                                .font(.subheadline.weight(.semibold))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 9)
                                .foregroundStyle(item == chapter ? Palette.fixedInk : Palette.ink)
                                .background(item == chapter ? Palette.wattle : Palette.paper, in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
                switch chapters.contains(chapter) ? chapter : .firsts {
                case .firsts: firsts
                case .cards: cards
                case .stickers: stickers
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Palette.sand.ignoresSafeArea())
        .foregroundStyle(Palette.ink)
    }

    private var summary: String {
        let firsts = store.milestones(for: child).count
        let all = store.earnedStickers(for: child).count
        return "\(firsts) firsts, \(all) stickers"
    }

    /// Each first is written in the book with its sticker stuck beside it.
    private var firsts: some View {
        let events = store.milestones(for: child).reversed()
        let style = StickerStyle(shape: "shape-blossom", foil: .sunset, emblem: "icon-milestone")
        return VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(events.enumerated()), id: \.offset) { index, event in
                HStack(spacing: 16) {
                    StickerView(style: style, size: 72)
                        .rotationEffect(.degrees(index.isMultiple(of: 2) ? -7 : 6))
                    VStack(alignment: .leading, spacing: 3) {
                        Text(event.detail ?? "A first").font(.title3.weight(.semibold))
                        if let at = event.startedAt {
                            Text(at.formatted(.dateTime.day().month(.wide).year()))
                                .font(.subheadline)
                                .foregroundStyle(Palette.muted)
                            let age = child.ageText(at: at)
                            if !age.isEmpty {
                                Text("At \(age)").font(.subheadline).foregroundStyle(Palette.muted)
                            }
                        }
                    }
                    Spacer(minLength: 0)
                }
                .padding(.vertical, 14)
                if index < events.count - 1 { SquiggleLabel() }
            }
            Text("Add a first")
                .font(.body.weight(.semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Palette.field, in: Capsule())
                .padding(.top, 14)
        }
        .padding(18)
        .background(Palette.paper, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
    }

    /// The card being filled at the front; the finished ones kept behind it.
    private var cards: some View {
        let all = store.stampCards(for: child)
        let current = all.last.flatMap { $0.count < Stamp.perCard ? $0 : nil }
        let finished = Array(all.enumerated()).filter { $0.element.count == Stamp.perCard }
        return VStack(alignment: .leading, spacing: 12) {
            CardCanvas {
                StampCardFace(theme: .forCard(current == nil ? all.count : all.count - 1), impressions: current ?? [],
                              sticker: .card(current == nil ? all.count : all.count - 1))
            }
            .shadow(color: .black.opacity(0.18), radius: 5, y: 3)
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
        }
    }

    /// Everything else earned. The firsts keep their stickers on their own pages.
    private var stickers: some View {
        let others = store.earnedStickers(for: child).filter { $0.style.emblem != "icon-milestone" }
        return VStack(alignment: .leading, spacing: 12) {
            if others.isEmpty {
                Text("Stickers appear as \(child.displayName) earns them: a first food, a full card.")
                    .foregroundStyle(Palette.muted)
            } else {
                EarnedStickersGrid(stickers: others)
            }
            Text("A sticker is never taken away.").font(.footnote).foregroundStyle(Palette.muted)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.paper, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
    }
}

/// Puts the mock-up over the app when it is asked for at launch.
struct ChildBookMockHook: ViewModifier {
    @FetchRequest(sortDescriptors: []) private var children: FetchedResults<Child>
    private let name = UserDefaults.standard.string(forKey: "debugBook")

    func body(content: Content) -> some View {
        content.overlay {
            if let name, let child = children.first(where: { $0.displayName == name }) {
                let style = UserDefaults.standard.string(forKey: "debugBookStyle")
                if style == "stamps" {
                    StampSheetMock()
                } else if style == "notebook" {
                    NotebookMock(child: child)
                } else if style == "medallions" {
                    MedallionSheetMock()
                } else if style == "medallion" {
                    MedallionWelcomeMock(child: child)
                } else if style == "covers" {
                    BookCoverGallery(child: child)
                } else if style == "crayoncompare" {
                    CrayonCompareMock()
                } else if style == "crayon2" || style == "crayon3" || style == "crayon4" || style == "crayon5" || style == "passport" {
                    CrayonBookMock2(child: child)
                } else if UserDefaults.standard.string(forKey: "debugBookStyle") == "crayon" {
                    CrayonBookMock(child: child)
                } else {
                    ChildBookMock(child: child)
                }
            }
        }
    }
}
