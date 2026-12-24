import SwiftUI

/// Mock-ups round the foods page, none of them in the app (Tom, 24 December 2026). With "-uitest 1":
/// "-debugFoods weeks" is the shelf by week, which Tom passed over for one shelf; "sheet" is every drawing;
/// "stamps" and "stickers" are the two ways foods could join the passport. "-debugFoodsChild 1" is the second child.
struct FoodsByWeekMock: View {
    @EnvironmentObject private var store: FamilyStore
    let child: Child

    var body: some View {
        let weeks = Dictionary(grouping: store.foodsTried(for: child)) { Calendar.current.dateInterval(of: .weekOfYear, for: $0.first)?.start ?? $0.first }
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("Foods \(child.displayName)\nhas tried").displayFont(32)
                ForEach(weeks.keys.sorted(by: >), id: \.self) { week in
                    SquiggleLabel("Week of \(week.formatted(.dateTime.day().month(.wide)))")
                    FoodShelf(child: child, foods: weeks[week] ?? [])
                }
            }
            .padding(16)
        }
        .background(Palette.sand)
        .foregroundStyle(Palette.ink)
    }
}

/// A food as an ink stamp: one of the brand's shapes, the food in one colour, its name and the day.
struct FoodStampMock: View {
    let food: TriedFood
    let index: Int
    var side: CGFloat = 118
    @Environment(\.colorScheme) private var scheme
    private static let inks: [Ink] = [.green, .purple, .red, .teal, .pink, .blue, .orange]

    var body: some View {
        let ink = Self.inks[index % Self.inks.count].colour
        // A name on two lines needs one of the squarer shapes.
        let shape = "shape-" + (food.name.contains(" ") ? ["soft-square", "pebble"] : ["blossom", "quatrefoil"])[index % 2]
        ZStack {
            Image(shape).resizable().scaledToFit().foregroundStyle(StampClear<Rectangle>.page.opacity(0.75)).blur(radius: 3)
            // The outline: the shape with a smaller one cut out of it.
            ZStack {
                Image(shape).resizable().scaledToFit()
                Image(shape).resizable().scaledToFit().scaleEffect(0.95).blendMode(.destinationOut)
            }
            .compositingGroup()
            .foregroundStyle(ink)
            VStack(spacing: 1) {
                // The drawing as ink: its darker parts print, its lighter ones are left as paper.
                ZStack {
                    ink
                    FoodDrawing(food.name).grayscale(1).brightness(-0.34).contrast(1.9).blendMode(scheme == .dark ? .multiply : .screen)
                }
                .compositingGroup()
                .mask { FoodDrawing(food.name) }
                .frame(width: side * 0.5, height: side * 0.5)
                .padding(.top, -side * 0.09).padding(.bottom, -side * 0.075)
                Text(food.name).font(.system(size: side * 0.072, weight: .heavy)).textCase(.uppercase).tracking(0.3)
                    .lineLimit(2).multilineTextAlignment(.center).minimumScaleFactor(0.7).frame(width: side * 0.54)
                Text(food.first.formatted(.dateTime.day().month(.abbreviated))).font(.system(size: side * 0.068, weight: .semibold)).textCase(.uppercase)
            }
            .foregroundStyle(ink)
        }
        .frame(width: side, height: side)
        .rotationEffect(.degrees(Double(index * 37 % 15) - 7))
    }
}

/// A food as a sticker: the same shape die-cut with a white edge, the food in full colour.
struct FoodStickerMock: View {
    let food: TriedFood
    let index: Int
    var side: CGFloat = 122

    var body: some View {
        let shape = "shape-" + ["soft-square", "blossom", "soft-hexagon", "quatrefoil", "pebble"][index % 5]
        ZStack {
            StickerView(style: StickerStyle(shape: shape, foil: nil, colour: FoodPlate.rim(for: food.name)), size: side)
            FoodDrawing(food.name).frame(width: side * 0.8, height: side * 0.8)
        }
        .rotationEffect(.degrees(Double(index * 37 % 15) - 7))
    }
}

/// The passport's page of foods, after its page of firsts.
struct PassportFoodsMock: View {
    @EnvironmentObject private var store: FamilyStore
    @ObservedObject var child: Child
    let stickers: Bool

    var body: some View {
        let foods = Array(store.foodsTried(for: child).reversed().prefix(12))
        ZStack {
            RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Palette.scrap).shadow(color: .black.opacity(0.24), radius: 8, y: 5)
            PassportBackdrop(scene: 1 - Int(child.colourIndex) % 2, number: 2, mark: child.medallion, name: child.displayName, ink: child.colourIndex, gutter: 14)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            VStack(alignment: .trailing, spacing: 0) {
                Text("\(child.displayName)'s foods").font(.footnote.weight(.semibold)).textCase(.uppercase).tracking(2)
                    .foregroundStyle(Palette.muted).padding(.trailing, 8).padding(.bottom, 14)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 3), spacing: 12) {
                    ForEach(Array(foods.enumerated()), id: \.element.id) { index, food in
                        Group {
                            if stickers { FoodStickerMock(food: food, index: index) } else { FoodStampMock(food: food, index: index) }
                        }
                        .frame(height: 112)
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(.leading, 28).padding(.trailing, 16).padding(.top, 27)
        }
        .padding(.horizontal, 12).padding(.vertical, 80)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Palette.sand)
    }
}

/// Every drawing together, for checking them.
struct FoodDrawingsSheet: View {
    private let names = ["Pumpkin", "Banana", "Avocado", "Sweet potato", "Pear", "Porridge", "Carrot", "Toast", "Egg", "Cereal", "Yoghurt", "Berries",
                         "Sandwich", "Cheese sandwich", "Pasta", "Rice", "Soup", "Bread", "Fish", "Peas", "Chicken", "Spaghetti", "Fritters", "Vegetables", "Cheese",
                         "Apple", "Orange", "Strawberry", "Mango", "Watermelon", "Tomato", "Broccoli", "Corn", "Cucumber", "Potato", "Beans", "Green beans", "Peanut butter", "Mince", "Papaya"]
    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 5), spacing: 6) {
            ForEach(names, id: \.self) { name in
                VStack(spacing: 1) { FoodPlate(name: name).aspectRatio(1, contentMode: .fit); Text(name).font(.system(size: 9)).lineLimit(1) }
            }
        }
        .padding(8).frame(maxHeight: .infinity).background(Palette.paper).foregroundStyle(Palette.ink)
    }
}
