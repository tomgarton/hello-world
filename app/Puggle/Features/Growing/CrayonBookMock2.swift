import CoreData
import SwiftUI

/// A mock-up, not a feature: the second crayon book, built to docs/book-material-rules.md (30 November 2026).
/// Everything is paper, crayon, sticker or tape: a taped spine, one first to a page, drawings made by hand
/// (lopsided, overshooting, coloured outside the lines), a line that is redrawn three ways and looped, a sticker
/// that is pressed down, and a page that turns. The first crayon book (CrayonBookMock) is kept.
/// Shown with "-debugBook Ollie -debugBookStyle crayon2"; "-debugBookPage 0" is the cover, 1 and up are the firsts
/// in order; "-debugBookTurn 1" turns to the next page once the drawing is done.
struct CrayonBookMock2: View {
    @EnvironmentObject private var store: FamilyStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ObservedObject var child: Child
    /// The page showing: 0 is the cover, 1 and up are the firsts. It starts at "-debugBookPage".
    @State private var page = UserDefaults.standard.integer(forKey: "debugBookPage")
    private let turns = UserDefaults.standard.string(forKey: "debugBookTurn") == "1"
    /// The third version: Puggle herself in the drawings, bill and all, in the more accurate wax crayon.
    private let third: Bool
    /// The fourth version: the page around the drawing (CrayonBookMock4).
    private let fourth: Bool
    /// The fifth version: the older layout again, with a sticker per first and a rubber stamp with more to it.
    private let fifth: Bool
    /// The passport: only stamps on a page (PassportPage).
    private let passport: Bool
    /// True where the book is given its style, on the Milestones page: there a parent turns the pages
    /// themselves. The mock-ups, which read the style from a launch setting, stay on the page they were given.
    private let browses: Bool
    @State private var turn: Double = 0

    /// How far a page is turned under a finger: 0 to 1 turns this page over to show the next; 0 to -1 brings
    /// the page before back over this one.
    @State private var drag: Double = 0
    /// How pages turn, for comparing (Tom, 4 December 2026: "Let's compare both"): "flip", the flat sheet
    /// swinging on its spine; "fold", the paper folded over along a line that follows the finger, the way
    /// the web's page-flip books do it; "curl", Apple's own page curl. Set with "-debugPageTurn". Tom chose the fold (4 December 2026: "Our fold
    /// looks better"); the other two are kept.
    private let turnStyle = UserDefaults.standard.string(forKey: "debugPageTurn") ?? "fold"
    /// For the fold: how far the finger has moved up or down, and whether it took hold of the top corner.
    @State private var lift: Double = 0
    @State private var fromTop = false
    /// True while a let-go page finishes its turn, so a second finger cannot catch it halfway.
    @State private var settling = false

    /// Finishes a turn that a finger began: all the way over, or back to where it lay.
    private func settle(turn: Bool) {
        let forward = drag > 0
        settling = true
        if turn { Haptics.tap() }
        withAnimation(reduceMotion ? nil : .easeOut(duration: turnStyle == "fold" ? 0.42 : 0.28)) {
            drag = turn ? (forward ? 1 : -1) : 0
            lift = 0
        } completion: {
            var plain = Transaction()
            plain.disablesAnimations = true
            withTransaction(plain) {
                if turn {
                    if passport { let firsts = store.milestones(for: child), foods = store.foodsTried(for: child); go(to: place(firsts, foods) + (forward ? 1 : -1), firsts, foods) }
                    else { page = forward ? page + 1 : (backTo ?? page - 1) }
                }
                drag = 0
                backTo = nil
                settling = false
            }
        }
    }

    /// Set while the cover is being brought back over whichever page is open, so the turn back lands on
    /// the cover and not on the page before.
    @State private var backTo: Int? = nil
    /// Counts up each time the menu outside asks for the book to be shut.
    var shut = 0

    /// The inner edge of the pages already turned: all of each page but this strip is off the screen to the
    /// left. One more edge shows below for each page turned, up to three, as the stack on the right shows.
    @ViewBuilder private func turnedPages(_ count: Int) -> some View {
        if count > 0 {
            ZStack {
                ForEach((0..<min(count, 3)).reversed(), id: \.self) { layer in
                    Rectangle().fill(Palette.scrap)
                        .overlay(alignment: .bottom) { Rectangle().fill(.black.opacity(0.12)).frame(height: 1) }
                        .overlay(alignment: .top) { Rectangle().fill(.black.opacity(0.08)).frame(height: 1) }
                        .offset(y: CGFloat(layer) * 2.2)
                }
                Image(uiImage: Grain.image).resizable(resizingMode: .tile)
                    .foregroundStyle(Color(light: 0x5A4320, dark: 0xFFFFFF)).opacity(0.07)
                // The turned page curves down into the fold, as the page on the right does.
                LinearGradient(stops: [.init(color: .clear, location: 0.55),
                                       .init(color: .white.opacity(0.10), location: 0.72),
                                       .init(color: .black.opacity(0.14), location: 0.90),
                                       .init(color: .black.opacity(0.34), location: 1)],
                               startPoint: .leading, endPoint: .trailing)
            }
            .shadow(color: .black.opacity(0.18), radius: 7, y: 5)
            .accessibilityHidden(true)
            .transition(.opacity)
        }
    }

    /// One page of the scrapbook: 0 is its cover.
    @ViewBuilder private func scrapPage(_ number: Int, _ pages: [BookPage]) -> some View {
        if number == 0 || pages.isEmpty {
            cover
        } else {
            switch pages[min(number, pages.count) - 1] {
            case .first(let event):
                sheet(event, number: number, of: pages.count, startAfter: 0.5)
            case .birthday(let birthday):
                stacked(MonthBirthdayPage(child: child, birthday: birthday, number: number, of: pages.count,
                                          onRemove: { withAnimation(.easeInOut(duration: 0.25)) { page = max(0, page - 1); removed += 1 } })
                    .background(paper))
            }
        }
    }

    /// The buttons turn a page the same way a finger does.
    private func leaf(forward: Bool) {
        guard !settling else { return }
        drag = forward ? 0.02 : -0.02
        settle(turn: true)
    }

    /// In the passport, how far the cover is pulled back over the page of stamps, 0 to 1. The cover belongs
    /// to the view outside, which is told through these two.
    @State private var coverPull: Double = 0
    var onCoverPull: ((Double) -> Void)? = nil
    /// True when the cover was let go far enough over to shut.
    var onCoverLetGo: ((Bool) -> Void)? = nil

    /// Counts pages torn out, so the book is read again without them.
    @State private var removed = 0

    /// A page of the scrapbook: a milestone a parent logged, or one the book added itself.
    enum BookPage {
        case first(Event)
        case birthday(MonthBirthday)
        var date: Date {
            switch self {
            case .first(let event): return event.startedAt ?? .distantPast
            case .birthday(let birthday): return birthday.date
            }
        }
    }

    private func bookPages(_ firsts: [Event]) -> [BookPage] {
        _ = removed
        let added = MonthBirthday.pages(for: child).map(BookPage.birthday)
        return (firsts.map(BookPage.first) + added).sorted { $0.date < $1.date }
    }

    /// `style` is one of the mock-ups' names ("passport", "crayon5" and so on). Nil reads "-debugBookStyle".
    init(child: Child, style: String? = nil, shut: Int = 0, onCoverPull: ((Double) -> Void)? = nil, onCoverLetGo: ((Bool) -> Void)? = nil) {
        self.child = child
        self.onCoverPull = onCoverPull
        self.shut = shut
        self.onCoverLetGo = onCoverLetGo
        let name = style ?? UserDefaults.standard.string(forKey: "debugBookStyle") ?? ""
        third = ["crayon3", "crayon4", "crayon5", "passport"].contains(name)
        fourth = name == "crayon4"
        fifth = ["crayon5", "passport"].contains(name)
        passport = name == "passport"
        browses = style != nil
    }
    /// In the passport, the first whose drawn page is open (counted from 1). Nil shows the page of stamps.
    @State private var opened: Int? = { let n = UserDefaults.standard.integer(forKey: "debugBookOpen"); return n > 0 ? n : nil }()
    /// Which page of stamps shows while no first is open. A page holds six stamps; fifteen on one page could
    /// not be read or tapped (review, 4 December 2026; Tom: "More pages").
    /// It starts at "-debugStampPage".
    @State private var stampPage = UserDefaults.standard.integer(forKey: "debugStampPage")
    static let stampsToAPage = 6

    private func passportEntries(_ firsts: [Event]) -> [PassportPage.Entry] {
        var entries = firsts.compactMap { event in
            event.startedAt.map { PassportPage.Entry(title: event.detail ?? "A first", date: $0, age: child.ageText(at: $0)) }
        }
        if UserDefaults.standard.string(forKey: "debugBookFull") == "1", let last = entries.last {
            // Made up, to show a page with more on it.
            for (offset, title) in ["First tooth", "First bath", "Slept all night"].enumerated() {
                let date = Calendar.current.date(byAdding: .day, value: 9 * (offset + 1), to: last.date) ?? last.date
                entries.append(PassportPage.Entry(title: title, date: date, age: child.ageText(at: date)))
            }
        }
        return entries
    }

    /// The pages of firsts, before any of foods. There is always one, though it may be empty.
    private func firstPages(_ firsts: [Event]) -> Int {
        max(1, (passportEntries(firsts).count + Self.stampsToAPage - 1) / Self.stampsToAPage)
    }

    /// Every page of stamps: the firsts, then the foods.
    private func stampPages(_ firsts: [Event], _ foods: [TriedFood]) -> Int {
        firstPages(firsts) + PassportFoodsPage.pages(foods.count)
    }

    /// The food whose stamp was tapped.
    @State private var openedFood: TriedFood?

    /// Where the passport lies open, counted through the pages of stamps and then each first's own page.
    private func place(_ firsts: [Event], _ foods: [TriedFood]) -> Int {
        let stamps = stampPages(firsts, foods)
        if let opened { return stamps - 1 + min(opened, firsts.count) }
        return min(stampPage, stamps - 1)
    }

    private func go(to place: Int, _ firsts: [Event], _ foods: [TriedFood]) {
        let stamps = stampPages(firsts, foods)
        if place < stamps {
            stampPage = max(0, place)
            opened = nil
        } else {
            opened = min(place - stamps + 1, max(firsts.count, 1))
        }
    }

    /// When the page turns. The fourth book waits for its own drawing and sticker; the earlier ones keep their fixed time.
    private var turnAfter: Double {
        let firsts = store.milestones(for: child)
        guard fourth || fifth, page > 0, !firsts.isEmpty else { return 6.4 }
        let title = firsts[min(page, firsts.count) - 1].detail ?? "A first"
        return 0.5 + HandSketchView.seconds(for: title, seed: Self.seed(title), puggle: true) + 0.25 + 0.36 + 1.3
    }

    private static func seed(_ title: String) -> UInt64 {
        title.unicodeScalars.reduce(UInt64(1469598103934665603)) { ($0 ^ UInt64($1.value)) &* 1099511628211 }
    }

