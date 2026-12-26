import PhotosUI
import SwiftUI
import UIKit
// Vision's request types are not marked Sendable; they are made and used on one background queue here.
@preconcurrency import Vision

/// What the family set for a medicine, by name: the smallest gap between doses
/// and the most doses in 24 hours. The app only checks against these; it never
/// suggests them. They are read from here, on this phone, so a check never
/// waits on anything; `FamilyStore.syncMedicineRules()` keeps this copy in step
/// with the family's shared one.
@MainActor enum MedicineRules {
    /// Called when a rule is set on this phone, so it can be shared with the family.
    static var onSet: ((_ name: String, _ gap: Double?, _ limit: Int?) -> Void)?

    /// Takes the family's value for a medicine, without sharing it back.
    static func adopt(gap: Double?, limit: Int?, forKey k: String) {
        // The family's values belong in the family's own keys, whatever is on screen.
        let gapsKey = "medicineGaps", limitsKey = "medicineLimits"
        var gaps = UserDefaults.standard.dictionary(forKey: gapsKey) as? [String: Double] ?? [:]
        var limits = UserDefaults.standard.dictionary(forKey: limitsKey) as? [String: Int] ?? [:]
        guard gaps[k] != gap || limits[k] != limit else { return }
        gaps[k] = gap
        limits[k] = limit
        UserDefaults.standard.set(gaps, forKey: gapsKey)
        UserDefaults.standard.set(limits, forKey: limitsKey)
    }

    /// True while the sample family is on screen. Rules set there are kept apart from the real family's, are
    /// never shared with it, and are thrown away on leaving (review, 4 December 2026: a gap tried out on the
    /// made-up family became the real family's check).
    static var inSample = false {
        didSet {
            guard inSample != oldValue else { return }
            UserDefaults.standard.removeObject(forKey: "sampleMedicineGaps")
            UserDefaults.standard.removeObject(forKey: "sampleMedicineLimits")
        }
    }
    private static var gapsKey: String { inSample ? "sampleMedicineGaps" : "medicineGaps" }
    private static var limitsKey: String { inSample ? "sampleMedicineLimits" : "medicineLimits" }

    /// The rules this phone holds for the real family, whatever is on screen, by medicine. Sharing with the
    /// family reads these and never `names`, `gap` or `limit`: those answer for the sample family while it is
    /// open, and a rule made up there was sent to the real one (22 December 2026).
    static var familysOwn: [String: (gap: Double?, limit: Int?)] {
        let gaps = UserDefaults.standard.dictionary(forKey: "medicineGaps") as? [String: Double] ?? [:]
        let limits = UserDefaults.standard.dictionary(forKey: "medicineLimits") as? [String: Int] ?? [:]
        var rules: [String: (gap: Double?, limit: Int?)] = [:]
        for key in Set(gaps.keys).union(limits.keys) {
            rules[key] = (gaps[key].flatMap { $0 > 0 ? $0 : nil }, limits[key].flatMap { $0 > 0 ? $0 : nil })
        }
        return rules
    }

    static func key(_ name: String) -> String { name.trimmingCharacters(in: .whitespaces).lowercased() }

    static func gap(for name: String) -> Double? {
        let gaps = UserDefaults.standard.dictionary(forKey: gapsKey) as? [String: Double] ?? [:]
        return gaps[key(name)].flatMap { $0 > 0 ? $0 : nil }
    }

    static func limit(for name: String) -> Int? {
        let limits = UserDefaults.standard.dictionary(forKey: limitsKey) as? [String: Int] ?? [:]
        return limits[key(name)].flatMap { $0 > 0 ? $0 : nil }
    }

