import Foundation

/// Showing and typing amounts in the parent's units. Everything is stored in
/// millilitres, grams and Celsius; only what is shown changes, so switching
/// units never alters an entry.
enum Units {
    static let mlPerOz = 29.5735
    static let gramsPerPound = 453.592
    static let gramsPerOunce = 28.3495

    static var ounces: Bool { UserDefaults.standard.string(forKey: Setting.volumeUnit) == "oz" }
    static var pounds: Bool { UserDefaults.standard.string(forKey: Setting.weightUnit) == "lb" }
    static var fahrenheit: Bool { UserDefaults.standard.string(forKey: Setting.temperatureUnit) == "f" }

    /// "150 ml" or "5 oz" (to the nearest quarter ounce).
    static func volume(_ ml: Double) -> String {
        guard ounces else { return "\(Int(ml.rounded())) ml" }
        return "\(trim((ml / mlPerOz * 4).rounded() / 4)) oz"
    }

    /// The number shown in the amount field, and its unit.
    static func volumeValue(_ ml: Double) -> Double { ounces ? (ml / mlPerOz * 4).rounded() / 4 : ml.rounded() }
    static func volumeFromValue(_ value: Double) -> Double { ounces ? value * mlPerOz : value }
    static var volumeUnit: String { ounces ? "oz" : "ml" }
    /// One press of the − and + buttons.
    static var volumeStep: Double { ounces ? 0.5 * mlPerOz : 10 }
    /// Small feeds move in smaller steps: 5 ml (a quarter ounce) at 30 ml and under.
    static func volumeStep(from ml: Double, down: Bool) -> Double {
        let small = down ? ml <= 30.5 : ml < 29.5
        if ounces { return (small ? 0.25 : 0.5) * mlPerOz }
        return small ? 5 : 10
    }
    /// The least the − button goes down to.
    static var volumeFloor: Double { ounces ? 0.25 * mlPerOz : 5 }

    /// "7.25 kg" (or "850 g" under a kilogram), or "15 lb 15 oz".
    static func weight(_ grams: Double) -> String {
        if pounds {
            let totalOunces = (grams / gramsPerOunce).rounded()
            let lb = Int(totalOunces / 16), oz = Int(totalOunces) % 16
            return lb > 0 ? "\(lb) lb \(oz) oz" : "\(oz) oz"
        }
        return grams >= 1000 ? "\(trim((grams / 10).rounded() / 100)) kg" : "\(Int(grams.rounded())) g"
    }

    /// A weight at birth, for the rim of a medallion: "3.42 kg" or "7 lb 9 oz".
    static func birthWeight(_ grams: Double) -> String {
        if pounds { return weight(grams) }
        return "\(trim((grams / 10).rounded() / 100)) kg"
    }

    /// Reads a typed weight. Kilograms as "3.42" or "3,42"; pounds and ounces as two numbers. Nil if empty or not a weight.
    static func grams(kilograms text: String) -> Double? {
        let cleaned = text.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")
        guard let value = Double(cleaned), value > 0 else { return nil }
        // "3420" is grams, typed by someone reading it off the hospital card. It used to be thrown away
        // without a word (review, 4 December 2026).
        if value >= 500, value < 20_000 { return value }
        guard value < 20 else { return nil }
        return value * 1000
    }
    static func grams(pounds: String, ounces: String) -> Double? {
        let lb = Double(pounds.trimmingCharacters(in: .whitespaces)) ?? 0
        let oz = Double(ounces.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")) ?? 0
        guard lb >= 0, oz >= 0, oz < 16, lb < 40, lb + oz > 0 else { return nil }
        return lb * gramsPerPound + oz * gramsPerOunce
    }
    /// A stored weight as the numbers to show in those fields.
    static func kilogramsText(_ grams: Double) -> String { trim((grams / 10).rounded() / 100) }
    static func poundsAndOunces(_ grams: Double) -> (pounds: String, ounces: String) {
        let total = (grams / gramsPerOunce).rounded()
        return ("\(Int(total / 16))", "\(Int(total) % 16)")
    }

    /// A change in weight, signed: "+250 g" or "+9 oz".
    static func weightChange(_ grams: Double) -> String {
        let sign = grams > 0 ? "+" : (grams < 0 ? "−" : "")
        let size = abs(grams)
        if pounds {
            let totalOunces = (size / gramsPerOunce).rounded()
            let lb = Int(totalOunces / 16), oz = Int(totalOunces) % 16
            return sign + (lb > 0 ? "\(lb) lb \(oz) oz" : "\(oz) oz")
        }
        return sign + (size >= 1000 ? "\(trim((size / 10).rounded() / 100)) kg" : "\(Int(size.rounded())) g")
    }

    /// "37.2 °C" or "99.0 °F".
    static func temperature(_ celsius: Double) -> String {
        let value = fahrenheit ? celsius * 9 / 5 + 32 : celsius
        return "\(value.formatted(.number.precision(.fractionLength(1)))) \(temperatureUnit)"
    }

    static func temperatureValue(_ celsius: Double) -> Double { fahrenheit ? celsius * 9 / 5 + 32 : celsius }
    static func temperatureFromValue(_ value: Double) -> Double { fahrenheit ? (value - 32) * 5 / 9 : value }
    static var temperatureUnit: String { fahrenheit ? "°F" : "°C" }

    /// 5, 5.5, 5.25: no trailing zeros.
    private static func trim(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0...2)))
    }
}