    var body: some View {
        let firsts = store.milestones(for: child)
        let foods = passport ? store.foodsTried(for: child) : []
        ZStack {
            // The passport being read lies on its own back board, drawn by the view outside.
            if !(passport && browses) { Palette.sand.ignoresSafeArea() }
            Group {
                // A passport with no firsts yet has its page of stamps too, empty, and shuts the same way. It used
                // to open on to the scrapbook's cover, which no drag would close (review, 4 December 2026).
                if passport {
                    // The page of stamps, then a drawn page for each first. A finger turns them as in the
                    // scrapbook, and pulling the page of stamps to the right brings the cover back over it
                    // (Tom, 4 December 2026: "Yes, both").
                    let at = place(firsts, foods)
                    let stamps = stampPages(firsts, foods)
                    let last = stamps - 1 + firsts.count
                    // Only pages the book has. A jump to the page of stamps while a page was still turning
                    // back once asked for the page before the first and closed the app (review, 4 December 2026).
                    let showing: [Int] = (drag > 0 ? [at + 1, at] : drag < 0 ? [at, at - 1] : [at]).filter { (0...last).contains($0) }
                    ZStack {
                        ForEach(showing, id: \.self) { number in
                            let turning = number != showing.first
                            Group {
                                if number >= firstPages(firsts), number < stamps {
                                    foodsSheet(foods, page: number - firstPages(firsts), number: number + 1)
                                } else if number < stamps {
                                    passportSheet(firsts, page: number)
                                } else {
                                    sheet(firsts[min(number - stamps + 1, firsts.count) - 1], number: number - stamps + 1, of: firsts.count, startAfter: 0.7)
                                }
                            }
                            .modifier(PageFold(turn: turnStyle == "fold" && turning ? (drag > 0 ? drag : 1 + drag) : 0, lift: turning ? lift : 0, top: fromTop, back: blankSheet))
                            .modifier(PageFlip(turn: turnStyle != "fold" && turning ? (drag > 0 ? drag : 1 + drag) : 0, back: blankSheet))
                            .zIndex(turning ? 1 : 0)
                            .transition(.asymmetric(insertion: number < stamps ? .opacity : .scale(scale: 0.35).combined(with: .opacity), removal: .opacity))
                        }
                    }
                    .contentShape(Rectangle())
                    .simultaneousGesture(DragGesture(minimumDistance: 12)
                        .onChanged { value in
                            guard !settling else { return }
                            let pull = -value.translation.width / 300
                            var cover = 0.0
                            if pull > 0 {
                                drag = at < last ? min(1, pull) : 0
                                fromTop = value.startLocation.y < 280
                                lift = value.translation.height
                            } else if at > 0 {
                                drag = max(-1, pull)
                                fromTop = value.startLocation.y < 280
                                lift = value.translation.height
                            } else {
                                drag = 0
                                cover = min(1, -pull)
                            }
                            if cover != coverPull { coverPull = cover; onCoverPull?(cover) }
                        }
                        .onEnded { value in
                            let flung = -value.predictedEndTranslation.width / 300
                            if coverPull > 0 {
                                onCoverLetGo?(coverPull > 0.35 || flung < -0.9)
                                coverPull = 0
                                return
                            }
                            guard !settling, drag != 0 else { return }
                            settle(turn: abs(drag) > 0.35 || abs(flung) > 0.9)
                        })
                    // Dragging is not something VoiceOver or Switch Control can do, so the pages also turn by a
                    // three-finger swipe and by two named actions (review, 4 December 2026).
                    .accessibilityElement(children: .contain)
                    .accessibilityScrollAction { edge in
                        if edge == .trailing, at < last { leaf(forward: true) }
                        if edge == .leading, at > 0 { leaf(forward: false) }
                    }
                    .accessibilityAction(named: "Next page") { if at < last { leaf(forward: true) } }
                    .accessibilityAction(named: "Page before") { if at > 0 { leaf(forward: false) } }
                    .overlay(alignment: .topLeading) {
                        if opened != nil {
                            Button {
                                // A page still turning finishes first, so the jump cannot land halfway through it.
                                guard !settling else { return }
                                drag = 0
                                lift = 0
                                // Back to the page of stamps that holds this first.
                                stampPage = max(0, (opened ?? 1) - 1) / Self.stampsToAPage
                                withAnimation(.easeInOut(duration: 0.3)) { opened = nil }
                            } label: {
                                Label("All firsts", systemImage: "chevron.left").font(.subheadline.weight(.semibold))
                                    .padding(.horizontal, 14).padding(.vertical, 9)
                                    .background(Palette.paper, in: Capsule())
                            }
                            .buttonStyle(.plain)
                            .offset(x: 4, y: -52)
                        }
                    }
                } else if browses, !passport, turnStyle == "curl" {
                    // Apple's page curl. Its pages live in views of their own, so each is handed what it needs.
                    let pages = bookPages(firsts)
                    CurlPages(page: $page, count: pages.count + 1) { number in
                        AnyView(scrapPage(number, pages).padding(12).foregroundStyle(Palette.ink).environmentObject(store)
                            .environment(\.managedObjectContext, child.managedObjectContext ?? store.context))
                    }
                    .padding(-12)
                    .onChange(of: shut) { if page > 0 { page = 0 } }
                } else if browses, !passport {
                    // The scrapbook a parent reads: the milestones, and the pages the book added, by date.
                    let pages = bookPages(firsts)
                    // The page showing, and while one is being turned, the page it uncovers. Each keeps its
                    // place by its number, so a page that was underneath is not drawn afresh when it lands.
                    let showing: [Int] = drag > 0 ? [page + 1, page] : drag < 0 ? [page, backTo ?? page - 1] : [page]
                    ZStack {
                        ForEach(showing, id: \.self) { number in
                            let turning = number != showing.first
                            let turn = turning ? (drag > 0 ? drag : 1 + drag) : 0
                            Group {
                                // The cover is a board and swings; in the fold trial the paper pages fold.
                                if turnStyle == "fold", number > 0 {
                                    scrapPage(number, pages).modifier(PageFold(turn: turn, lift: turning ? lift : 0, top: fromTop, back: blankSheet))
                                } else {
                                    scrapPage(number, pages).modifier(PageFlip(turn: turn, back: blankSheet))
                                }
                            }
                            .zIndex(turning ? 1 : 0)
                        }
                    }
                    // A finger on the page turns it (Tom, 3 December 2026: "drag the cover and pages to turn
                    // them without having to use buttons"): to the left for the next, to the right to go back.
                    .contentShape(Rectangle())
                    // The scrapbook opens as the passport does: a tap on its cover turns it.
                    .onTapGesture { if page == 0, !pages.isEmpty { leaf(forward: true) } }
                    .accessibilityElement(children: .contain)
                    .accessibilityAction(named: "Open the book") { if page == 0, !pages.isEmpty { leaf(forward: true) } }
                    .onChange(of: shut) {
                        guard page > 0, !settling else { return }
                        backTo = 0
                        leaf(forward: false)
                    }
                    .gesture(DragGesture(minimumDistance: 12)
                        .onChanged { value in
                            guard !settling else { return }
                            let pull = -value.translation.width / 300
                            drag = pull > 0 ? (page < pages.count ? min(1, pull) : 0) : (page > 0 ? max(-1, pull) : 0)
                            fromTop = value.startLocation.y < 280
                            lift = value.translation.height
                        }
                        .onEnded { value in
                            guard !settling, drag != 0 else { return }
                            let flung = -value.predictedEndTranslation.width / 300
                            settle(turn: abs(drag) > 0.35 || abs(flung) > 0.9)
                        })
                } else if page == 0 || firsts.isEmpty {
                    cover
                } else {
                    let index = min(page, firsts.count) - 1
                    ZStack {
                        if turns, index + 1 < firsts.count {
                            sheet(firsts[index + 1], number: index + 2, of: firsts.count, startAfter: turnAfter + 0.6)
                        }
                        sheet(firsts[index], number: index + 1, of: firsts.count, startAfter: 0.5)
                            .modifier(PageFlip(turn: turn, back: blankSheet))
                    }
                    .id(page)
                    .transition(.opacity)
                }
            }
            // Where the book is being read, the pages already turned lie to the left of the fold (Tom,
            // 4 December 2026: "should the flipped over page completely vanish?" then "The strip on the left").
            .background(alignment: .leading) {
                if browses { turnedPages(passport ? place(firsts, foods) : page).frame(width: 80).offset(x: -80) }
            }
            .padding(.leading, browses ? 26 : 12)
            .padding(.trailing, browses ? 16 : 18)
            .padding(.top, 66)
            .padding(.bottom, browses && !passport && !bookPages(firsts).isEmpty ? 64 : 34)
            // Turning the pages, where a parent is reading the book and not a mock-up.
            if browses, !passport, !bookPages(firsts).isEmpty, page == 0, drag == 0 {
                // On its cover the scrapbook says what the passport's cover says, in place of the arrows.
                Text("Tap or drag to open").font(.footnote).foregroundStyle(Palette.muted).dynamicTypeSize(...DynamicTypeSize.xxLarge)
                    .frame(maxHeight: .infinity, alignment: .bottom).padding(.bottom, 22)
            } else if browses, !passport, !bookPages(firsts).isEmpty {
                let firsts = bookPages(firsts)
                HStack(spacing: 6) {
                    Button { leaf(forward: false) } label: {
                        Image(systemName: "chevron.left").frame(width: 44, height: 44)
                    }
                    .disabled(page == 0)
                    .accessibilityLabel("Page before")
                    Text(page == 0 ? "Cover" : "\(min(page, firsts.count)) of \(firsts.count)")
                        .font(.subheadline.weight(.semibold)).monospacedDigit().frame(minWidth: 70)
                    Button { leaf(forward: true) } label: {
                        Image(systemName: "chevron.right").frame(width: 44, height: 44)
                    }
                    .disabled(page >= firsts.count)
                    .accessibilityLabel("Next page")
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 6)
                .background(Palette.paper, in: Capsule())
                .frame(maxHeight: .infinity, alignment: .bottom)
                .padding(.bottom, 8)
            }
        }
        .foregroundStyle(Palette.ink)
        .sheet(item: $openedFood) { food in
            NavigationStack {
                FoodView(child: child, id: food.id, opensEntries: false)
                    .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { openedFood = nil } } }
            }
            .environmentObject(store)
        }
        .task {
            // For a film of the passport: the second stamp is tapped for you.
            if passport, turns {
                try? await Task.sleep(for: .seconds(2.5))
                withAnimation(reduceMotion ? nil : .spring(duration: 0.45)) { opened = 2 }
                return
            }
            guard turns, !reduceMotion else { return }
            try? await Task.sleep(for: .seconds(turnAfter))
            withAnimation(.easeInOut(duration: 1.0)) { turn = 1 }
        }
    }

    // MARK: Paper

    private var paper: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Palette.scrap)
            Image(uiImage: Grain.image).resizable(resizingMode: .tile)
                .foregroundStyle(Color(light: 0x5A4320, dark: 0xFFFFFF)).opacity(0.07)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            // The page dips towards the spine.
            LinearGradient(colors: [.black.opacity(0.13), .black.opacity(0)], startPoint: .leading, endPoint: .trailing)
                .frame(width: 46)
                .frame(maxWidth: .infinity, alignment: .leading)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(.black.opacity(0.08), lineWidth: 1)
        }
        // The grain is a picture with nothing to say.
        .accessibilityHidden(true)
    }

    private var blankSheet: some View {
        paper.overlay(alignment: .leading) { spine }
    }

    /// The tape down the spine, in the child's colour, torn at both ends.
    @ViewBuilder private var spine: some View {
        if passport { stitching } else { tapeSpine }
    }

    /// The passport's middle: no tape. The page curves down into a sewn fold, with the binding thread
    /// showing along it (Tom, 4 December 2026: "the actual book middle crease needs to change now for the
    /// passport style").
    private var stitching: some View {
        ZStack(alignment: .leading) {
            // The valley of the fold: deepest at the very edge, then the paper bowing up into the light.
            LinearGradient(stops: [.init(color: .black.opacity(0.38), location: 0),
                                   .init(color: .black.opacity(0.14), location: 0.28),
                                   .init(color: .white.opacity(0.10), location: 0.62),
                                   .init(color: .clear, location: 1)],
                           startPoint: .leading, endPoint: .trailing)
            // The thread: long stitches, each lit along one side.
            GeometryReader { area in
                let stitch = Path { path in
                    path.move(to: CGPoint(x: 4.5, y: 14))
                    path.addLine(to: CGPoint(x: 4.5, y: area.size.height - 14))
                }
                stitch.stroke(.black.opacity(0.35), style: StrokeStyle(lineWidth: 2.2, lineCap: .round, dash: [15, 9])).offset(x: 0.8, y: 0.8)
                stitch.stroke(Color(hex: 0xD9B45A), style: StrokeStyle(lineWidth: 1.7, lineCap: .round, dash: [15, 9]))
                stitch.stroke(.white.opacity(0.45), style: StrokeStyle(lineWidth: 0.6, lineCap: .round, dash: [15, 9])).offset(x: -0.4)
            }
        }
        .frame(width: 34)
        .clipShape(UnevenRoundedRectangle(topLeadingRadius: 10, bottomLeadingRadius: 10, style: .continuous))
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var tapeSpine: some View {
        ZStack {
            TornStrip().fill(Palette.childColour(child.colourIndex))
            TornStrip().fill(LinearGradient(colors: [.white.opacity(0.28), .white.opacity(0), .black.opacity(0.08)],
                                           startPoint: .leading, endPoint: .trailing))
            Image(uiImage: Grain.image).resizable(resizingMode: .tile)
                .foregroundStyle(.black).opacity(0.08).clipShape(TornStrip())
        }
        .frame(width: 30)
        .padding(.vertical, -7)
        .offset(x: -9)
        .shadow(color: .black.opacity(0.18), radius: 1.5, x: 1, y: 1)
        .accessibilityHidden(true)
    }

    /// The pages underneath, showing at the bottom and the outer edge.
    private func stacked<Content: View>(_ content: Content) -> some View {
        ZStack {
            ForEach([3, 2, 1], id: \.self) { layer in
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Palette.scrap)
                    .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(.black.opacity(0.10), lineWidth: 1))
                    .offset(x: CGFloat(layer) * 2.2, y: CGFloat(layer) * 2.2)
            }
            content
        }
        .shadow(color: .black.opacity(0.18), radius: 7, y: 5)
    }

    // MARK: A page

    @ViewBuilder private func sheet(_ event: Event, number: Int, of count: Int, startAfter: Double) -> some View {
        if fourth {
            sheet4(event, number: number, of: count, startAfter: startAfter)
        } else {
            sheet3(event, number: number, of: count, startAfter: startAfter)
        }
    }

    /// The fourth page: drawing, stamped title on a taped label, then the date stamp and the sticker side by side.
    private func sheet4(_ event: Event, number: Int, of count: Int, startAfter: Double) -> some View {
        let title = event.detail ?? "A first"
        let seed = Self.seed(title)
        let even = number.isMultiple(of: 2)
        let tilt: Double = even ? 1.6 : -1.8
        let drawing = HandSketchView.seconds(for: title, seed: seed, puggle: true)
        let sticker = PressedSticker(style: .forFirst(title), size: 122, tilt: even ? -10 : 11, at: startAfter + drawing + 0.25)
        let when = VStack(alignment: .leading, spacing: 10) {
            if let at = event.startedAt {
                DateStamp(date: at, tilt: even ? 3 : -4)
                let age = child.ageText(at: at)
                if !age.isEmpty {
                    Text("At \(age)").font(.subheadline).foregroundStyle(Palette.muted).padding(.leading, 6)
                }
            }
        }
        return stacked(
            ZStack {
                paper
                VStack(spacing: 0) {
                    Spacer(minLength: 0)
                    HandSketchView(title: title, seed: seed, startAfter: startAfter, puggle: true, wax: true)
                        .aspectRatio(160 / 120, contentMode: .fit)
                        .rotationEffect(.degrees(-tilt))
                        .padding(.horizontal, 2)
                    StampedWords(text: title, size: 30, seed: seed)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .background {
                            Rectangle().fill(Color(light: 0xFFFDF6, dark: 0x3A322B))
                                .shadow(color: .black.opacity(0.16), radius: 1.5, y: 1)
                        }
                        .overlay(alignment: .topLeading) { tape.rotationEffect(.degrees(-38)).offset(x: -14, y: -6) }
                        .overlay(alignment: .bottomTrailing) { tape.rotationEffect(.degrees(-32)).offset(x: 14, y: 6) }
                        .rotationEffect(.degrees(tilt))
                        .padding(.top, 22)
                    HStack(alignment: .center, spacing: 10) {
                        if even { sticker; Spacer(minLength: 0); when } else { when; Spacer(minLength: 0); sticker }
                    }
                    .padding(.horizontal, 6)
                    .padding(.top, 30)
                    Spacer(minLength: 0)
                    Text("\(number) of \(count)").font(.footnote).monospacedDigit().foregroundStyle(Palette.muted)
                }
                .padding(.leading, 34)
                .padding(.trailing, 16)
                .padding(.vertical, 20)
            }
            .overlay(alignment: .leading) { spine }
        )
    }

    private func sheet3(_ event: Event, number: Int, of count: Int, startAfter: Double) -> some View {
        let title = event.detail ?? "A first"
        let seed = title.unicodeScalars.reduce(UInt64(1469598103934665603)) { ($0 ^ UInt64($1.value)) &* 1099511628211 }
        let tilt: Double = number.isMultiple(of: 2) ? 1.6 : -1.8
        let drawing = HandSketchView.seconds(for: title, seed: seed, puggle: third)
        // Ways to use the space left under the stamp (Tom, 30 November 2026), each kept: "-debugBookSpace big" draws
        // the picture larger, "spread" shares the space out between the three things, "low" stamps larger and lower.
        // "even" is the one Tom chose (3 December 2026) and is what the page uses; "-debugBookSpace centre" is the page before it.
        // "even" (Tom, 3 December 2026: evenly spaced, a clear order, four things no longer competing): the drawing is
        // largest, then the label, then the stamp; all three sit on the centre line with equal gaps, and the sticker is
        // smaller and tucked into the drawing's corner.
        let space = fifth ? (UserDefaults.standard.string(forKey: "debugBookSpace") ?? "even") : ""
        return stacked(
            ZStack {
                paper
                VStack(spacing: 0) {
                    Spacer(minLength: 0)
                    HandSketchView(title: title, seed: seed, startAfter: startAfter, puggle: third, wax: third)
                        .aspectRatio(160 / 120, contentMode: .fit)
                        .rotationEffect(.degrees(-tilt))
                        .padding(.horizontal, 6)
                        .scaleEffect(space == "big" ? 1.2 : (space == "even" ? 1.1 : 1))
                        .padding(.vertical, space == "big" ? 26 : (space == "even" ? 12 : 0))
                        .overlay(alignment: number.isMultiple(of: 2) ? .bottomLeading : .bottomTrailing) {
                            // In the passport a first has one mark, its stamp; the foil stickers stay in their own chapter.
                            if !passport {
                            PressedSticker(style: fifth ? .forFirst(title) : StickerStyle(shape: "shape-blossom", foil: .sunset, emblem: "icon-milestone"),
                                           size: space == "even" ? 78 : 104, tilt: number.isMultiple(of: 2) ? -11 : 12, at: startAfter + drawing + 0.25)
                                .offset(x: number.isMultiple(of: 2) ? -2 : 6, y: space == "even" ? 14 : 30)
                            }
                        }
                    if space == "spread" { Spacer(minLength: 0) }
                    if space == "even" { Spacer(minLength: 16) }
                    // A paper label, taped on.
                    Text(title).displayFont(30)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 22)
                        .padding(.vertical, 10)
                        .background {
                            Rectangle().fill(Color(light: 0xFFFDF6, dark: 0x3A322B))
                                .shadow(color: .black.opacity(0.16), radius: 1.5, y: 1)
                        }
                        .overlay(alignment: .topLeading) { tape.rotationEffect(.degrees(-38)).offset(x: -14, y: -6) }
                        .overlay(alignment: .bottomTrailing) { tape.rotationEffect(.degrees(-32)).offset(x: 14, y: 6) }
                        .rotationEffect(.degrees(tilt))
                        .padding(.top, space == "even" ? 0 : 54)
                    if space == "spread" || space == "low" { Spacer(minLength: 0) }
                    if space == "even" { Spacer(minLength: 16) }
                    if fifth, let at = event.startedAt {
                        // Stamped under the label, towards the side the sticker is not on.
                        StampedDate(title: title, date: at, age: child.ageText(at: at), tilt: space == "even" ? (number.isMultiple(of: 2) ? -3 : 3) : (number.isMultiple(of: 2) ? -6 : 5),
                                    seed: Double(seed % 8999), shift: space == "even" ? 0 : (number.isMultiple(of: 2) ? 44 : -40))
                            .scaleEffect(space == "even" ? 0.88 : 1)
                            .scaleEffect(space == "low" ? 1.22 : 1, anchor: number.isMultiple(of: 2) ? .bottomTrailing : .bottomLeading)
                            .padding(.top, space == "low" ? 34 : (space == "even" ? 0 : 20))
                    } else if let at = event.startedAt {
                        let age = child.ageText(at: at)
                        Text(at.formatted(.dateTime.day().month(.wide).year()) + (age.isEmpty ? "" : ", at \(age)"))
                            .font(.subheadline)
                            .foregroundStyle(Palette.muted)
                            .padding(.top, 14)
                    }
                    if space == "low" { Color.clear.frame(height: 18) } else { Spacer(minLength: space == "even" ? 16 : 0) }
                    Text("\(number) of \(count)").font(.footnote).monospacedDigit().foregroundStyle(Palette.muted)
                }
                .padding(.leading, 34)
                .padding(.trailing, 16)
                .padding(.vertical, 20)
            }
            .overlay(alignment: .leading) { spine }
        )
    }

    /// One passport page: every first as a stamp, oldest at the top.
    private func passportSheet(_ firsts: [Event], page: Int = 0) -> some View {
        let entries = passportEntries(firsts)
        let from = min(page * Self.stampsToAPage, entries.count)
        let shown = Array(entries[from..<min(from + Self.stampsToAPage, entries.count)])
        return stacked(
            ZStack {
                paper
                Group {
                    if UserDefaults.standard.string(forKey: "debugPassportBack") == "lines" {
                        PassportBackdropLines()
                    } else {
                        PassportBackdrop(scene: Int(child.colourIndex) % 2, number: page + 1, mark: child.medallion, name: child.displayName, ink: child.colourIndex, gutter: 14)
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                VStack(spacing: 0) {
                    heading("\(child.displayName)'s firsts", from: shown.first?.date, to: shown.last?.date)
                    if entries.isEmpty {
                        Text("\(child.displayName) has no firsts yet. Add a milestone and it is stamped here.")
                            .font(.subheadline).foregroundStyle(Palette.muted).multilineTextAlignment(.center)
                            .padding(.horizontal, 24).frame(maxHeight: .infinity)
                    }
                    PassportPage(entries: shown) { index in
                        let whole = from + index
                        guard whole < firsts.count, !settling else { return }
                        drag = 0
                        withAnimation(reduceMotion ? nil : .spring(duration: 0.45)) { opened = whole + 1 }
                    }
                    .padding(.vertical, 8)
                    Color.clear.frame(height: 14)
                }
                .padding(.leading, 34)
                .padding(.trailing, 20)
                // Under the frame's words, not across them.
                .padding(.top, 27).padding(.bottom, 20)
            }
            .overlay(alignment: .leading) { spine }
        )
    }

    /// A passport page of foods. Its picture is the other of the two places, so it reads as a new part of the book.
    private func foodsSheet(_ newest: [TriedFood], page: Int, number: Int) -> some View {
        let foods = Array(newest.reversed())
        let from = min(page * PassportFoodsPage.toAPage, foods.count)
        let shown = Array(foods[from..<min(from + PassportFoodsPage.toAPage, foods.count)])
        return stacked(
            ZStack {
                paper
                PassportBackdrop(scene: (Int(child.colourIndex) + 1) % 2, number: number, mark: child.medallion, name: child.displayName,
                                 holds: "foods", ink: child.colourIndex, gutter: 14)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                VStack(spacing: 6) {
                    heading("\(child.displayName)'s foods", from: shown.first?.first, to: shown.last?.first)
                    PassportFoodsPage(foods: shown, from: from) { food in
                        guard !settling, drag == 0 else { return }
                        openedFood = food
                    }
                }
                .padding(.leading, 30).padding(.trailing, 16)
                .padding(.top, 27).padding(.bottom, 26)
            }
            .overlay(alignment: .leading) { spine }
        )
    }

    /// What a page of stamps holds, set small and to one side, as a passport names the place on its page.
    private func heading(_ title: String, from first: Date?, to last: Date?) -> some View {
        VStack(alignment: .trailing, spacing: 2) {
            Text(title).font(.footnote.weight(.semibold)).textCase(.uppercase).tracking(2)
            if let first, let last {
                // One month is named once, not "December 2026 to December 2026".
                let from = first.formatted(.dateTime.month(.wide).year()), to = last.formatted(.dateTime.month(.wide).year())
                Text(from == to ? from : from + " to " + to)
                    .font(.caption2).textCase(.uppercase).tracking(1.4)
            }
        }
        .foregroundStyle(Palette.muted)
        .frame(maxWidth: .infinity, alignment: .trailing)
        .padding(.trailing, 8)
    }

    private var tape: some View {
        TornStrip(horizontal: true)
            .fill(Palette.childColour(child.colourIndex).opacity(0.85))
            .frame(width: 44, height: 15)
            .shadow(color: .black.opacity(0.12), radius: 0.8, y: 0.6)
            .accessibilityHidden(true)
    }

    // MARK: Cover

    private var cover: some View {
        let theme = CardTheme.beach
        return ZStack {
            RoundedRectangle(cornerRadius: 12, style: .continuous).fill(theme.paper)
            Image(uiImage: Grain.image).resizable(resizingMode: .tile)
                .foregroundStyle(Color(light: 0x5A4320, dark: 0x1A140D)).opacity(0.14)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            VStack(spacing: 18) {
                VStack(spacing: 2) {
                    Text("\(child.displayName)'s book").displayFont(40)
                    Text("Firsts, stamps and stickers").font(.subheadline.weight(.medium)).foregroundStyle(Palette.muted)
                }
                .padding(.horizontal, 22)
                .padding(.vertical, 14)
                .background { Rectangle().fill(Color(light: 0xFFFDF6, dark: 0x3A322B)).shadow(color: .black.opacity(0.18), radius: 2, y: 1) }
                .overlay(alignment: .topLeading) { tape.rotationEffect(.degrees(-38)).offset(x: -14, y: -6) }
                .overlay(alignment: .bottomTrailing) { tape.rotationEffect(.degrees(-32)).offset(x: 14, y: 6) }
                .rotationEffect(.degrees(-2))
                CardCanvas {
                    ForEach(Array(CardBack(theme: theme).strokes.enumerated()), id: \.offset) { _, stroke in
                        CrayonStroke(path: stroke.0, colour: stroke.1, width: stroke.2 + 2, paper: theme.paper)
                    }
                }
                .padding(.vertical, 20)
                HStack(spacing: -12) {
                    StickerView(style: .card(0), size: 84).rotationEffect(.degrees(-10))
                    StickerView(style: StickerStyle(shape: "shape-blossom", foil: .sunset, emblem: "icon-milestone"), size: 78)
                        .rotationEffect(.degrees(8))
                    StickerView(style: StickerStyle(shape: "shape-soft-hexagon", foil: .gold, emblem: "icon-solids"), size: 74)
                        .rotationEffect(.degrees(-4))
                }
            }
            .padding(.leading, 26)
        }
        .overlay(alignment: .leading) { spine }
        .shadow(color: .black.opacity(0.24), radius: 8, y: 5)
    }
}

/// A strip of tape, torn across both ends.
private struct TornStrip: Shape {
    var horizontal = false

    func path(in rect: CGRect) -> Path {
        // Drawn upright, then turned for a strip that lies flat.
        let size = horizontal ? CGSize(width: rect.height, height: rect.width) : rect.size
        let teeth = 5
        var path = Path()
        path.move(to: CGPoint(x: 0, y: 4))
        for tooth in 0...teeth {
            let x = size.width * CGFloat(tooth) / CGFloat(teeth)
            path.addLine(to: CGPoint(x: x, y: tooth.isMultiple(of: 2) ? 4 : 0.5))
        }
        for tooth in (0...teeth).reversed() {
            let x = size.width * CGFloat(tooth) / CGFloat(teeth)
            path.addLine(to: CGPoint(x: x, y: size.height - (tooth.isMultiple(of: 2) ? 0.5 : 4)))
        }
        path.closeSubpath()
        guard horizontal else { return path.offsetBy(dx: rect.minX, dy: rect.minY) }
        return path.applying(CGAffineTransform(rotationAngle: -.pi / 2).concatenating(CGAffineTransform(translationX: rect.minX, y: rect.maxY)))
    }
}

/// A page turning over on its spine. Past halfway its blank back shows.
private struct PageFlip<Back: View>: ViewModifier, Animatable {
    var turn: Double
    let back: Back
    /// How much the sheet bends as it turns: 1 for paper, less for a stiff board.
    var bend: Double = 1

    nonisolated var animatableData: Double {
        get { turn }
        set { turn = newValue }
    }

    func body(content: Content) -> some View {
        ZStack {
            content.opacity(turn < 0.5 ? 1 : 0)
            // The back of the page: paler, and mirrored so it reads as the other side.
            back.scaleEffect(x: -1).brightness(-0.03).opacity(turn < 0.5 ? 0 : 1)
            // The sheet folds where it leaves the spine (Tom, 4 December 2026: "the pages should have a bit
            // more of a fold"): a dark crease there, the paper lit where it bows up, and dimmer towards the
            // edge that is lifting away. Drawn as light, since the sheet itself stays flat.
            let fold = sin(turn * .pi) * bend
            LinearGradient(stops: [.init(color: .black.opacity(0.05 * fold), location: 0),
                                   .init(color: .black.opacity(0.30 * fold), location: 0.05),
                                   .init(color: .white.opacity(0.22 * fold), location: 0.17),
                                   .init(color: .clear, location: 0.42),
                                   .init(color: .black.opacity(0.16 * fold), location: 1)],
                           startPoint: .leading, endPoint: .trailing)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .allowsHitTesting(false)
        }
        .rotation3DEffect(.degrees(-178 * turn), axis: (x: 0, y: 1, z: 0), anchor: .leading, perspective: 0.35)
        .shadow(color: .black.opacity(0.25 * sin(turn * .pi)), radius: 14, x: 10, y: 4)
        .opacity(turn > 0.97 ? 0 : 1)
    }
}

/// A stiff board swung on its spine, with a thickness (Tom, 4 December 2026: "The cover still doesn't have
/// the physical depth you would expect from a leather cover"). The outside face shows until the board is
/// edge-on, then its inside; between the two faces lie slices of the board's edge, each a little further
/// along the way the board has leaned, so edge-on it is a slab and not a line. Turned right over it stays,
/// lying to the left with its inside up, so nothing has to appear in its place.
private struct BoardFlip<Inside: View>: ViewModifier, Animatable {
    var turn: Double
    let edge: Color
    let inside: Inside
    var thick: Double = 7

    nonisolated var animatableData: Double {
        get { turn }
        set { turn = newValue }
    }

    func body(content: Content) -> some View {
        let lean = sin(turn * .pi)
        let over = turn > 0.5
        let slices = 7
        ZStack {
            ForEach(0..<slices, id: \.self) { slice in
                let along = Double(slice) / Double(slices - 1)
                RoundedRectangle(cornerRadius: 16, style: .continuous).fill(edge)
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(.black.opacity(0.42 + 0.22 * (over ? 1 - along : along))))
                    .modifier(Swing(turn: turn))
                    .offset(x: thick * along * lean)
                    .opacity(turn > 0.002 ? 1 : 0)
            }
            content
                // Light leaves the outside as it turns away.
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(.black.opacity(0.30 * lean)).allowsHitTesting(false))
                .modifier(Swing(turn: turn))
                .opacity(over ? 0 : 1)
            inside.scaleEffect(x: -1)
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(.black.opacity(0.34 * lean)).allowsHitTesting(false))
                .modifier(Swing(turn: turn))
                .offset(x: thick * lean)
                .opacity(over ? 1 : 0)
        }
        .shadow(color: .black.opacity(0.30 * lean), radius: 16, x: over ? -8 : 12, y: 6)
    }

    private struct Swing: ViewModifier {
        let turn: Double
        func body(content: Content) -> some View {
            // Right over is flat, so the open cover lies level with the pages.
            content.rotation3DEffect(.degrees(-180 * turn), axis: (x: 0, y: 1, z: 0), anchor: .leading, perspective: 0.35)
        }
    }
}