    static func set(gap: Double?, limit: Int?, for name: String) {
        let k = key(name)
        guard !k.isEmpty else { return }
        var gaps = UserDefaults.standard.dictionary(forKey: gapsKey) as? [String: Double] ?? [:]
        gaps[k] = gap
        UserDefaults.standard.set(gaps, forKey: gapsKey)
        var limits = UserDefaults.standard.dictionary(forKey: limitsKey) as? [String: Int] ?? [:]
        limits[k] = limit
        UserDefaults.standard.set(limits, forKey: limitsKey)
        if !inSample { onSet?(name, gap, limit) }
    }

    /// After "Delete everything", so the next family on this phone starts with none.
    static func forgetAll() {
        UserDefaults.standard.removeObject(forKey: gapsKey)
        UserDefaults.standard.removeObject(forKey: limitsKey)
        if !inSample { forgetPutAside() }
    }

    // MARK: One family's rules at a time

    private static let familyKey = "medicineRulesFamily", asideKey = "medicineRulesAside"
    /// This phone's own family, whatever id it has: deleting everything and starting again gives it a new one.
    static let own = "own"

    /// Makes this phone's copy that of the family now on screen: `own`, or the id of one it has joined.
    /// Its own family's rules are put aside while it is in another, and come back when it leaves. A joined
    /// family's are dropped on leaving, since that family keeps them. Before this the copy went along from one
    /// family to the next, and a parent's phone added it to the family it joined (22 December 2026).
    /// `shared` are the medicines the family on screen has rules for already.
    static func turn(to family: String, shared: Set<String>) {
        let defaults = UserDefaults.standard
        let last = defaults.string(forKey: familyKey)
        guard last != family else { return }
        defaults.set(family, forKey: familyKey)
        let rules = familysOwn
        if family == own {
            // The first time this is asked, in one's own family: they are its rules already.
            guard last != nil else { return }
            write(defaults.dictionary(forKey: asideKey) as? [String: [Double]] ?? [:])
            forgetPutAside()
        } else {
            // From before this was kept track of, the copy may hold both: what this family has is its own.
            if last == nil || last == own {
                let mine = rules.filter { last == own || !shared.contains($0.key) }
                defaults.set(mine.mapValues { [$0.gap ?? 0, Double($0.limit ?? 0)] }, forKey: asideKey)
            }
            write([:])
        }
    }

    static func forgetPutAside() { UserDefaults.standard.removeObject(forKey: asideKey) }

    /// Each medicine's gap and limit, 0 for none.
    private static func write(_ rules: [String: [Double]]) {
        UserDefaults.standard.set(rules.compactMapValues { $0.first.flatMap { $0 > 0 ? $0 : nil } }, forKey: "medicineGaps")
        UserDefaults.standard.set(rules.compactMapValues { $0.last.flatMap { $0 > 0 ? Int($0) : nil } }, forKey: "medicineLimits")
    }

    /// Every medicine name with a gap or a limit set.
    static var names: Set<String> {
        let gaps = UserDefaults.standard.dictionary(forKey: gapsKey) as? [String: Double] ?? [:]
        let limits = UserDefaults.standard.dictionary(forKey: limitsKey) as? [String: Int] ?? [:]
        return Set(gaps.keys).union(limits.keys)
    }
}

/// A dose's time, with its day whenever that is not today. "Last at 22:50" was said of a dose given three days
/// before, and read as last night (22 December 2026).
enum DoseTime {
    static func words(_ date: Date, now: Date = .now, calendar: Calendar = .current) -> String {
        let time = date.formatted(date: .omitted, time: .shortened)
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: now), to: calendar.startOfDay(for: date)).day ?? 0
        switch days {
        case 0: return time
        case -1: return "\(time) yesterday"
        case 1: return "\(time) tomorrow"
        // A weekday's name is only sure inside a week.
        case -6...6: return "\(time) on \(date.formatted(.dateTime.weekday(.wide)))"
        default:
            let sameYear = calendar.isDate(date, equalTo: now, toGranularity: .year)
            return "\(time) on \(sameYear ? date.formatted(.dateTime.day().month(.wide)) : date.formatted(.dateTime.day().month(.wide).year()))"
        }
    }
}

