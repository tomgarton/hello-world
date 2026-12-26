import SwiftUI

/// The foods the app can draw, found by name in what a parent typed. All drawn here in code, in flat colour.
/// A drawing never shows milk, egg or nuts that were not logged: the toast has no butter, the porridge no
/// topping, and a sandwich has cheese only if it is a cheese sandwich.
enum DrawnFood: CaseIterable {
    case pumpkin, banana, avocado, sweetPotato, pear, porridge, carrot, toast, egg, cereal, yoghurt, berries
    case sandwich, cheeseSandwich, pasta, rice, soup, bread, fish, peas, chicken, spaghetti, fritters, vegetables, cheese
    case apple, orange, strawberry, mango, watermelon, tomato, broccoli, corn, cucumber, potato, beans, nutButter, meat, greenBeans

    /// Longer names first, so "sweet potato" is not read as a potato. Whole words only (a plural is the same
    /// word), so "eggplant" is not an egg and "pineapple" is not an apple.
    private static let words: [(String, DrawnFood)] = [
        ("sweet potato", .sweetPotato), ("sweet potatoes", .sweetPotato), ("kumara", .sweetPotato), ("butternut", .pumpkin), ("pumpkin", .pumpkin),
        ("peanut butter", .nutButter), ("almond butter", .nutButter), ("nut butter", .nutButter), ("peanut", .nutButter),
        ("cheese sandwich", .cheeseSandwich), ("sandwich", .sandwich), ("banana", .banana), ("avocado", .avocado), ("avo", .avocado),
        ("spaghetti", .spaghetti), ("fritter", .fritters), ("porridge", .porridge), ("oat", .porridge), ("cereal", .cereal),
        ("weet-bix", .cereal), ("weetbix", .cereal), ("yoghurt", .yoghurt), ("yogurt", .yoghurt), ("vegetable", .vegetables), ("veg", .vegetables), ("veggie", .vegetables),
        ("chicken", .chicken), ("carrot", .carrot), ("cheese", .cheese), ("toast", .toast), ("pasta", .pasta), ("bread", .bread),
        ("strawberry", .strawberry), ("strawberries", .strawberry), ("blueberry", .berries), ("blueberries", .berries), ("raspberry", .berries),
        ("raspberries", .berries), ("berries", .berries), ("fruit", .berries), ("soup", .soup), ("rice", .rice), ("fish", .fish), ("salmon", .fish), ("tuna", .fish),
        ("green bean", .greenBeans), ("chickpea", .beans), ("lentil", .beans), ("bean", .beans), ("pea", .peas), ("pear", .pear), ("egg", .egg),
        ("apple", .apple), ("orange", .orange), ("mandarin", .orange), ("mango", .mango), ("mangoes", .mango), ("watermelon", .watermelon), ("tomato", .tomato), ("tomatoes", .tomato),
        ("broccoli", .broccoli), ("corn", .corn), ("sweetcorn", .corn), ("cucumber", .cucumber), ("potato", .potato), ("potatoes", .potato),
        ("beef", .meat), ("mince", .meat), ("lamb", .meat), ("meatball", .meat)]

    /// Up to two foods named in what was typed, in the order they were said.
    static func named(in text: String) -> [DrawnFood] {
        var rest = text.lowercased()
        var found: [(at: Int, food: DrawnFood)] = []
        for (word, food) in words {
            guard let range = rest.range(of: "(?<![a-z])\(word)s?(?![a-z])", options: .regularExpression) else { continue }
            let at = rest.distance(from: rest.startIndex, to: range.lowerBound)
            // Blanked out letter for letter, so the places of the others stay true.
            rest.replaceSubrange(range, with: String(repeating: " ", count: rest.distance(from: range.lowerBound, to: range.upperBound)))
            if !found.contains(where: { $0.food == food }) { found.append((at, food)) }
        }
        return Array(found.sorted { $0.at < $1.at }.map(\.food).prefix(2))
    }

    /// Served in a bowl, filling it, rather than sitting on the plate.
    var fills: Bool { [.porridge, .soup, .yoghurt, .cereal].contains(self) }
}

/// The food itself, one or two together, on nothing.
struct FoodDrawing: View {
    let foods: [DrawnFood]

    init(_ name: String) { foods = DrawnFood.named(in: name) }

    var body: some View {
        Canvas { context, size in
            var c = context
            c.scaleBy(x: size.width / 100, y: size.height / 100)
            if let bowl = foods.first(where: \.fills) {
                // The bowl it is served in.
                c.fill(Self.oval(50, 52, 35, 34.5), with: Self.col(0x3A2A20, 0.12)); c.fill(Self.oval(50, 50, 34.5, 34), with: Self.col(0xE4DAC5))
                Self.draw(bowl, &c)
                for food in foods where food != bowl { c.drawLayer { l in Self.place(&l, x: 50, y: 50, scale: 0.5); Self.draw(food, &l) } }
            } else if foods.count == 1 {
                c.drawLayer { l in Self.place(&l, x: 50, y: 50, scale: 0.98); Self.draw(foods[0], &l) }
            } else if foods.count > 1 {
                c.drawLayer { l in Self.place(&l, x: 38, y: 43, scale: 0.68); Self.draw(foods[0], &l) }
                c.drawLayer { l in Self.place(&l, x: 62, y: 60, scale: 0.62); Self.draw(foods[1], &l) }
            }
        }
        .accessibilityHidden(true)
    }