/// A page folded over as it turns, in flat 2D, the way the web's page-flip books do it (StPageFlip is the
/// reference; the idea only). The corner under the finger is carried towards the spine; the paper folds
/// along the line halfway between where the corner was and where it is now. This side of the line the
/// page stays; beyond it the page is cut away and its back is drawn mirrored across the line.
private struct PageFold<Back: View>: ViewModifier, Animatable {
    /// 0 lying flat, 1 turned right over.
    var turn: Double
    /// How far the corner is carried up or down, in points.
    var lift: Double
    /// True when the top corner is the one held.
    var top: Bool
    let back: Back

    nonisolated var animatableData: AnimatablePair<Double, Double> {
        get { AnimatablePair(turn, lift) }
        set { turn = newValue.first; lift = newValue.second }
    }

    private struct Line {
        /// A point on the fold, the direction across it towards the corner, and how far the corner has come.
        var middle: CGPoint, across: CGVector, reach: CGFloat
        var along: CGVector { CGVector(dx: -across.dy, dy: across.dx) }
        /// Everything on one side of the fold: `far` is the corner's side, which is cut away.
        func side(far: Bool) -> Path {
            let long: CGFloat = 4000, sign: CGFloat = far ? 1 : -1
            let a = CGPoint(x: middle.x + along.dx * long, y: middle.y + along.dy * long)
            let b = CGPoint(x: middle.x - along.dx * long, y: middle.y - along.dy * long)
            var path = Path()
            path.move(to: a); path.addLine(to: b)
            path.addLine(to: CGPoint(x: b.x + across.dx * long * sign, y: b.y + across.dy * long * sign))
            path.addLine(to: CGPoint(x: a.x + across.dx * long * sign, y: a.y + across.dy * long * sign))
            path.closeSubpath()
            return path
        }
        /// Mirrors a point across the fold.
        var mirror: CGAffineTransform {
            let a = across.dx, b = across.dy, k = 2 * (middle.x * a + middle.y * b)
            return CGAffineTransform(a: 1 - 2 * a * a, b: -2 * a * b, c: -2 * a * b, d: 1 - 2 * b * b, tx: k * a, ty: k * b)
        }
        func unit(_ distance: CGFloat, in size: CGSize) -> UnitPoint {
            UnitPoint(x: (middle.x + across.dx * distance) / size.width, y: (middle.y + across.dy * distance) / size.height)
        }
    }