extension FamilyStore {
    /// Doses of a medicine, by name, for a child, oldest first.
    func doses(of name: String, for child: Child) -> [Event] {
        let wanted = MedicineRules.key(name)
        return (child.events ?? [])
            .filter { $0.kind == .medicine && MedicineRules.key($0.detail ?? "") == wanted }
            .sorted { ($0.startedAt ?? .distantPast) < ($1.startedAt ?? .distantPast) }
    }

    /// What to ask before a dose is saved at this time, or nil if it fits what the parent set. `besides` is the
    /// dose being edited, which is not counted against itself.
    func doseWarning(for medicine: String, child: Child, at time: Date, gap: Double?, limit: Int?, besides: Event? = nil) -> String? {
        let name = medicine.trimmingCharacters(in: .whitespacesAndNewlines)
        let day: TimeInterval = 24 * 3600
        let times = doses(of: name, for: child).filter { $0 != besides }.compactMap(\.startedAt)
        // The most doses in 24 hours, as the parent set it from the box.
        if let limit {
            let before = times.filter { $0 <= time && $0 > time.addingTimeInterval(-day) }
            let after = times.filter { $0 > time && $0 < time.addingTimeInterval(day) }
            if before.count >= limit {
                // When the next fits is only sure when nothing is logged later already.
                let next = after.isEmpty ? before.sorted().suffix(limit).first.map { max($0.addingTimeInterval(day), (before.max() ?? $0).addingTimeInterval((gap ?? 0) * 3600)) } : nil
                let fits = next.map { " The next fits from \(DoseTime.words($0))." } ?? ""
                return "\(child.displayName) has had \(before.count) doses of \(name) in the last 24 hours. The most you set is \(limit).\(fits)"
            }
            if after.count >= limit {
                return "\(child.displayName) has \(after.count) doses of \(name) logged in the 24 hours after this time. The most you set is \(limit)."
            }
            // Every 24 hours this dose would fall in, not only the one before it and the one after: with two on
            // each side and a most of four, each side passed and the five together were never counted
            // (22 December 2026). The fullest one always starts at a dose.
            let most = (before + [time]).map { start in
                (before + after + [time]).filter { $0 >= start && $0 < start.addingTimeInterval(day) }.count
            }.max() ?? 0
            if most > limit {
                return "With the doses before and after this time, \(child.displayName) would have \(most) doses of \(name) within 24 hours. The most you set is \(limit)."
            }
        }
        // The nearest dose on either side of this one's time: a dose logged for an hour ago is checked
        // against the dose before it and the dose after it (review, 4 December 2026).
        guard let gap, let at = times.min(by: { abs($0.timeIntervalSince(time)) < abs($1.timeIntervalSince(time)) }),
              abs(time.timeIntervalSince(at)) < gap * 3600 else { return nil }
        let hours = gap.formatted(.number.precision(.fractionLength(0...1)))
        if at <= time {
            return "\(child.displayName) had \(name) \(Elapsed.short(from: at, to: time)) ago. The gap you set is \(hours) hours."
        }
        return "\(child.displayName) has \(name) logged at \(DoseTime.words(at)), \(Elapsed.short(from: time, to: at)) after this time. The gap you set is \(hours) hours."
    }

    /// The earliest the next dose fits inside what the parent set: after the
    /// gap, and with fewer than the most doses in the last 24 hours. Nil if
    /// nothing is set or nothing has been given.
    func nextDose(of name: String, for child: Child, now: Date = .now) -> Date? {
        let gap = MedicineRules.gap(for: name), limit = MedicineRules.limit(for: name)
        guard gap != nil || limit != nil else { return nil }
        let given = doses(of: name, for: child).compactMap(\.startedAt).filter { $0 <= now }
        guard let last = given.last else { return nil }
        var next = last.addingTimeInterval((gap ?? 0) * 3600)
        if let limit, given.count >= limit {
            // The dose that has to drop out of the 24 hours before another fits.
            let window = given.suffix(limit)
            if let first = window.first { next = max(next, first.addingTimeInterval(24 * 3600)) }
        }
        return next
    }