    private static func place(_ c: inout GraphicsContext, x: Double, y: Double, scale: Double) {
        c.translateBy(x: x, y: y); c.scaleBy(x: scale, y: scale); c.translateBy(x: -50, y: -50)
    }

    private static func col(_ hex: UInt32, _ opacity: Double = 1) -> GraphicsContext.Shading { .color(Color(hex: hex).opacity(opacity)) }
    private static func oval(_ x: Double, _ y: Double, _ rx: Double, _ ry: Double, turn: Double = 0) -> Path {
        Path(ellipseIn: CGRect(x: -rx, y: -ry, width: rx * 2, height: ry * 2))
            .applying(CGAffineTransform(rotationAngle: turn * .pi / 180).concatenating(CGAffineTransform(translationX: x, y: y)))
    }
    private static func round(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ r: Double, turn: Double = 0) -> Path {
        Path(roundedRect: CGRect(x: -w / 2, y: -h / 2, width: w, height: h), cornerRadius: r, style: .continuous)
            .applying(CGAffineTransform(rotationAngle: turn * .pi / 180).concatenating(CGAffineTransform(translationX: x, y: y)))
    }
    private static func line(_ points: [(Double, Double)], bend: (Double, Double)? = nil) -> Path {
        Path { p in
            p.move(to: CGPoint(x: points[0].0, y: points[0].1))
            for q in points.dropFirst() {
                if let bend { p.addQuadCurve(to: CGPoint(x: q.0, y: q.1), control: CGPoint(x: bend.0, y: bend.1)) } else { p.addLine(to: CGPoint(x: q.0, y: q.1)) }
            }
        }
    }
    private static func pen(_ width: Double) -> StrokeStyle { StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round) }

    // MARK: Plates

    /// Sixteen scallops round a disc, as one outline.
    private static func scallops(_ r: Double, disc: Double) -> Path {
        var edge = oval(50, 50, disc, disc)
        for i in 0..<16 {
            let a = Double(i) / 16 * 2 * .pi
            edge.addPath(oval(50 + cos(a) * 40, 50 + sin(a) * 40, r, r))
        }
        return edge
    }

    fileprivate static func plate(_ c: inout GraphicsContext, _ pattern: Int) {
        let rims: [UInt32] = [0x7FA3C9, 0xD98B73, 0x84AE8E, 0xA594CF, 0xD0A24E]
        let rim = rims[pattern]
        if pattern == 1 || pattern == 3 {
            // A scalloped edge on two of them. The shadow is the plate's own outline a little lower: a round one
            // showed as grey between the scallops (Tom, 26 December 2026).
            let edge = scallops(8.3, disc: 42)
            c.fill(edge.offsetBy(dx: 0, dy: 1.6), with: col(0x3A2A20, 0.12))
            c.fill(edge, with: col(0xFFFDF8))
            c.fill(edge, with: col(rim, 0.75))
            c.fill(scallops(6.9, disc: 40.9), with: col(0xFFFDF8))
        } else {
            c.fill(oval(50, 52.5, 47, 46), with: col(0x3A2A20, 0.12))
            c.fill(oval(50, 50, 47, 47), with: col(0xFFFDF8))
        }
        switch pattern {
        case 0: // fine lines round the rim
            for i in 0..<48 {
                let a = Double(i) / 48 * 2 * .pi
                c.stroke(line([(50 + cos(a) * 37.5, 50 + sin(a) * 37.5), (50 + cos(a) * 43.5, 50 + sin(a) * 43.5)]), with: col(rim), style: pen(1.5))
            }
        case 2: // two rings
            c.stroke(oval(50, 50, 43.5, 43.5), with: col(rim), lineWidth: 2.6)
            c.stroke(oval(50, 50, 39.5, 39.5), with: col(rim, 0.6), lineWidth: 1)
        case 4: // spots
            for i in 0..<20 {
                let a = Double(i) / 20 * 2 * .pi
                c.fill(oval(50 + cos(a) * 41.2, 50 + sin(a) * 41.2, 2.4, 2.4), with: col(rim))
            }
        default: break
        }
        c.fill(oval(50, 50, 34.5, 34.5), with: col(0xF3EDE0))
        c.fill(oval(50, 51, 33, 32.8), with: col(0xFAF6EC))
    }

    // MARK: Foods

    private static func draw(_ food: DrawnFood, _ c: inout GraphicsContext) {
        switch food {
        case .pumpkin:
            c.fill(oval(50, 72, 25, 5), with: col(0x3A2A20, 0.1))
            for (x, rx, tone) in [(33.0, 11.0, 0xD9772B), (67, 11, 0xD9772B), (41, 12, 0xE88A35), (59, 12, 0xE88A35), (50, 11, 0xF29C47)] as [(Double, Double, UInt32)] {
                c.fill(oval(x, 55, rx, 18), with: col(tone))
            }
            c.fill(oval(46.5, 47, 2, 5, turn: 8), with: col(0xFFFFFF, 0.35))
            c.stroke(line([(50, 39), (54, 28)], bend: (49, 32)), with: col(0x6E8B4A), style: pen(5))
            c.stroke(line([(51, 36), (64, 33)], bend: (59, 40)), with: col(0x86A65C), style: pen(2))
        case .banana:
            c.fill(oval(52, 71, 24, 4), with: col(0x3A2A20, 0.1))
            let b = Path { p in
                p.move(to: CGPoint(x: 25, y: 43)); p.addQuadCurve(to: CGPoint(x: 75, y: 41), control: CGPoint(x: 49, y: 69))
                p.addQuadCurve(to: CGPoint(x: 70, y: 57), control: CGPoint(x: 77, y: 50))
                p.addQuadCurve(to: CGPoint(x: 25, y: 43), control: CGPoint(x: 41, y: 85)); p.closeSubpath()
            }
            c.fill(b, with: col(0xF5CE4E)); c.stroke(b, with: col(0xF5CE4E), style: pen(4))
            c.stroke(line([(29, 49), (69, 54)], bend: (47, 74)), with: col(0xDDAE33), style: pen(2))
            c.stroke(line([(75, 41), (77, 33)]), with: col(0xA8853A), style: pen(5))
            c.fill(oval(24.5, 43, 2.6, 2.6), with: col(0x7A5C2C))
        case .avocado:
            let body = Path { p in
                p.move(to: CGPoint(x: 50, y: 26)); p.addCurve(to: CGPoint(x: 70, y: 58), control1: CGPoint(x: 60, y: 26), control2: CGPoint(x: 70, y: 44))
                p.addCurve(to: CGPoint(x: 30, y: 58), control1: CGPoint(x: 70, y: 82), control2: CGPoint(x: 30, y: 82))
                p.addCurve(to: CGPoint(x: 50, y: 26), control1: CGPoint(x: 30, y: 44), control2: CGPoint(x: 40, y: 26))
            }
            c.fill(oval(50, 76, 20, 4), with: col(0x3A2A20, 0.1))
            c.stroke(body, with: col(0x4C6B3A), style: pen(5)); c.fill(body, with: col(0xA9C46C))
            c.drawLayer { l in place(&l, x: 50, y: 52, scale: 0.78); l.fill(body, with: col(0xE4E6A0)) }
            c.fill(oval(50, 60, 9.5, 10), with: col(0x8A5A34)); c.fill(oval(47, 56.5, 2.6, 3.4, turn: 25), with: col(0xC08B5C))
        case .sweetPotato:
            c.fill(oval(50, 68, 26, 4), with: col(0x3A2A20, 0.1))
            c.fill(oval(47, 47, 25, 11, turn: -18), with: col(0xA8584A))
            for (x, y, r) in [(32.0, 52.0, 1.6), (44, 44, 1.4), (55, 45, 1.6), (62, 38, 1.2)] { c.fill(oval(x, y, r, 0.8, turn: -18), with: col(0x7E3D34)) }
            for (x, y) in [(43.0, 62.0), (60, 60)] {
                c.fill(oval(x, y, 11.5, 9), with: col(0xA8584A)); c.fill(oval(x, y - 0.6, 10, 7.6), with: col(0xF0934A))
                c.stroke(oval(x, y - 0.6, 6, 4.2), with: col(0xF7B277), lineWidth: 1.4)
            }
        case .pear:
            c.fill(oval(50, 76, 18, 4), with: col(0x3A2A20, 0.1))
            let body = Path { p in
                p.move(to: CGPoint(x: 50, y: 31)); p.addCurve(to: CGPoint(x: 68, y: 61), control1: CGPoint(x: 62, y: 31), control2: CGPoint(x: 56, y: 47))
                p.addCurve(to: CGPoint(x: 32, y: 61), control1: CGPoint(x: 74, y: 82), control2: CGPoint(x: 26, y: 82))
                p.addCurve(to: CGPoint(x: 50, y: 31), control1: CGPoint(x: 44, y: 47), control2: CGPoint(x: 38, y: 31))
            }
            c.fill(body, with: col(0xB9CB5B)); c.fill(oval(59, 62, 6, 10, turn: -12), with: col(0xD6B457, 0.45))
            c.fill(oval(41, 57, 2.4, 6, turn: 14), with: col(0xFFFFFF, 0.4))
            c.stroke(line([(50, 32), (53, 22)], bend: (50, 27)), with: col(0x7A5C38), style: pen(3))
            c.fill(oval(60, 26, 7.5, 3.2, turn: -20), with: col(0x7FA052))
        case .porridge:
            c.fill(oval(50, 50.5, 31, 30.5), with: col(0xEAD9B5)); c.stroke(oval(50, 50, 24, 22), with: col(0xDCC69A), lineWidth: 1.6)
            for (x, y, t) in [(36.0, 40.0, 20.0), (62, 36, -30), (68, 55, 60), (34, 60, -20), (58, 68, 15), (45, 71, 50), (47, 32, 0), (71, 44, 10)] {
                c.fill(oval(x, y, 3.2, 1.8, turn: t), with: col(0xF6EBD2))
            }
            // Plain: a drawing never shows something that was not logged.
            c.stroke(line([(39, 47), (61, 52)], bend: (52, 36)), with: col(0xF9F1DE), style: pen(4))
            c.stroke(line([(43, 61), (60, 60)], bend: (52, 67)), with: col(0xD8C091), style: pen(1.8))
        case .carrot:
            c.fill(oval(50, 71, 25, 4), with: col(0x3A2A20, 0.1))
            for (dy, tone) in [(0.0, 0xE07B2E), (13.0, 0xEE8F3F)] as [(Double, UInt32)] {
                let k = Path { p in
                    p.move(to: CGPoint(x: 71, y: 39 + dy)); p.addQuadCurve(to: CGPoint(x: 26, y: 57 + dy), control: CGPoint(x: 44, y: 40 + dy))
                    p.addQuadCurve(to: CGPoint(x: 74, y: 51 + dy), control: CGPoint(x: 52, y: 62 + dy)); p.closeSubpath()
                }
                c.fill(k, with: col(tone)); c.stroke(k, with: col(tone), style: pen(4))
                for x in [44.0, 55, 65] { c.stroke(line([(x, 46 + dy - (x - 44) * 0.12), (x + 1.5, 51 + dy - (x - 44) * 0.12)]), with: col(0xBF611D, 0.7), style: pen(1.4)) }
                for t in [-34.0, -8, 16] { c.fill(oval(79, 41 + dy + t * 0.16, 6.5, 2, turn: t), with: col(0x6F9A4C)) }
            }
        case .toast, .bread:
            c.fill(oval(50, 73, 23, 4), with: col(0x3A2A20, 0.1))
            let slice = Path { p in
                p.addPath(round(50, 54, 42, 36, 7)); p.addPath(oval(38, 39, 12, 9.5)); p.addPath(oval(62, 39, 12, 9.5)); p.addPath(round(50, 40, 24, 16, 2))
            }
            c.fill(slice, with: col(0xB97A3F))
            c.drawLayer { l in place(&l, x: 50, y: 50.6, scale: 0.85); l.fill(slice, with: col(food == .toast ? 0xE9B76F : 0xF3DDB0)) }
            if food == .toast { for x in [41.0, 50, 59] { c.stroke(line([(x, 43), (x, 62)]), with: col(0xCB8F48), style: pen(3)) } }
        case .egg:
            c.fill(oval(50, 54, 26, 21, turn: -8), with: col(0x3A2A20, 0.08))
            c.fill(oval(46, 49, 22, 18, turn: 14), with: col(0xFFFFFF)); c.fill(oval(58, 55, 17, 14, turn: -20), with: col(0xFFFFFF))
            c.fill(oval(50, 50, 10, 9.6), with: col(0xF6B738)); c.fill(oval(46.5, 46.5, 2.6, 1.8, turn: -30), with: col(0xFFFFFF, 0.6))
        case .cereal:
            c.fill(oval(50, 50.5, 31, 30.5), with: col(0xFFFFFF))
            for (x, y, t) in [(41.0, 43.0, -12.0), (60, 55, 10)] {
                c.fill(round(x, y, 27, 18, 7, turn: t), with: col(0xB9803F)); c.fill(round(x, y - 1, 24, 14, 6, turn: t), with: col(0xCE9853))
                for d in [-7.0, 0, 7] { c.stroke(line([(x + d - 1.5, y - 5), (x + d + 1.5, y + 4)]), with: col(0xAA7236), style: pen(1.5)) }
            }
        case .yoghurt:
            c.fill(oval(50, 50.5, 31, 30.5), with: col(0xFFFFFF)); c.fill(oval(50, 52, 27, 26), with: col(0xF7EFE6))
            c.stroke(line([(30, 44), (70, 46)], bend: (52, 28)), with: col(0xFFFFFF), style: pen(5))
        case .berries:
            for (x, y, r, tone) in [(34.0, 46.0, 11.0, 0x5A6BA8), (56, 38, 11, 0xD24B52), (64, 58, 11, 0x6B7CBB), (44, 64, 12, 0xDF6066)] as [(Double, Double, Double, UInt32)] {
                c.fill(oval(x, y, r, r), with: col(tone)); c.fill(oval(x - r * 0.3, y - r * 0.35, r * 0.26, r * 0.18, turn: -30), with: col(0xFFFFFF, 0.55))
            }
        case .sandwich, .cheeseSandwich:
            c.fill(oval(50, 72, 27, 4), with: col(0x3A2A20, 0.1))
            func wedge(_ y: Double) -> Path { Path { p in p.move(to: CGPoint(x: 24, y: y)); p.addLine(to: CGPoint(x: 76, y: y)); p.addLine(to: CGPoint(x: 50, y: y - 26)); p.closeSubpath() } }
            let filling: UInt32 = food == .cheeseSandwich ? 0xF6C445 : 0xA9C878
            for (y, tone) in [(68.0, 0xB97A3F), (66, 0xF3DDB0), (60, filling), (56, 0x8DB35F), (53, 0xB97A3F), (51, 0xF6E3BB)] as [(Double, UInt32)] {
                c.fill(wedge(y), with: col(tone)); c.stroke(wedge(y), with: col(tone), style: pen(5))
            }
        case .pasta:
            for (x, y, t) in [(36.0, 42.0, 35.0), (55, 37, -20), (66, 51, 60), (45, 54, 5), (59, 64, -35), (38, 65, -60), (51, 47, 80)] {
                c.fill(round(x, y, 21, 9, 3.5, turn: t), with: col(0xE9B95A))
                c.stroke(round(x, y, 21, 9, 3.5, turn: t), with: col(0xC98F36), lineWidth: 1)
                let a = t * .pi / 180
                c.stroke(line([(x - cos(a) * 6, y - sin(a) * 6), (x + cos(a) * 6, y + sin(a) * 6)]), with: col(0xF7D88C), style: pen(1.8))
            }
        case .rice:
            c.fill(oval(50, 56, 25, 19), with: col(0xE6DEC9)); c.fill(oval(50, 53, 24, 18), with: col(0xFFFFFF))
            for i in 0..<30 {
                let a = Double(i) * 2.4, r = 3.6 * Double(i).squareRoot()
                c.fill(oval(50 + cos(a) * r, 53 + sin(a) * r * 0.74, 2.8, 1.2, turn: Double(i * 47 % 180)), with: col(0xDDD3BA))
            }
        case .soup:
            c.fill(oval(50, 50.5, 31, 30.5), with: col(0xDC7A3C)); c.fill(oval(50, 51.5, 28, 27), with: col(0xE8904E))
            c.stroke(line([(34, 47), (66, 52)], bend: (52, 34)), with: col(0xF2A96C), style: pen(3.4))
            for (x, y, t) in [(42.0, 62.0, 20.0), (60, 64, -30), (55, 40, 10)] { c.fill(oval(x, y, 4, 2, turn: t), with: col(0x7FA052)) }
        case .fish:
            c.fill(oval(50, 67, 25, 4), with: col(0x3A2A20, 0.1))
            let tail = Path { p in p.move(to: CGPoint(x: 66, y: 51)); p.addLine(to: CGPoint(x: 80, y: 40)); p.addQuadCurve(to: CGPoint(x: 80, y: 62), control: CGPoint(x: 74, y: 51)); p.closeSubpath() }
            c.fill(tail, with: col(0x6F9AB5)); c.stroke(tail, with: col(0x6F9AB5), style: pen(3))
            c.fill(oval(46, 51, 25, 13.5), with: col(0x8DB5CC)); c.fill(oval(45, 55, 20, 7), with: col(0xC4DCE6))
            c.stroke(line([(34, 41), (34, 61)], bend: (40, 51)), with: col(0x5F89A3), style: pen(1.6))
            for x in [46.0, 54, 62] { c.stroke(line([(x, 46), (x, 54)], bend: (x + 4, 50)), with: col(0x6F9AB5), style: pen(1.4)) }
            c.fill(oval(28.5, 48, 1.9, 1.9), with: col(0x3A2A20))
        case .peas:
            for (x, y) in [(38.0, 44.0), (50, 39), (62, 45), (33, 56), (45, 53), (57, 56), (68, 57), (40, 66), (52, 67), (63, 67)] {
                c.fill(oval(x, y, 7.2, 7.2), with: col(0x6F9F4A)); c.fill(oval(x, y - 0.6, 6.2, 6.2), with: col(0x8DBB62)); c.fill(oval(x - 2, y - 2.6, 1.7, 1.2), with: col(0xFFFFFF, 0.5))
            }
        case .chicken:
            c.fill(oval(50, 74, 24, 4), with: col(0x3A2A20, 0.1))
            // The bone, edged so it shows on a pale plate, then the drumstick, wide at the top and narrow at the bone.
            for (wide, tone) in [(3.0, 0xCDB98F), (0, 0xFFF8E8)] as [(Double, UInt32)] {
                c.stroke(line([(58, 60), (72, 71)]), with: col(tone), style: pen(5.5 + wide))
                c.fill(oval(75, 69, 4.2 + wide / 2, 4.2 + wide / 2), with: col(tone)); c.fill(oval(70.5, 75, 4.2 + wide / 2, 4.2 + wide / 2), with: col(tone))
            }
            let leg = Path { p in
                p.move(to: CGPoint(x: 65, y: 63)); p.addCurve(to: CGPoint(x: 46, y: 27), control1: CGPoint(x: 66, y: 46), control2: CGPoint(x: 62, y: 28))
                p.addCurve(to: CGPoint(x: 27, y: 48), control1: CGPoint(x: 33, y: 26), control2: CGPoint(x: 25, y: 36))
                p.addCurve(to: CGPoint(x: 60, y: 68), control1: CGPoint(x: 29, y: 64), control2: CGPoint(x: 46, y: 68)); p.closeSubpath()
            }
            c.fill(leg, with: col(0xB8703A)); c.stroke(leg, with: col(0xB8703A), style: pen(3))
            c.drawLayer { l in place(&l, x: 48.5, y: 48.5, scale: 0.84); l.fill(leg, with: col(0xD08B4C)) }
            c.fill(oval(39, 38, 6, 2.8, turn: -42), with: col(0xF3C594, 0.85))
        case .spaghetti:
            for i in 0..<7 {
                let r = 7.0 + Double(i) * 3.2
                c.stroke(oval(50 + Double(i % 3 - 1) * 1.6, 53 + Double(i % 2), r, r * 0.78, turn: Double(i * 25)), with: col(i % 2 == 0 ? 0xECC36B : 0xDDAE52), lineWidth: 2.8)
            }
            c.fill(oval(50, 47, 14, 10, turn: -6), with: col(0xC8452F)); c.fill(oval(46, 44, 7, 4.6), with: col(0xDC6248))
            c.fill(oval(55, 41, 5.4, 2.4, turn: -35), with: col(0x6F9A4C))
        case .fritters:
            c.fill(oval(50, 71, 25, 5), with: col(0x3A2A20, 0.1))
            for (x, y) in [(38.0, 58.0), (62, 59), (50, 45)] {
                c.fill(oval(x, y + 2, 15.5, 11.5), with: col(0xAA7230)); c.fill(oval(x, y, 15.5, 11.5), with: col(0xDDA24C))
                for (dx, dy, tone) in [(-6.0, -2.0, 0x6F9A4C), (4, 3, 0xE8833A), (6, -4, 0x6F9A4C), (-2, 4, 0xF6D560)] as [(Double, Double, UInt32)] { c.fill(oval(x + dx, y + dy, 2.4, 1.6, turn: 25), with: col(tone)) }
            }
        case .vegetables:
            for (x, y) in [(37.0, 43.0), (62, 62)] {
                c.stroke(line([(x, y + 4), (x, y + 15)]), with: col(0xA9C46C), style: pen(6))
                for (dx, dy, r) in [(-8.0, 0.0, 7.0), (8, 0, 7), (0, -5, 8.5), (0, 3, 7)] { c.fill(oval(x + dx, y + dy, r, r), with: col(dy < 0 ? 0x6F9A4C : 0x5F8A40)) }
            }
            for (x, y) in [(62.0, 40.0), (38, 66)] { c.fill(oval(x, y, 9, 8.4), with: col(0xE07B2E)); c.fill(oval(x, y, 5.6, 5), with: col(0xF5A765)) }
        case .cheese:
            c.fill(oval(50, 70, 24, 4), with: col(0x3A2A20, 0.1))
            let side = Path { p in p.move(to: CGPoint(x: 27, y: 50)); p.addLine(to: CGPoint(x: 74, y: 50)); p.addLine(to: CGPoint(x: 74, y: 66)); p.addLine(to: CGPoint(x: 27, y: 66)); p.closeSubpath() }
            let top = Path { p in p.move(to: CGPoint(x: 27, y: 50)); p.addLine(to: CGPoint(x: 66, y: 34)); p.addQuadCurve(to: CGPoint(x: 74, y: 50), control: CGPoint(x: 74, y: 40)); p.closeSubpath() }
            c.fill(side, with: col(0xF0B93C)); c.stroke(side, with: col(0xF0B93C), style: pen(3)); c.fill(top, with: col(0xF9D66E)); c.stroke(top, with: col(0xF9D66E), style: pen(3))
            for (x, y, r) in [(40.0, 58.0, 3.4), (57, 60, 4.2), (67, 55, 2.4)] { c.fill(oval(x, y, r, r), with: col(0xD99C28)) }
        case .apple:
            c.fill(oval(50, 75, 19, 4), with: col(0x3A2A20, 0.1))
            c.fill(oval(41, 55, 14.5, 18, turn: -6), with: col(0xCF4B42)); c.fill(oval(59, 55, 14.5, 18, turn: 6), with: col(0xCF4B42))
            c.fill(oval(38, 50, 3, 6.5, turn: 14), with: col(0xFFFFFF, 0.4))
            c.stroke(line([(50, 41), (53, 28)], bend: (49, 34)), with: col(0x7A5C38), style: pen(3)); c.fill(oval(61, 32, 8, 3.6, turn: -22), with: col(0x7FA052))
        case .orange:
            c.fill(oval(50, 74, 20, 4), with: col(0x3A2A20, 0.1))
            c.fill(oval(50, 52, 22, 22), with: col(0xE98A2E)); c.fill(oval(50, 52, 19.4, 19.4), with: col(0xFBE9CC)); c.fill(oval(50, 52, 17.6, 17.6), with: col(0xF5A24A))
            for i in 0..<8 { let a = Double(i) / 8 * 2 * .pi; c.stroke(line([(50, 52), (50 + cos(a) * 17, 52 + sin(a) * 17)]), with: col(0xFBE9CC), style: pen(1.8)) }
        case .strawberry:
            c.fill(oval(50, 77, 14, 3.5), with: col(0x3A2A20, 0.1))
            let body = Path { p in
                p.move(to: CGPoint(x: 50, y: 76)); p.addCurve(to: CGPoint(x: 50, y: 36), control1: CGPoint(x: 18, y: 58), control2: CGPoint(x: 26, y: 28))
                p.addCurve(to: CGPoint(x: 50, y: 76), control1: CGPoint(x: 74, y: 28), control2: CGPoint(x: 82, y: 58))
            }
            c.fill(body, with: col(0xD9484C))
            for (x, y) in [(38.0, 48.0), (50, 47), (62, 48), (43, 57), (57, 57), (50, 66)] { c.fill(oval(x, y, 1.1, 1.8), with: col(0xF9D9A0)) }
            for t in [-60.0, -25, 0, 25, 60] { c.fill(oval(50 + t * 0.2, 36 + abs(t) * 0.03, 3.4, 8, turn: -t), with: col(0x6F9A4C)) }
        case .mango:
            c.fill(oval(50, 72, 22, 4), with: col(0x3A2A20, 0.1))
            c.fill(oval(50, 52, 25, 18, turn: -24), with: col(0xF0A33A)); c.fill(oval(59, 45, 13, 11, turn: -24), with: col(0xDD6A45, 0.55))
            c.fill(oval(40, 51, 7, 3, turn: -30), with: col(0xFFFFFF, 0.4)); c.stroke(line([(71, 38), (75, 32)]), with: col(0x7A5C38), style: pen(3.4))
        case .watermelon:
            func slice(_ r: Double) -> Path { Path { p in p.move(to: CGPoint(x: 50 - r, y: 42)); p.addArc(center: CGPoint(x: 50, y: 42), radius: r, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: true); p.closeSubpath() } }
            c.fill(slice(28), with: col(0x5F8F4A)); c.fill(slice(25), with: col(0xEAF0CF)); c.fill(slice(22), with: col(0xDF5F60))
            for (x, y) in [(38.0, 48.0), (50, 47), (62, 48), (44, 56), (56, 56)] { c.fill(oval(x, y, 1.3, 2.1), with: col(0x4A2F28)) }
        case .tomato:
            c.fill(oval(50, 74, 20, 4), with: col(0x3A2A20, 0.1))
            c.fill(oval(50, 54, 23, 19.5), with: col(0xD6493A)); c.fill(oval(39, 48, 5, 3, turn: -35), with: col(0xFFFFFF, 0.45))
            for t in [-75.0, -38, 0, 38, 75] { c.fill(oval(50 + t * 0.13, 38 + abs(t) * 0.02, 2.6, 8, turn: -t), with: col(0x6F9A4C)) }
        case .broccoli:
            c.stroke(line([(50, 54), (50, 72)]), with: col(0xA9C46C), style: pen(11))
            c.stroke(line([(39, 53), (50, 63), (61, 53)]), with: col(0xA9C46C), style: pen(6))
            for (x, y, r, tone) in [(34.0, 47.0, 10.0, 0x5F8A40), (66, 47, 10, 0x5F8A40), (50, 50, 11, 0x5F8A40), (41, 37, 11, 0x6F9A4C), (59, 37, 11, 0x6F9A4C), (50, 33, 10, 0x7FAB59)] as [(Double, Double, Double, UInt32)] { c.fill(oval(x, y, r, r), with: col(tone)) }
        case .corn:
            c.fill(oval(50, 72, 24, 4), with: col(0x3A2A20, 0.1))
            c.fill(round(48, 52, 46, 20, 10, turn: -22), with: col(0xEDB93F))
            let a = -22.0 * .pi / 180
            for r in -1...1 { for k in -4...4 {
                let u = Double(k) * 4.6, v = Double(r) * 5.6
                c.fill(oval(48 + cos(a) * u - sin(a) * v, 52 + sin(a) * u + cos(a) * v, 2, 2.4, turn: -22), with: col(0xF9DB7E))
            } }
            c.fill(oval(32, 53, 14, 4.6, turn: -48), with: col(0x86A65C)); c.fill(oval(36, 65, 15, 4.6, turn: 0), with: col(0x6F9A4C))
        case .cucumber:
            for (x, y) in [(37.0, 45.0), (61, 42), (50, 62)] {
                c.fill(oval(x, y, 13.5, 13), with: col(0x5F8F4A)); c.fill(oval(x, y, 11.4, 11), with: col(0xDDEBB8))
                for i in 0..<6 { let a = Double(i) / 6 * 2 * .pi; c.fill(oval(x + cos(a) * 5.4, y + sin(a) * 5.2, 1.1, 2.4, turn: Double(i) * 60 + 90), with: col(0xA8C47C)) }
            }
        case .potato:
            c.fill(oval(50, 71, 24, 4), with: col(0x3A2A20, 0.1))
            c.fill(oval(50, 52, 25, 17.5, turn: -10), with: col(0xC79A62)); c.fill(oval(48, 49.5, 20, 12.5, turn: -10), with: col(0xD9B07A))
            for (x, y) in [(40.0, 47.0), (55, 44), (60, 54), (46, 58)] { c.fill(oval(x, y, 2, 1.1, turn: 20), with: col(0xA87C48)) }
        case .beans:
            for (x, y, t, tone) in [(36.0, 46.0, 30.0, 0xA8584A), (54, 38, -20, 0xC98A5C), (65, 52, 60, 0xA8584A), (47, 57, 5, 0xB97A4A), (62, 67, -25, 0xC98A5C), (36, 64, -50, 0xA8584A)] as [(Double, Double, Double, UInt32)] {
                c.fill(oval(x, y, 10, 6.4, turn: t), with: col(tone)); c.fill(oval(x - 2, y - 2.2, 3.6, 1.4, turn: t), with: col(0xFFFFFF, 0.35))
            }
        case .greenBeans:
            for (dy, t) in [(-9.0, -14.0), (0, -4), (9, -18), (15, 4)] { c.fill(round(50, 50 + dy, 50, 6.4, 3.2, turn: t), with: col(dy == 0 ? 0x86A65C : 0x6F9A4C)) }
        case .nutButter:
            c.fill(oval(50, 76, 20, 4), with: col(0x3A2A20, 0.1))
            c.fill(round(50, 56, 36, 36, 8), with: col(0xC08A4E)); c.fill(round(50, 57, 28, 18, 4), with: col(0xFBF3E2))
            c.fill(round(50, 33, 38, 11, 4), with: col(0xB65F49))
            c.fill(oval(45.5, 57, 5.4, 4.8), with: col(0xD9A867)); c.fill(oval(54, 57, 6, 5.2), with: col(0xD9A867))
        case .meat:
            c.fill(oval(50, 68, 25, 4), with: col(0x3A2A20, 0.1))
            for (x, y, r) in [(36.0, 54.0, 9.5), (49, 46, 10.5), (63, 53, 9.5), (43, 62, 9), (56, 62, 9.5)] { c.fill(oval(x, y, r, r * 0.84), with: col(0x8F5638)); c.fill(oval(x - 1.5, y - 2, r * 0.62, r * 0.42), with: col(0xAA6E4B)) }
        }
    }
}