    private func line(in size: CGSize) -> Line? {
        guard turn > 0.002, size.width > 1 else { return nil }
        let w = size.width, h = size.height
        let corner = CGPoint(x: w, y: top ? 0 : h)
        // The corner rises a little of its own accord in mid-turn, as paper does, plus whatever the finger adds.
        let own = (top ? 1.0 : -1.0) * 0.16 * h * sin(turn * .pi)
        var point = CGPoint(x: w - 2 * w * turn, y: corner.y + own + lift * sin(min(1, turn * 3) * .pi / 2) * (turn > 0.7 ? (1 - turn) / 0.3 : 1))
        // The page is held at the spine: the corner cannot go further from either end of it than it began.
        for (pin, far) in [(CGPoint(x: 0, y: top ? 0 : h), w), (CGPoint(x: 0, y: top ? h : 0), (w * w + h * h).squareRoot())] {
            let dx = point.x - pin.x, dy = point.y - pin.y, length = (dx * dx + dy * dy).squareRoot()
            if length > far { point = CGPoint(x: pin.x + dx / length * far, y: pin.y + dy / length * far) }
        }
        let dx = corner.x - point.x, dy = corner.y - point.y, length = (dx * dx + dy * dy).squareRoot()
        guard length > 0.5 else { return nil }
        return Line(middle: CGPoint(x: (corner.x + point.x) / 2, y: (corner.y + point.y) / 2),
                    across: CGVector(dx: dx / length, dy: dy / length), reach: length / 2)
    }