    /// "2 of 3 in 24 hours · Next from 19:45", for the medicine sheet.
    func doseSummary(of name: String, for child: Child, now: Date = .now) -> String? {
        let given = doses(of: name, for: child).compactMap(\.startedAt).filter { $0 <= now }
        guard let last = given.last else { return nil }
        var parts = ["Last at \(DoseTime.words(last, now: now))"]
        if let limit = MedicineRules.limit(for: name) {
            let recent = given.filter { $0 > now.addingTimeInterval(-24 * 3600) }.count
            parts.append("\(recent) of \(limit) in 24 hours")
        }
        if let next = nextDose(of: name, for: child, now: now), next > now {
            parts.append("Next from \(DoseTime.words(next, now: now))")
        }
        return parts.joined(separator: " · ")
    }

    /// For the child's row on Today: the medicine whose next dose is soonest
    /// but not yet, as "Calpol · from 19:45".
    func nextDoseLine(for child: Child, now: Date = .now) -> String? {
        guard let soonest = nextDoseDue(for: child, now: now) else { return nil }
        return "\(soonest.name) · From \(DoseTime.words(soonest.at, now: now))"
    }

    /// The medicine given in the last day whose next dose is soonest but not yet, and when it fits.
    func nextDoseDue(for child: Child, now: Date = .now) -> (name: String, at: Date)? {
        let names = Set((child.events ?? [])
            .filter { $0.kind == .medicine && ($0.startedAt ?? .distantPast) > now.addingTimeInterval(-24 * 3600) }
            .compactMap(\.detail))
        let upcoming = names.compactMap { name -> (name: String, at: Date)? in
            guard let next = nextDose(of: name, for: child, now: now), next > now else { return nil }
            return (name, next)
        }
        return upcoming.min(by: { $0.at < $1.at })
    }
}

// MARK: Reading the box

/// What was read from a medicine box. Every field is only a suggestion until
/// the parent confirms it against the box.
struct LabelReading: Equatable {
    var name = ""
    var strength: String?
    var limit: Int?
    var gap: Double?
    /// Lines from the box about ages and amounts, shown for the parent to read.
    var dosingLines: [String] = []
    var found: Bool { !name.isEmpty || strength != nil || limit != nil || gap != nil || !dosingLines.isEmpty }

    private static let words = ["one": 1, "two": 2, "three": 3, "four": 4, "five": 5, "six": 6, "seven": 7, "eight": 8]

    private static func number(_ text: String) -> Double? {
        Double(text) ?? words[text.lowercased()].map(Double.init)
    }

