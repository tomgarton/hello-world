import SwiftUI

/// The passport's pages of foods, after its pages of firsts (Tom, 24 December 2026: "Stamps", over a page of
/// stickers, which is kept as "-debugFoods stickers"). Twelve small ink stamps to a page in the order the foods
/// were first had. "First food" stays the large stamp among the firsts. Tapping one opens that food.
struct PassportFoodsPage: View {
    static let toAPage = 12

    /// The foods on this page, the oldest first.
    let foods: [TriedFood]
    /// How many foods come on the pages before, so a stamp keeps its ink and shape from page to page.
    var from = 0
    var open: (TriedFood) -> Void = { _ in }

    static func pages(_ count: Int) -> Int { (count + toAPage - 1) / toAPage }

    var body: some View {
        GeometryReader { area in
            let across = area.size.width / 3, down = min(area.size.height / 4, across * 1.22)
            // The shapes keep room round them in their pictures, so a stamp may be larger than its place.
            let side = min(across * 1.17, down * 1.15)
            ForEach(Array(foods.enumerated()), id: \.element.id) { place, food in
                let index = from + place
                Button { open(food) } label: {
                    FoodStamp(food: food, index: index, side: side)
                        .contentShape(Rectangle().inset(by: side * 0.08))
                }
                .buttonStyle(.plain)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(food.name), first had \(food.first.formatted(.dateTime.day().month(.wide).year()))")
                .accessibilityAddTraits(.isButton)
                .accessibilityHint("Opens this food")
                // Pressed by hand: each a little off its place, never the same way twice in a row.
                .position(x: across * (CGFloat(place % 3) + 0.5) + CGFloat(index * 53 % 7) - 3,
                          y: down * (CGFloat(place / 3) + 0.5) + CGFloat(index * 31 % 9) - 4)
            }
        }
    }
}

/// A food as an ink stamp: one of the brand's shapes, the food in one colour, its name and the day.
struct FoodStamp: View {
    let food: TriedFood
    let index: Int
    var side: CGFloat = 118
    @Environment(\.colorScheme) private var scheme
    private static let inks: [Ink] = [.green, .purple, .red, .teal, .pink, .blue, .orange]

    var body: some View {
        let ink = Self.inks[index % Self.inks.count].colour
        // A name on two lines needs one of the squarer shapes.
        let shape = "shape-" + (food.name.contains(" ") ? ["soft-square", "pebble"] : ["blossom", "quatrefoil"])[index % 2]
        let wear = StampWear(seed: UInt64(index + 3) &* 2_654_435_761 &+ 11, gentle: true)
        ZStack {
            Image(shape).resizable().scaledToFit().foregroundStyle(StampClear<Rectangle>.page.opacity(0.75)).blur(radius: 3)
            // The outline: the shape with a smaller one cut out of it, worn as the other stamps are.
            ZStack {
                Image(shape).resizable().scaledToFit()
                Image(shape).resizable().scaledToFit().scaleEffect(0.95).blendMode(.destinationOut)
            }
            .compositingGroup()
            .foregroundStyle(ink)
            .mask { StampWearMask(wear: wear) }
            VStack(spacing: 1) {
                picture(ink)
                    .frame(width: side * 0.5, height: side * 0.5)
                    .padding(.top, -side * 0.09).padding(.bottom, -side * 0.075)
                // The words are left whole, as on the other stamps.
                Text(food.name).font(.system(size: side * 0.076, weight: .heavy)).textCase(.uppercase).tracking(0.3)
                    .lineLimit(2).multilineTextAlignment(.center).minimumScaleFactor(0.7).frame(width: side * 0.57)
                Text(food.first.formatted(.dateTime.day().month(.abbreviated))).font(.system(size: side * 0.07, weight: .semibold)).textCase(.uppercase)
            }
            .foregroundStyle(ink)
        }
        .frame(width: side, height: side)
        .rotationEffect(.degrees(Double(index * 37 % 15) - 7))
    }

    /// The drawing as ink: its darker parts print, its lighter ones are left as paper.
    @ViewBuilder private func picture(_ ink: Color) -> some View {
        let drawing = FoodDrawing(food.name)
        if drawing.foods.isEmpty {
            Image("icon-solids-plain").resizable().renderingMode(.template).scaledToFit().padding(side * 0.1).foregroundStyle(ink)
        } else {
            ZStack {
                ink
                let tones = drawing.grayscale(1).brightness(-0.34).contrast(1.9)
                // On dark paper the ink is the bright part, so the tones are turned about.
                if scheme == .dark { tones.colorInvert().blendMode(.multiply) } else { tones.blendMode(.screen) }
            }
            .compositingGroup()
            .mask { drawing }
        }
    }
}