    func body(content: Content) -> some View {
        content
            .mask {
                GeometryReader { area in
                    if let line = line(in: area.size) {
                        // A turning page is one sheet: the edges of the pages under it stay with the book,
                        // drawn by the page below, so they do not fold away with it or show twice.
                        RoundedRectangle(cornerRadius: 10, style: .continuous).fill(.black).mask { line.side(far: false).fill(.black) }
                    } else {
                        Rectangle().fill(.black).padding(-60)
                    }
                }
            }
            .overlay {
                GeometryReader { area in
                    if let line = line(in: area.size) {
                        let strength = min(1, turn * 6) * min(1, (1 - turn) * 6)
                        ZStack {
                            // The shadow the lifted paper throws on the page uncovered beside the fold.
                            LinearGradient(colors: [.black.opacity(0.28 * strength), .clear],
                                           startPoint: line.unit(0, in: area.size), endPoint: line.unit(34, in: area.size))
                                .mask { line.side(far: true).fill(.black) }
                                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            // The back of the page, folded over: darker in the crease, lit where it bows.
                            back
                                .overlay {
                                    LinearGradient(stops: [.init(color: .black.opacity(0.15), location: 0),
                                                           .init(color: .white.opacity(0.22), location: 0.14),
                                                           .init(color: .clear, location: 0.40),
                                                           .init(color: .black.opacity(0.05), location: 1)],
                                                   startPoint: line.unit(0, in: area.size), endPoint: line.unit(line.reach * 2, in: area.size))
                                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                }
                                // The sheet's own edge, so the folded paper has a rim where it lies on the page.
                                .overlay { RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(.black.opacity(0.16), lineWidth: 1) }
                                .mask { line.side(far: true).fill(.black) }
                                .transformEffect(line.mirror)
                                // Its shadow falls away from the crease, onto the part of the page still lying flat.
                                .shadow(color: .black.opacity(0.16 * strength), radius: 3, x: -line.across.dx * 2, y: -line.across.dy * 2)
                                .shadow(color: .black.opacity(0.26 * strength), radius: 14, x: -line.across.dx * 9, y: -line.across.dy * 9 + 4)
                            // The crease itself catches the light.
                            Path { path in
                                path.move(to: CGPoint(x: line.middle.x + line.along.dx * 4000, y: line.middle.y + line.along.dy * 4000))
                                path.addLine(to: CGPoint(x: line.middle.x - line.along.dx * 4000, y: line.middle.y - line.along.dy * 4000))
                            }
                            .stroke(.white.opacity(0.55 * strength), lineWidth: 1.4)
                            .blur(radius: 0.5)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }
                    }
                }
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
            .opacity(turn > 0.995 ? 0 : 1)
    }
}

/// Apple's own page curl (UIPageViewController), for comparing with the fold. Each page is a SwiftUI view
/// in a holder of its own; the curl, its shadow and its finger-following are Apple's and cannot be tuned.
private struct CurlPages: UIViewControllerRepresentable {
    @Binding var page: Int
    let count: Int
    let content: (Int) -> AnyView

    final class Leaf: UIHostingController<AnyView> { var number = 0 }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIViewController(context: Context) -> UIPageViewController {
        let book = UIPageViewController(transitionStyle: .pageCurl, navigationOrientation: .horizontal,
                                        options: [.spineLocation: NSNumber(value: UIPageViewController.SpineLocation.min.rawValue)])
        book.dataSource = context.coordinator
        book.delegate = context.coordinator
        book.isDoubleSided = false
        book.view.backgroundColor = .clear
        book.setViewControllers([context.coordinator.leaf(page)], direction: .forward, animated: false)
        return book
    }

    func updateUIViewController(_ book: UIPageViewController, context: Context) {
        context.coordinator.parent = self
        guard !context.coordinator.turning, let shown = (book.viewControllers?.first as? Leaf)?.number, shown != page else { return }
        book.setViewControllers([context.coordinator.leaf(page)], direction: page > shown ? .forward : .reverse, animated: true)
    }

    final class Coordinator: NSObject, UIPageViewControllerDataSource, UIPageViewControllerDelegate {
        var parent: CurlPages
        var turning = false
        init(_ parent: CurlPages) { self.parent = parent }

        func leaf(_ number: Int) -> Leaf {
            let leaf = Leaf(rootView: parent.content(number))
            leaf.number = number
            leaf.view.backgroundColor = .clear
            return leaf
        }

        func pageViewController(_ book: UIPageViewController, viewControllerBefore shown: UIViewController) -> UIViewController? {
            guard let number = (shown as? Leaf)?.number, number > 0 else { return nil }
            return leaf(number - 1)
        }

        func pageViewController(_ book: UIPageViewController, viewControllerAfter shown: UIViewController) -> UIViewController? {
            guard let number = (shown as? Leaf)?.number, number < parent.count - 1 else { return nil }
            return leaf(number + 1)
        }

        func pageViewController(_ book: UIPageViewController, willTransitionTo pending: [UIViewController]) { turning = true }

        func pageViewController(_ book: UIPageViewController, didFinishAnimating finished: Bool,
                                previousViewControllers: [UIViewController], transitionCompleted completed: Bool) {
            turning = false
            if let number = (book.viewControllers?.first as? Leaf)?.number, number != parent.page { parent.page = number }
        }
    }
}

/// A sticker being pressed onto the page: it comes down from above the paper, squashes a touch and settles.
private struct PressedSticker: View {
    let style: StickerStyle
    let size: CGFloat
    let tilt: Double
    /// Seconds after the page appears.
    let at: Double
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var began = Date.now

    var body: some View {
        TimelineView(.periodic(from: began, by: 1.0 / 60)) { context in
            let time = reduceMotion ? 10 : context.date.timeIntervalSince(began) - at
            // Down in 0.2 s, a small squash, then flat.
            let fall = min(1, max(0, time / 0.2))
            let settle = min(1, max(0, (time - 0.2) / 0.16))
            let eased = 1 - pow(1 - fall, 3)
            let scale = fall < 1 ? 1.5 - 0.58 * eased : 0.92 + 0.08 * settle
            StickerView(style: style, size: size)
                .scaleEffect(scale)
                .rotationEffect(.degrees(tilt - 16 * (1 - eased)))
                .offset(y: -26 * (1 - eased))
                .shadow(color: .black.opacity(0.25 * (1 - eased)), radius: 14 * (1 - eased), y: 12 * (1 - eased))
                .opacity(time < 0 ? 0 : min(1, time / 0.06))
        }
    }
}

// MARK: Drawing by hand

/// The same numbers every time for the same seed.
struct Hand {
    var state: UInt64

    /// A number between minus and plus the amount.
    mutating func nudge(_ amount: CGFloat) -> CGFloat {
        state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return (CGFloat(state >> 11) / CGFloat(1 << 53) * 2 - 1) * amount
    }
}

/// Draws the way a hand does: nothing lands quite where it was meant to. `wonk` is the same for every tracing of a
/// drawing, so its character holds; `shake` differs a little each time it is traced, which is what makes the line
/// seem alive when the tracings are looped.
struct Pencil {
    var wonk: Hand
    var shake: Hand

    init(seed: UInt64, trace: Int) {
        wonk = Hand(state: seed | 1)
        shake = Hand(state: (seed &+ UInt64(trace + 1) &* 7919) | 1)
    }

    mutating func point(_ x: CGFloat, _ y: CGFloat, _ amount: CGFloat = 2.2) -> CGPoint {
        CGPoint(x: x + wonk.nudge(amount) + shake.nudge(0.8), y: y + wonk.nudge(amount) + shake.nudge(0.8))
    }

    /// A curve through the points, with the corners rounded off.
    static func smooth(_ points: [CGPoint]) -> Path {
        var path = Path()
        guard let first = points.first else { return path }
        path.move(to: first)
        guard points.count > 2 else {
            if points.count == 2 { path.addLine(to: points[1]) }
            return path
        }
        for index in 1..<(points.count - 1) {
            let next = points[index + 1]
            let middle = CGPoint(x: (points[index].x + next.x) / 2, y: (points[index].y + next.y) / 2)
            path.addQuadCurve(to: index == points.count - 2 ? next : middle, control: points[index])
        }
        return path
    }