/// A food on a plate cut in one of the brand's soft shapes (Tom, 24 December 2026: "use some of the shapes we had
/// from the brand as well for the plate shapes"). The same food always has the same plate.
/// The round, patterned plates that came first are on the same shelf (Tom, 26 December 2026: "I don't think we
/// should lose those"), about half of each. "-debugPlate round" or "shapes" shows only one kind.
struct FoodPlate: View {
    let name: String
    @Environment(\.colorScheme) private var scheme

    static let shapes = ["quatrefoil", "soft-square", "flower", "soft-hexagon", "blossom", "pebble"]
    private static let rims: [UInt32] = [0x8FB2D6, 0xE3A08B, 0x93BC9D, 0xB4A5DA, 0xE3A9BE, 0x86BDBD]
    private static func number(_ name: String) -> Int { name.lowercased().unicodeScalars.reduce(7) { ($0 &* 31 &+ Int($1.value)) & 0xFFFFFF } }

    /// The pattern of a food's round plate, or nil where its plate is one of the brand's shapes.
    static func pattern(for name: String) -> Int? {
        let n = number(name)
        switch UserDefaults.standard.string(forKey: "debugPlate") {
        case "round": return n % 5
        case "shapes": return nil
        default: return n / 11 % 2 == 0 ? n % 5 : nil
        }
    }
    static func shape(for name: String) -> String { "shape-" + shapes[number(name) % shapes.count] }
    static func rim(for name: String) -> Color { Color(hex: rims[number(name) / 37 % rims.count]) }