    private static func firstMatch(_ pattern: String, in text: String) -> [String]? {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) else { return nil }
        return (0..<match.numberOfRanges).compactMap { Range(match.range(at: $0), in: text).map { String(text[$0]) } }
    }

    /// Pulls the usual label phrases out of the text: the strength, the most
    /// doses in 24 hours and the smallest gap. Lines about ages are passed on
    /// as they are: the app never picks a dose for an age.
    static func parse(lines: [(text: String, height: CGFloat)]) -> LabelReading {
        var reading = LabelReading()
        let all = lines.map(\.text).joined(separator: " ").replacingOccurrences(of: "  ", with: " ")
        let count = "(\\d+|one|two|three|four|five|six|seven|eight)"
        for pattern in ["(?:not|no) more than \(count) (?:doses|times) in (?:any )?24 hours",
                        "max(?:imum)?(?: of)? \(count) doses (?:in|per) (?:any )?24 hours",
                        "\(count) doses (?:in|per) (?:any )?24 hours"] {
            if let m = firstMatch(pattern, in: all), let n = number(m[1]) { reading.limit = Int(n); break }
        }
        for pattern in ["(?:at least|leave) (\\d+(?:\\.\\d+)?) hours? between",
                        "(\\d+(?:\\.\\d+)?) hours? between (?:each )?doses",
                        "every (\\d+(?:\\.\\d+)?)(?: ?(?:-|to) ?\\d+)? hours"] {
            if let m = firstMatch(pattern, in: all), let n = Double(m[1]) { reading.gap = n; break }
        }
        if let m = firstMatch("(\\d+(?:\\.\\d+)? ?mg) ?(?:/|per|in|in each) ?(\\d+(?:\\.\\d+)? ?ml)", in: all) {
            reading.strength = "\(m[1]) in \(m[2])"
        }
        reading.dosingLines = lines.map(\.text).filter { line in
            let lower = line.lowercased()
            return (lower.contains("month") || lower.contains("year") || lower.contains("yrs"))
                && (lower.contains("ml") || lower.contains("tablet") || lower.contains("spoon") || lower.contains("dose"))
        }
        // The name is usually the biggest words on the front.
        reading.name = lines
            .filter { $0.text.count >= 3 && $0.text.count <= 40 && $0.text.rangeOfCharacter(from: .letters) != nil }
            .max { $0.height < $1.height }?.text
            .trimmingCharacters(in: .whitespaces) ?? ""
        return reading
    }

    /// Reads the text in a photo on the phone itself; nothing leaves it.
    static func read(_ image: UIImage) async -> LabelReading {
        guard let cg = image.cgImage else { return LabelReading() }
        return await withCheckedContinuation { continuation in
            let request = VNRecognizeTextRequest { request, _ in
                let observations = request.results as? [VNRecognizedTextObservation] ?? []
                let lines = observations.compactMap { observation -> (String, CGFloat)? in
                    guard let best = observation.topCandidates(1).first else { return nil }
                    return (best.string, observation.boundingBox.height)
                }
                continuation.resume(returning: parse(lines: lines.map { (text: $0.0, height: $0.1) }))
            }
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true
            request.recognitionLanguages = ["en-GB", "en-AU", "en-US"]
            let handler = VNImageRequestHandler(cgImage: cg, orientation: CGImagePropertyOrientation(image.imageOrientation))
            DispatchQueue.global(qos: .userInitiated).async {
                do { try handler.perform([request]) } catch { continuation.resume(returning: LabelReading()) }
            }
        }
    }
}

extension CGImagePropertyOrientation {
    init(_ orientation: UIImage.Orientation) {
        switch orientation {
        case .up: self = .up
        case .down: self = .down
        case .left: self = .left
        case .right: self = .right
        case .upMirrored: self = .upMirrored
        case .downMirrored: self = .downMirrored
        case .leftMirrored: self = .leftMirrored
        case .rightMirrored: self = .rightMirrored
        @unknown default: self = .up
        }
    }
}

/// The system camera, for one photo.
struct CameraPicker: UIViewControllerRepresentable {
    @Environment(\.dismiss) private var dismiss
    /// The front camera, for a photo of yourself.
    var front = false
    let onImage: (UIImage) -> Void

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        if front, UIImagePickerController.isCameraDeviceAvailable(.front) { picker.cameraDevice = .front }
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ controller: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: CameraPicker
        init(_ parent: CameraPicker) { self.parent = parent }

        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let image = info[.originalImage] as? UIImage { parent.onImage(image) }
            parent.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { parent.dismiss() }
    }
}

// MARK: Shared with the family

extension FamilyStore {
    private func guides(in family: Family) -> [Guide] {
        (family.guides ?? []).filter { !$0.isDeleted && $0.kindRaw == "medicine" }
    }

    /// When a rule sent up from a phone's own copy is said to be from: nobody knows when it was set, so it must
    /// lose to any rule somebody set. Stamped as new, an old 4-hour gap replaced a newer 6-hour one, and the new
    /// box and its photo were deleted with it (24 December 2026).
    private static var unknownAge: Date { Date(timeIntervalSince1970: 0) }