    mutating func line(_ points: [(CGFloat, CGFloat)], wobble: CGFloat = 2.2) -> Path {
        Self.smooth(points.map { point($0.0, $0.1, wobble) })
    }

    /// A round shape that is not quite round and does not quite join: the hand carries on past where it began.
    mutating func loop(_ cx: CGFloat, _ cy: CGFloat, _ rx: CGFloat, _ ry: CGFloat) -> Path {
        let start = -2.3 + Double(wonk.nudge(0.5))
        let steps = 15
        let grow = 0.05 + wonk.nudge(0.04)
        let points = (0...steps).map { step -> CGPoint in
            let part = Double(step) / Double(steps)
            let angle = start + part * (2 * .pi + 0.5)
            let factor = 1 + grow * CGFloat(part)
            return point(cx + CGFloat(cos(angle)) * rx * factor, cy + CGFloat(sin(angle)) * ry * factor, min(1.8, rx * 0.09))
        }
        return Self.smooth(points)
    }

    /// Colouring in: back and forth, never the same length twice, and over the edges.
    mutating func scribble(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat, rows: Int) -> Path {
        var points: [CGPoint] = []
        for row in 0..<rows {
            let rowY = y + height * CGFloat(row) / CGFloat(max(1, rows - 1))
            let left = row.isMultiple(of: 2)
            points.append(point(left ? x - 3 : x + width + 4, rowY + (left ? 2 : -2), 3.6))
        }
        var path = Path()
        path.addLines(points)
        return path
    }

    mutating func dot(_ x: CGFloat, _ y: CGFloat, _ radius: CGFloat) -> Path {
        let centre = point(x, y, 0.8)
        return Path(ellipseIn: CGRect(x: centre.x - radius, y: centre.y - radius * 1.15, width: radius * 2, height: radius * 2.3))
    }
}

/// A drawing of a first, on a 160 by 120 sheet, in Puggle's hand: the child doing the thing.
struct HandSketch {
    typealias Mark = (Path, Color, CGFloat)
    /// Shapes coloured in lightly with slanted strokes, before anything else (the wax crayon only).
    var hatches: [(Path, Color)] = []
    /// Colouring in, put down first.
    var fills: [Mark] = []
    var lines: [Mark] = []

    /// A round head with a tuft of hair, two eyes and coloured-in cheeks.
    mutating func head(_ pencil: inout Pencil, _ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat) {
        fills.append((pencil.scribble(cx - r * 0.86, cy + r * 0.12, r * 0.36, r * 0.3, rows: 3), CardTheme.pink, r * 0.22))
        fills.append((pencil.scribble(cx + r * 0.46, cy + r * 0.12, r * 0.36, r * 0.3, rows: 3), CardTheme.pink, r * 0.22))
        lines.append((pencil.loop(cx, cy, r, r * 0.95), CardTheme.brown, 5))
        lines.append((pencil.line([(cx - 5, cy - r), (cx - 2, cy - r - 10), (cx + 3, cy - r - 1), (cx + 9, cy - r - 8)]), CardTheme.brown, 4))
        var eyes = pencil.dot(cx - r * 0.36, cy - r * 0.12, max(1.6, r * 0.09))
        eyes.addPath(pencil.dot(cx + r * 0.36, cy - r * 0.12, max(1.6, r * 0.09)))
        lines.append((eyes, CardTheme.brown, 4))
    }

    /// A body in a blue suit, coloured in.
    mutating func body(_ pencil: inout Pencil, _ cx: CGFloat, _ cy: CGFloat, _ rx: CGFloat, _ ry: CGFloat) {
        fills.append((pencil.scribble(cx - rx * 0.8, cy - ry * 0.6, rx * 1.6, ry * 1.2, rows: 5), CardTheme.blue, 7))
        lines.append((pencil.loop(cx, cy, rx, ry), CardTheme.blue, 5))
    }

    mutating func ground(_ pencil: inout Pencil, _ y: CGFloat) {
        lines.append((pencil.line([(12, y), (56, y + 2), (104, y - 1), (148, y + 1)]), CardTheme.green, 5))
    }

    static func make(_ title: String, seed: UInt64, trace: Int, puggle: Bool = false) -> HandSketch {
        if puggle { return makeWithPuggle(title, seed: seed, trace: trace) }
        var pencil = Pencil(seed: seed, trace: trace)
        var sketch = HandSketch()
        let name = title.lowercased()
        if name.contains("smile") {
            // A sun in the corner, as there always is.
            sketch.fills.append((pencil.scribble(126, 12, 18, 16, rows: 4), CardTheme.yellow, 6))
            sketch.lines.append((pencil.loop(135, 20, 10, 10), CardTheme.yellow, 4))
            sketch.body(&pencil, 80, 103, 21, 13)
            sketch.head(&pencil, 80, 52, 31)
            sketch.lines.append((pencil.line([(63, 60), (70, 70), (80, 73), (90, 70), (97, 60)]), CardTheme.red, 5))
        } else if name.contains("laugh") {
            sketch.body(&pencil, 80, 104, 20, 13)
            sketch.lines.append((pencil.line([(63, 98), (44, 78)]), CardTheme.brown, 5))
            sketch.lines.append((pencil.line([(97, 98), (116, 78)]), CardTheme.brown, 5))
            sketch.head(&pencil, 80, 54, 30)
            sketch.lines.append((pencil.line([(63, 62), (72, 78), (88, 78), (97, 62), (80, 64), (63, 62)], wobble: 1.4), CardTheme.red, 5))
            var ha = pencil.line([(22, 32), (33, 41)])
            ha.addPath(pencil.line([(15, 58), (30, 58)]))
            ha.addPath(pencil.line([(138, 32), (127, 41)]))
            ha.addPath(pencil.line([(145, 58), (130, 58)]))
            sketch.lines.append((ha, CardTheme.blue, 4))
        } else if name.contains("roll") {
            // On their tummy on a blanket, with the way round they went.
            sketch.fills.append((pencil.scribble(26, 92, 112, 16, rows: 4), CardTheme.yellow, 8))
            sketch.body(&pencil, 94, 82, 30, 14)
            sketch.lines.append((pencil.line([(120, 76), (134, 62)]), CardTheme.brown, 5))
            sketch.lines.append((pencil.line([(123, 88), (141, 82)]), CardTheme.brown, 5))
            sketch.lines.append((pencil.line([(66, 90), (58, 102)]), CardTheme.brown, 5))
            sketch.head(&pencil, 46, 72, 20)
            sketch.lines.append((pencil.line([(39, 79), (46, 84), (53, 79)], wobble: 1), CardTheme.red, 4))
            sketch.lines.append((pencil.line([(44, 36), (72, 16), (104, 14), (128, 32)]), CardTheme.blue, 5))
            sketch.lines.append((pencil.line([(121, 18), (130, 34), (113, 36)], wobble: 1.2), CardTheme.blue, 5))
            sketch.ground(&pencil, 110)
        } else if name.contains("food") || name.contains("solid") {
            sketch.fills.append((pencil.scribble(92, 88, 38, 14, rows: 4), CardTheme.yellow, 8))
            sketch.head(&pencil, 60, 52, 29)
            sketch.lines.append((pencil.loop(60, 66, 6, 5), CardTheme.red, 4))
            sketch.lines.append((pencil.line([(84, 82), (92, 108), (128, 108), (138, 82), (110, 80), (84, 82)], wobble: 1.6), CardTheme.blue, 5))
            sketch.lines.append((pencil.line([(70, 70), (96, 78)]), CardTheme.brown, 5))
            sketch.lines.append((pencil.loop(101, 78, 5, 4), CardTheme.brown, 4))
            // Some of it went on the face and the table.
            var splats = pencil.dot(38, 66, 2.5)
            splats.addPath(pencil.dot(84, 42, 2))
            splats.addPath(pencil.dot(144, 100, 2.5))
            sketch.lines.append((splats, CardTheme.yellow, 5))
            sketch.lines.append((pencil.line([(104, 70), (100, 60), (108, 52), (104, 42)]), CardTheme.pink, 4))
            sketch.lines.append((pencil.line([(120, 70), (116, 60), (124, 52), (120, 42)]), CardTheme.pink, 4))
        } else if name.contains("step") || name.contains("walk") {
            sketch.body(&pencil, 80, 70, 15, 18)
            sketch.lines.append((pencil.line([(67, 62), (42, 54)]), CardTheme.brown, 5))
            sketch.lines.append((pencil.line([(93, 62), (118, 56)]), CardTheme.brown, 5))
            sketch.lines.append((pencil.line([(74, 86), (68, 104), (59, 104)], wobble: 1.4), CardTheme.brown, 5))
            sketch.lines.append((pencil.line([(86, 86), (95, 103), (104, 102)], wobble: 1.4), CardTheme.brown, 5))
            sketch.head(&pencil, 80, 32, 20)
            sketch.lines.append((pencil.line([(73, 38), (80, 43), (87, 38)], wobble: 1), CardTheme.red, 4))
            // Where they came from.
            var prints = pencil.loop(18, 100, 5, 3)
            prints.addPath(pencil.loop(34, 104, 5, 3))
            sketch.lines.append((prints, CardTheme.pink, 3))
            sketch.ground(&pencil, 110)
        } else if name.contains("word") || name.contains("talk") {
            sketch.body(&pencil, 52, 110, 19, 12)
            sketch.head(&pencil, 52, 66, 27)
            sketch.lines.append((pencil.loop(52, 79, 5, 4), CardTheme.red, 4))
            sketch.lines.append((pencil.loop(114, 36, 34, 24), CardTheme.blue, 5))
            sketch.lines.append((pencil.line([(90, 52), (82, 64), (98, 57)], wobble: 1.2), CardTheme.blue, 5))
            sketch.lines.append((pencil.line([(94, 30), (102, 25), (110, 34), (118, 26), (130, 32)], wobble: 1.4), CardTheme.red, 4))
            sketch.lines.append((pencil.line([(96, 44), (106, 39), (116, 46)], wobble: 1.4), CardTheme.red, 4))
        } else if name.contains("potty") || name.contains("wee") || name.contains("poo") {
            sketch.fills.append((pencil.scribble(60, 70, 42, 26, rows: 5), CardTheme.blue, 8))
            sketch.lines.append((pencil.line([(53, 64), (60, 104), (102, 104), (109, 64)], wobble: 1.6), CardTheme.blue, 6))
            sketch.lines.append((pencil.loop(81, 62, 30, 8), CardTheme.blue, 5))
            sketch.star(&pencil, 81, 28, 20)
            sketch.ground(&pencil, 112)
        } else {
            sketch.star(&pencil, 80, 58, 44)
        }
        return sketch
    }

