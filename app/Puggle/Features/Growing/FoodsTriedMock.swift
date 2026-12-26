import SwiftUI

/// Mock-ups round the foods page, none of them in the app (Tom, 24 December 2026). With "-uitest 1":
/// "-debugFoods weeks" is the shelf by week, which Tom passed over for one shelf; "sheet" is every drawing;
/// "stickers" is the passport's page of foods as stickers, passed over for stamps (PassportFoods). "-debugFoodsChild 1" is the second child.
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

/// The passport's page of foods, as stickers.
struct PassportFoodsMock: View {
    @EnvironmentObject private var store: FamilyStore
    @ObservedObject var child: Child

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
                        FoodStickerMock(food: food, index: index)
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