    /// Which of two records of one medicine to keep. The newer; and where neither is, the one with the box, then
    /// the more careful rule, then by id, so that two phones deciding apart keep the same one.
    private func keeps(_ a: Guide, over b: Guide) -> Bool {
        let first = a.updatedAt ?? .distantPast, second = b.updatedAt ?? .distantPast
        if first != second { return first > second }
        if a.hasBox != b.hasBox { return a.hasBox }
        if a.gapHours != b.gapHours { return a.gapHours > b.gapHours }
        if a.doseLimit != b.doseLimit { return b.doseLimit == 0 || (a.doseLimit > 0 && a.doseLimit < b.doseLimit) }
        return (a.id?.uuidString ?? "") > (b.id?.uuidString ?? "")
    }

    /// Saves a medicine's rules where the whole family can see them. Parents only. `at` is when it was set.
    func shareRule(name: String, gap: Double?, limit: Int?, at: Date = .now) {
        guard !isSample, isParent, let family = existingFamily() else { return }
        let key = MedicineRules.key(name)
        guard !key.isEmpty else { return }
        let guide = guides(in: family).first { $0.key == key } ?? {
            let new = Guide(context: context)
            place(new, with: family)
            new.id = UUID()
            new.kindRaw = "medicine"
            new.key = key
            new.family = family
            return new
        }()
        let gapValue = gap ?? 0, limitValue = Int16(clamping: limit ?? 0)
        guard guide.isInserted || guide.gapHours != gapValue || guide.doseLimit != limitValue else { return }
        guide.name = name.trimmingCharacters(in: .whitespaces)
        guide.gapHours = gapValue
        guide.doseLimit = limitValue
        guide.updatedAt = at
        persistence.save()
    }

    /// Brings this phone's copy of the rules in step with the family's.
    /// The family's value wins. Rules set here before sharing existed are sent up once, by a parent.
    func syncMedicineRules() {
        guard !isSample else { return }
        let family = existingFamily()
        // A joined family with no id yet has not all arrived: wait for it.
        guard let place = holdsFamily ? MedicineRules.own : family?.id?.uuidString else { return }
        MedicineRules.turn(to: place, shared: Set(family.map(guides)?.compactMap(\.key) ?? []))
        guard let family else { return }
        var newest: [String: Guide] = [:]
        var extras: [Guide] = []
        for guide in guides(in: family) {
            guard let key = guide.key, !key.isEmpty else { continue }
            if let have = newest[key] {
                let keep = keeps(guide, over: have) ? guide : have
                extras.append(keep == guide ? have : guide)
                newest[key] = keep
            } else {
                newest[key] = guide
            }
        }
        for (key, guide) in newest {
            MedicineRules.adopt(gap: guide.gapHours > 0 ? guide.gapHours : nil,
                                limit: guide.doseLimit > 0 ? Int(guide.doseLimit) : nil, forKey: key)
        }
        guard isParent else { return }
        // Two phones saved the same medicine before they met: keep the newer.
        if !extras.isEmpty {
            // A newer rule typed in with no box takes on the older one's, so a table and photo are never lost to it.
            // One whose box was read and since removed (`readAt` is set) takes nothing back.
            for old in extras.sorted(by: { keeps($0, over: $1) }) where old.hasBox {
                guard let key = old.key, let kept = newest[key], !kept.hasBox, kept.readAt == nil else { continue }
                kept.strength = old.strength
                kept.rows = old.rows
                kept.photo = old.photo
                kept.readAt = old.readAt ?? .now
            }
            extras.forEach(context.delete)
            persistence.save()
        }
        for (key, rule) in MedicineRules.familysOwn where newest[key] == nil {
            shareRule(name: key, gap: rule.gap, limit: rule.limit, at: Self.unknownAge)
        }
    }
}