    mutating func star(_ pencil: inout Pencil, _ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat) {
        fills.append((pencil.scribble(cx - r * 0.55, cy - r * 0.4, r * 1.1, r * 0.9, rows: 5), CardTheme.yellow, max(5, r * 0.2)))
        var points: [(CGFloat, CGFloat)] = []
        for index in 0...10 {
            let angle = Double(index) / 10 * 2 * .pi - .pi / 2
            let reach: CGFloat = index.isMultiple(of: 2) ? r : r * 0.44
            points.append((cx + CGFloat(cos(angle)) * reach, cy + CGFloat(sin(angle)) * reach))
        }
        var path = Path()
        path.addLines(points.map { pencil.point($0.0, $0.1, min(1.8, r * 0.06)) })
        lines.append((path, CardTheme.red, 5))
    }
}

/// Draws a sketch on, a stroke at a time at the speed of a hand, then loops three tracings of it so the line
/// seems alive. With Reduce Motion it is simply there, and still.
struct HandSketchView: View {
    let title: String
    let seed: UInt64
    var startAfter: Double = 0.5
    var puggle = false
    var wax = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var began = Date.now

    /// When each stroke starts and how long it takes: longer strokes take longer, with a pause between.
    private static func schedule(_ sketch: HandSketch) -> [(start: Double, length: Double)] {
        var clock = 0.0
        let shading = sketch.hatches.count
        return (sketch.hatches.map { ($0.0, $0.1, CGFloat(0)) } + sketch.fills + sketch.lines).enumerated().map { index, mark in
            let box = mark.0.boundingRect
            let reach = Double(hypot(box.width, box.height))
            let quick = index < shading + sketch.fills.count
            // A third quicker than it first was (Tom, 3 December 2026: "quite slow").
            let pace = 0.75
            let length = (index < shading ? 0.55 : min(0.5, max(0.14, reach / (quick ? 260 : 230)))) * pace
            defer { clock += length + (quick ? 0.03 : 0.07) * pace }
            return (clock, length)
        }
    }

    static func seconds(for title: String, seed: UInt64, puggle: Bool = false) -> Double {
        schedule(HandSketch.make(title, seed: seed, trace: 0, puggle: puggle)).last.map { $0.start + $0.length } ?? 0
    }

    var body: some View {
        let plan = Self.schedule(HandSketch.make(title, seed: seed, trace: 0, puggle: puggle))
        let total = plan.last.map { $0.start + $0.length } ?? 0
        TimelineView(.periodic(from: began, by: 1.0 / 30)) { context in
            let time = reduceMotion ? total + 1 : context.date.timeIntervalSince(began) - startAfter
            // Three tracings, changed eight times a second, once the drawing is finished.
            let trace = (reduceMotion || time < total) ? 0 : Int((time - total) * 8) % 3
            let sketch = HandSketch.make(title, seed: seed, trace: trace, puggle: puggle)
            let shading = sketch.hatches.count
            let marks = sketch.hatches.map { ($0.0, $0.1, CGFloat(0)) } + sketch.fills + sketch.lines
            GeometryReader { geometry in
                ZStack(alignment: .topLeading) {
                    ForEach(Array(marks.enumerated()), id: \.offset) { index, mark in
                        let raw = min(1, max(0, (time - plan[index].start) / plan[index].length))
                        // A hand starts slowly, speeds up, and slows to finish.
                        let progress = raw * raw * (3 - 2 * raw)
                        if index < shading {
                            if progress > 0, wax { WaxHatch(region: mark.0, progress: raw, colour: mark.1, seed: Double(index) + 0.5) }
                        } else if progress > 0, wax {
                            WaxStroke(path: mark.0, progress: progress, colour: mark.1, width: mark.2 + 2,
                                      pressure: index < shading + sketch.fills.count ? 0.52 : 1, seed: Double(index),
                                      firm: index >= shading + sketch.fills.count)
                        } else if progress > 0 {
                            CrayonStroke(path: mark.0.trimmedPath(from: 0, to: progress),
                                         colour: mark.1.opacity(index < shading + sketch.fills.count ? 0.5 : 1),
                                         width: mark.2 + 1.5, paper: Palette.scrap)
                        }
                    }
                }
                .frame(width: 160, height: 120, alignment: .topLeading)
                .scaleEffect(geometry.size.width / 160, anchor: .topLeading)
            }
        }
        .accessibilityHidden(true)
    }
}

/// The inside of the passport's cover: the leather turned in round the edge, and a paper lining pasted down.
private struct PassportCoverInside: View {
    let colour: Color

    var body: some View {
        let board = RoundedRectangle(cornerRadius: 16, style: .continuous)
        ZStack {
            board.fill(colour)
            board.fill(.black.opacity(0.44))
            Image(uiImage: Grain.image).resizable(resizingMode: .tile).foregroundStyle(.black).opacity(0.18).clipShape(board)
            RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Palette.scrap).brightness(-0.05)
                .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(.black.opacity(0.18), lineWidth: 1))
                .padding(.vertical, 11).padding(.leading, 11).padding(.trailing, 4)
            board.strokeBorder(LinearGradient(colors: [.white.opacity(0.22), .clear, .black.opacity(0.35)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 2)
        }
        .accessibilityHidden(true)
    }
}

/// The passport book, opened from Settings, Test builds only (Tom, 3 December 2026), so it can be tried on a
/// phone in the main build with the family's own firsts. A trial: nothing here changes an entry.
struct PassportBookTrial: View {
    @EnvironmentObject private var store: FamilyStore
    @Environment(\.dismiss) private var dismiss
    @FetchRequest(sortDescriptors: [SortDescriptor(\Child.createdAt)]) private var allChildren: FetchedResults<Child>
    @State private var chosen: Child?
    /// How the book looks (Tom, 3 December 2026: "an option to view a scrapbook in this tab as well, not just
    /// the passport"): "passport", each milestone a stamp on a page, or "scrapbook", each with a page of its
    /// own. One choice for the whole family for now, kept between launches.
    @AppStorage("milestonesBookForm") private var form = "passport"
    /// The passport starts closed, showing the cover the child's mark was stamped into (Tom, 3 December 2026:
    /// "Leather cover in tab"), so the book a parent watched being made is the book they open. A tap opens it,
    /// and it stays open until the app is next started or it is closed from the menu.
    @State private var opened = false
    /// How far the cover is turned back: 0 closed, 1 open. Tom confirmed it starts closed on each launch.
    @State private var coverTurn: Double = 0
    /// Counts up when "Close the book" is chosen for the scrapbook, which turns back to its own cover.
    @State private var shut = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var scheme

    /// True while the cover swings open by itself, so a tap or a finger cannot catch it halfway. A drag
    /// that landed then left the book open under a shut cover that took no touches (review, 4 December 2026).
    @State private var opening = false

    /// A way to add a milestone from this page, which had none. Tom chose the round plus beside the child's
    /// name (20 December 2026). Kept: "-debugBookAdd menu", a line in the menu, and "-debugBookAdd none".
    private let addTrial = UserDefaults.standard.string(forKey: "debugBookAdd") ?? "plus"
    @State private var adding: Child?
    @State private var waitingPresents: [FirstPresent] = []
    @State private var presents: [FirstPresent] = []

    private func openCover() {
        guard !opening, !opened else { return }
        opening = true
        Haptics.tap()
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.4)) { coverTurn = 1 } completion: {
            coverTurn = 1
            opened = true
            opening = false
        }
    }
    /// False where the book is a page of its own on the bar at the foot, with nothing to close.
    var closes = true

    init(closes: Bool = true) {
        self.closes = closes
        // The book reads its style as the mock-ups do. This sets it for this run only, and a launch setting still wins.
        UserDefaults.standard.register(defaults: ["debugBookStyle": "passport"])
    }

    var body: some View {
        let children = store.onScreen(allChildren)
        let child = chosen.flatMap { one in children.first { $0 == one } } ?? children.first
        ZStack(alignment: .top) {
            if let child {
                if form != "scrapbook" {
                    // The back board, a little larger than the pages, so the open book still sits in its leather.
                    Palette.sand.ignoresSafeArea()
                    RoundedRectangle(cornerRadius: 14, style: .continuous).fill(MedallionInk.line(child.colourIndex))
                        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(.black.opacity(0.48)))
                        .shadow(color: .black.opacity(0.28), radius: 10, y: 7)
                        // The back board stays where it lies. The open cover itself is what shows to the left.
                        .padding(.leading, 24).padding(.trailing, 5).padding(.top, 63).padding(.bottom, 23)
                }
                if form == "scrapbook" || opened || coverTurn > 0 {
                    CrayonBookMock2(child: child, style: form == "scrapbook" ? "crayon5" : "passport", shut: shut,
                                    onCoverPull: { coverTurn = 1 - $0 },
                                    onCoverLetGo: { shut in
                                        if shut { Haptics.tap(); opened = false }
                                        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.3)) { coverTurn = shut ? 0 : 1 }
                                    }).id("\(child.objectID) \(form)").zIndex(1)
                }
                if form != "scrapbook" {
                    // The cover lies over the pages and turns on its spine, under a finger or at a tap.
                    // It takes the pages' own place and size (Tom, 4 December 2026: "The cover is also a
                    // different height to the pages inside"), with the back board and the page edges under it.
                    ZStack {
                        if coverTurn == 0 {
                            ForEach([3, 2, 1], id: \.self) { layer in
                                RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Palette.scrap)
                                    .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(.black.opacity(0.10), lineWidth: 1))
                                    .offset(x: CGFloat(layer) * 2.2, y: CGFloat(layer) * 2.2)
                            }
                        }
                        StampedPassportCover(child: child, fills: true)
                            .modifier(BoardFlip(turn: coverTurn, edge: MedallionInk.line(child.colourIndex), inside: PassportCoverInside(colour: MedallionInk.line(child.colourIndex))))
                            // Leather is the same leather after dark: its dark-mode colour is a pale one, for
                            // ink on dark paper, and made the cover the brightest thing on the screen at night.
                            .environment(\.colorScheme, .light)
                            .environment(\.puggleNight, false)
                            .brightness(scheme == .dark ? -0.06 : 0)
                    }
                    .padding(.leading, 26).padding(.trailing, 16).padding(.top, 66).padding(.bottom, 34)
                    .overlay(alignment: .bottom) {
                        Text("Tap or drag to open").font(.footnote).foregroundStyle(Palette.muted).dynamicTypeSize(...DynamicTypeSize.xxLarge).opacity(coverTurn > 0 ? 0 : 1).padding(.bottom, 6)
                    }
                    .contentShape(Rectangle())
                    .onTapGesture { openCover() }
                    .gesture(DragGesture(minimumDistance: 12)
                        .onChanged { value in
                            guard !opening, !opened else { return }
                            coverTurn = min(1, max(0, -value.translation.width / 300))
                        }
                        .onEnded { value in
                            guard !opening, !opened else { return }
                            if coverTurn > 0.35 || -value.predictedEndTranslation.width / 300 > 0.9 { openCover() } else {
                                withAnimation(.easeOut(duration: 0.25)) { coverTurn = 0 }
                            }
                        })
                    .allowsHitTesting(!opened)
                    // One button. The leather, the cover and the words under it were each a button of their own,
                    // and the leather had no name (5 December 2026).
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(child.displayName)\u{2019}s passport, closed")
                    .accessibilityAddTraits(.isButton)
                    .accessibilityHint("Opens the passport")
                    .accessibilityAction { openCover() }
                    .accessibilityHidden(opened)
                    // Past edge-on the cover lies to the left of the pages and under them, as a real one does.
                    .zIndex(coverTurn > 0.5 ? 0.5 : 2)
                }
                if store.milestones(for: child).isEmpty, form == "scrapbook" {
                    Text("\(child.displayName) has no firsts yet. Add a milestone and it is stamped here.")
                        .font(.subheadline).foregroundStyle(Palette.muted).multilineTextAlignment(.center)
                        .padding(.horizontal, 40).frame(maxHeight: .infinity, alignment: .bottom).padding(.bottom, 4)
                        .zIndex(3)
                }
            } else {
                Palette.sand.ignoresSafeArea()
                Text("Add a child to see their book.").foregroundStyle(Palette.muted).frame(maxHeight: .infinity)
            }
            HStack(spacing: 8) {
                Spacer(minLength: 0)
                if let child, addTrial == "plus", store.canLog {
                    Button { adding = child } label: {
                        Image(systemName: "plus").font(.body.weight(.semibold))
                            .foregroundStyle(Palette.paper)
                            .frame(width: 44, height: 44)
                            .background(Palette.ink, in: Circle())
                    }
                    .accessibilityLabel("Add a milestone for \(child.displayName)")
                }
                if let child {
                    Menu {
                        if addTrial == "menu", store.canLog {
                            Button { adding = child } label: { Label("Add a milestone", systemImage: "plus") }
                        }
                        if children.count > 1 {
                            Section("Whose book") {
                                ForEach(children, id: \.objectID) { other in
                                    Button(other.displayName) { chosen = other }
                                }
                            }
                        }
                        if form == "scrapbook" {
                            Button { shut += 1 } label: { Label("Close the book", systemImage: "book.closed") }
                        }
                        if form != "scrapbook", opened {
                            Button {
                                opened = false
                                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.4)) { coverTurn = 0 }
                            } label: {
                                Label("Close the book", systemImage: "book.closed")
                            }
                        }
                        Picker("How it looks", selection: $form) {
                            Label("Passport", systemImage: "book.closed").tag("passport")
                            Label("Scrapbook", systemImage: "book.pages").tag("scrapbook")
                        }
                    } label: {
                        Label(child.displayName, systemImage: "chevron.down").font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 14).frame(minHeight: 44)
                            .background(Palette.paper, in: Capsule())
                    }
                    .accessibilityLabel("\(child.displayName)\u{2019}s book. Choose whose book, and how it looks.")
                }
                if closes {
                    Button { dismiss() } label: {
                        Text("Close").font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 16).frame(minHeight: 44)
                            .background(Palette.paper, in: Capsule())
                    }
                }
            }
            .buttonStyle(.plain)
            .foregroundStyle(Palette.ink)
            .padding(.horizontal, 16)
            .padding(.top, 6)
            // Above the book, which was lifted over the back board: the scrapbook covered this menu, and with
            // it the only way to another child's book or back to the passport (review, 4 December 2026).
            .zIndex(3)
        }
        .sheet(item: $adding, onDismiss: {
            // The present waits for the sheet to go, so the two never overlap.
            guard !waitingPresents.isEmpty else { return }
            var plain = Transaction()
            plain.disablesAnimations = true
            withTransaction(plain) { presents = waitingPresents }
            waitingPresents = []
        }) { child in
            LogSheet(kind: .milestone, children: [child]) { events in
                if FirstPresent.wrapped { waitingPresents = FirstPresent.all(for: events) }
            }
        }
        .modifier(FirstPresents(presents: $presents))
    }
}