    var body: some View {
        GeometryReader { area in
            let side = min(area.size.width, area.size.height)
            let pattern = Self.pattern(for: name)
            ZStack {
                if let pattern {
                    RoundPlate(pattern: pattern)
                } else {
                    let shape = Self.shape(for: name)
                    // The shapes keep room round them in their pictures; a plate fills its place.
                    ZStack {
                        Image(StickerStyle.edge(of: shape)).resizable().scaledToFit()
                            .foregroundStyle(Self.rim(for: name))
                            .shadow(color: .black.opacity(0.16), radius: 1.5, y: 1.5)
                        Image(shape).resizable().scaledToFit().scaleEffect(0.86).foregroundStyle(Color(hex: 0xFFFDF8))
                        // The well, in the plate's own shape.
                        Image(shape).resizable().scaledToFit().scaleEffect(0.73).foregroundStyle(Color(hex: 0xEDE5D4))
                        Image(shape).resizable().scaledToFit().scaleEffect(0.705).foregroundStyle(Color(hex: 0xF8F3E7))
                    }
                    .scaleEffect(1.22)
                }
                let drawing = FoodDrawing(name)
                if drawing.foods.isEmpty {
                    // A food without a drawing keeps the app's own icon on its plate.
                    ActivityIcon(.solids, size: side * 0.34)
                } else {
                    drawing.scaleEffect(pattern == nil ? 0.94 : 1)
                }
            }
            .frame(width: area.size.width, height: area.size.height)
        }
        // White china is too bright a thing on a dark page.
        .brightness(scheme == .dark ? -0.1 : 0)
        .accessibilityHidden(true)
    }
}

/// The first plates: round, with five patterns.
private struct RoundPlate: View {
    let pattern: Int
    var body: some View {
        Canvas { context, size in
            var c = context
            c.scaleBy(x: size.width / 100, y: size.height / 100)
            FoodDrawing.plate(&c, pattern)
        }
    }
}