// MARK: Pages the book adds itself

/// A month birthday, the first thing the scrapbook notices without being told (Tom, 3 December 2026: "Yes,
/// month birthday"). It needs only the birth date, and it is never a comparison, so it cannot sting.
struct MonthBirthday: Equatable {
    /// Whole months old: 1 to 12, then 24, 36 and so on.
    let months: Int
    /// The day it fell on.
    let date: Date

    var years: Int? { months >= 12 && months.isMultiple(of: 12) ? months / 12 : nil }

    /// "Five months old", "One year old".
    var title: String {
        let count = years ?? months
        let spelled = NumberFormatter.localizedString(from: NSNumber(value: count), number: .spellOut)
        let unit = years != nil ? (count == 1 ? "year" : "years") : (count == 1 ? "month" : "months")
        return "\(spelled.prefix(1).uppercased())\(spelled.dropFirst()) \(unit) old"
    }

    /// "Ollie turned five months on 24 November." / "Bea turned two on 29 April 2026."
    func note(name: String) -> String {
        let count = years ?? months
        let spelled = NumberFormatter.localizedString(from: NSNumber(value: count), number: .spellOut)
        if years != nil {
            return "\(name) turned \(spelled) on \(date.formatted(.dateTime.day().month(.wide).year()))."
        }
        return "\(name) turned \(spelled) \(count == 1 ? "month" : "months") on \(date.formatted(.dateTime.day().month(.wide)))."
    }

    /// Every month birthday up to the first year, then each year, that has come round by `now`. The book only
    /// notices from when the child was added to it (`since`), plus the latest one before that, so a child
    /// added at two and a half does not arrive with fourteen pages.
    static func all(born: Date, since: Date, now: Date = .now, calendar: Calendar = .current) -> [MonthBirthday] {
        let birth = calendar.startOfDay(for: born)
        var found: [MonthBirthday] = []
        var months = 1
        while months <= 12 * 21, let day = calendar.date(byAdding: .month, value: months, to: birth), day <= now {
            found.append(MonthBirthday(months: months, date: day))
            months += months < 12 ? 1 : 12
        }
        let start = calendar.startOfDay(for: since)
        let before = found.last { $0.date < start }
        return (before.map { [$0] } ?? []) + found.filter { $0.date >= start }
    }

    // What has been seen and what was torn out is kept on this phone only: it is not part of the family's
    // shared records, so nothing about sync changes.
    private static func key(_ child: Child, _ months: Int) -> String { "\(child.id?.uuidString ?? "") \(months)" }
    private static func stored(_ name: String) -> Set<String> { Set(UserDefaults.standard.stringArray(forKey: name) ?? []) }

    static func pages(for child: Child, now: Date = .now) -> [MonthBirthday] {
        guard let born = child.birthDate else { return [] }
        let torn = stored("notebookRemoved")
        return all(born: born, since: child.createdAt ?? now, now: now).filter { !torn.contains(key(child, $0.months)) }
    }

    func isNew(for child: Child) -> Bool { !Self.stored("notebookSeen").contains(Self.key(child, months)) }
    func markSeen(for child: Child) {
        UserDefaults.standard.set(Array(Self.stored("notebookSeen").union([Self.key(child, months)])), forKey: "notebookSeen")
    }
    func remove(for child: Child) {
        UserDefaults.standard.set(Array(Self.stored("notebookRemoved").union([Self.key(child, months)])), forKey: "notebookRemoved")
    }
}

/// The book itself draws these pages, not Puggle (Tom, 3 December 2026), so she is not in the sketch.
/// The month birthday's page: a cake with a candle for each month or year, the title on a label, one line
/// saying when, and a slip the first time it is seen.
struct MonthBirthdayPage: View {
    @ObservedObject var child: Child
    let birthday: MonthBirthday
    let number: Int
    let of: Int
    var onRemove: () -> Void = {}
    @State private var fresh = false
    @State private var asking = false

    var body: some View {
        let candles = min(birthday.years ?? birthday.months, 12)
        VStack(spacing: 0) {
            Text("NEW")
                .font(.system(size: 11, weight: .bold, design: .rounded)).tracking(1.6)
                .foregroundStyle(Color(hex: 0x3A2A20))
                .padding(.horizontal, 14).padding(.vertical, 6)
                .background(Palette.childColour(child.colourIndex), in: RoundedRectangle(cornerRadius: 3))
                .shadow(color: .black.opacity(0.14), radius: 1, y: 1)
                .rotationEffect(.degrees(-4))
                .environment(\.colorScheme, .light)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .padding(.trailing, 18).padding(.top, 20)
                .opacity(fresh ? 1 : 0)
                .accessibilityHidden(!fresh)
            Spacer(minLength: 0)
            cake(candles).frame(width: 300, height: 200)
            StampedWords(text: birthday.title, size: 28, seed: UInt64(birthday.months + 11))
                .padding(.horizontal, 20).padding(.vertical, 10)
                .background {
                    Rectangle().fill(Color(light: 0xFFFDF6, dark: 0x3A322B)).shadow(color: .black.opacity(0.16), radius: 1.5, y: 1)
                }
                .rotationEffect(.degrees(number.isMultiple(of: 2) ? 1.6 : -1.8))
                .padding(.top, 24)
            Text(birthday.note(name: child.displayName))
                .font(.system(.body, design: .rounded)).foregroundStyle(Palette.muted)
                .multilineTextAlignment(.center).padding(.horizontal, 36).padding(.top, 22)
            Spacer(minLength: 0)
            Button("Remove this page the book added") { asking = true }
                .font(.footnote).foregroundStyle(Palette.muted.opacity(0.9))
                .frame(minHeight: 44)
                .padding(.bottom, 6)
        }
        .confirmationDialog("Remove this page?", isPresented: $asking, titleVisibility: .visible) {
            Button("Remove page", role: .destructive) { birthday.remove(for: child); onRemove() }
            Button("Keep it", role: .cancel) {}
        } message: {
            Text("It will not come back on this iPhone.")
        }
        .onAppear {
            fresh = birthday.isNew(for: child)
            birthday.markSeen(for: child)
        }
    }

    private func crayon(_ colour: Color, _ width: CGFloat, _ build: (inout Path) -> Void) -> CrayonStroke {
        var path = Path(); build(&path)
        return CrayonStroke(path: path, colour: colour, width: width, paper: Palette.scrap)
    }

    /// Drawn on a board 300 wide and 200 tall.
    private func cake(_ candles: Int) -> some View {
        let gap = candles > 1 ? min(28.0, 132.0 / Double(candles - 1)) : 0
        let first = 150 - gap * Double(candles - 1) / 2
        let places = (0..<candles).map { first + gap * Double($0) }
        return ZStack {
            crayon(Crayon.pink, 8) { path in
                path.addRoundedRect(in: CGRect(x: 70, y: 110, width: 160, height: 66), cornerSize: CGSize(width: 14, height: 14))
                path.move(to: CGPoint(x: 78, y: 142))
                for x in stride(from: 78.0, to: 222, by: 24) { path.addQuadCurve(to: CGPoint(x: x + 24, y: 142), control: CGPoint(x: x + 12, y: 158)) }
            }
            crayon(Crayon.blue, candles > 8 ? 4 : 5) { path in
                for x in places { path.move(to: CGPoint(x: x, y: 106)); path.addLine(to: CGPoint(x: x, y: 68)) }
            }
            crayon(Crayon.yellow, candles > 8 ? 4 : 5) { path in
                for x in places {
                    path.move(to: CGPoint(x: x, y: 58)); path.addQuadCurve(to: CGPoint(x: x, y: 38), control: CGPoint(x: x + 8, y: 50))
                    path.addQuadCurve(to: CGPoint(x: x, y: 58), control: CGPoint(x: x - 8, y: 50))
                }
            }
            crayon(Crayon.brown, 5) { path in path.move(to: CGPoint(x: 46, y: 184)); path.addLine(to: CGPoint(x: 254, y: 184)) }
        }
        .accessibilityHidden(true)
    }
}
