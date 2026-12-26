import CoreData
import SwiftUI

/// What an edit sheet is opened on. `endingSleep` is for "Set wake time" on a
/// timer that was left running.
struct EditTarget: Identifiable {
    let event: Event
    var endingSleep = false
    var id: NSManagedObjectID { event.objectID }
}

/// One sheet for every activity, for a new entry or to change an existing one.
/// Pick the child (or several), set the few details that matter, save.
/// A new nappy or potty entry saves in one tap.
struct LogSheet: View {
    @EnvironmentObject private var store: FamilyStore
    @Environment(\.dismiss) private var dismiss

    let kind: EventKind
    let children: [Child]
    var editing: Event?
    var endingSleep = false
    /// For looking after: which item to start on.
    var careKey: String? = nil
    /// Open with every child chosen: from "Both" on the family's plus.
    var everyone = false
    /// Called with the new entries after a save (not after an edit).
    var onSaved: ([Event]) -> Void = { _ in }

    @State private var selected: Set<NSManagedObjectIDWrapper> = []
    @State private var time = Date.now
    @State private var endTime = Date.now
    @State private var stillAsleep = false
    @State private var amount = 150.0
    @State private var amountTouched = false
    @State private var milk = "Formula"
    @State private var side = "Left"
    @State private var minutes = 10.0
    @State private var food = ""
    @State private var choice: String?
    /// With the potty, for a child still in nappies: what the nappy was, picked alongside.
    @State private var nappyChoice: String?
    @State private var note = ""
    @State private var medicine = ""
    @State private var doseText = ""
    @State private var gapText = ""
    @State private var limitText = ""
    /// The medicine whose saved rule the two boxes were last filled from, as `MedicineRules.key` writes it.
    @State private var rulesShownFor = ""
    @State private var readingLabel = false
    @State private var readingTin = false
    @State private var openGuide: Guide?
    /// The medicine's saved gap and limit as its box was opened, to see whether they were changed from there.
    @State private var ruleBeforeBox: (gap: String, limit: String) = ("", "")
    @State private var temperature: Double?
    @State private var place = ""
    @State private var vaccine = ""
    @State private var grams: Double?
    @State private var milestone = ""
    /// Looking after: which item, and whether it is a visit booked for later.
    @State private var care = ""
    @State private var bookedVisit = false
    @State private var visitTime = Date.now.addingTimeInterval(86_400)
    /// Each child's own amount when a bottle is logged for several at once.
    @State private var amounts: [NSManagedObjectIDWrapper: Double] = [:]
    @State private var loadedFeed: (side: String, minutes: Double)?
    @State private var tooSoon: String?
    @State private var twice: String?
    @State private var confirmedTwice = false
    /// A sleep whose times look wrong: "Woke up" before "Fell asleep", or on top of another sleep.
    @State private var backwards = false
    /// What the sheet opened with, to tell whether anything has been changed.
    @State private var openedWith: Filled?
    @State private var confirmingClose = false
    /// A first dated before the child's birthday.
    @State private var beforeBirth: String?
    @State private var confirmedBeforeBirth = false
    @State private var overlap: String?
    @State private var confirmedOverlap = false
    /// Solids: how it went. Nappy: the colour. Both optional.
    @State private var extra = ""
    @State private var confirmedTooSoon = false
    @State private var saved = false
    @State private var confirmingDelete = false
    @State private var loaded = false
    @FocusState private var amountFocused: Bool
    @State private var keyboardUp = false
    /// A food saved for the first time, landing on the shelf before the sheet closes; and the form's plate, where it leaves from.
    @State private var landing: FoodLanding?
    @State private var plateProbe = PlateProbe()

    private func hideKeyboard() {
        amountFocused = false
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
    @Environment(\.dynamicTypeSize) private var textSize

    private var isEditing: Bool { editing != nil }
    /// Set while "Back to sleep?" is asked from Start sleep now: the night sleep that could carry on.
    @State private var backToSleep: Event?
    /// The one child chosen, when they are awake and a sleep can start from this sheet.
    private var canStartSleepFor: Child? {
        guard kind == .sleep, !isEditing, store.canLog, chosenChildren.count == 1, let child = chosenChildren.first,
              store.activeSleep(for: child) == nil else { return nil }
        return child
    }

    /// "Ollie's nappy" when the sheet is for one child, "Looking after Ollie" for care; otherwise the activity.
    private var title: String {
        if isEditing { return "Edit \(kindWord.lowercased())" }
        guard children.count == 1, let name = children.first?.displayName else { return kindWord }
        return kind == .care ? "Looking after \(name)" : "\(name)'s \(kindWord.lowercased())"
    }

    /// Food for a child past weaning is a meal; for a baby it is solids (Tom, 23 November 2026).
    private var meals: Bool {
        kind == .solids && !chosenChildren.isEmpty && chosenChildren.allSatisfy(\.eatsMeals)
    }
    private var kindWord: String { meals ? "Meal" : kind.title }
    private var foodPrompt: String {
        guard meals else { return "What did they try?" }
        if chosenChildren.count == 1, let name = chosenChildren.first?.displayName { return "What did \(name) eat?" }
        return "What did they eat?"
    }

    /// The choices that save in one tap, shown last: a new nappy, or the potty for a child out of nappies.
    private var oneTapOptions: [String]? {
        switch kind {
        case .nappy: ["Wet", "Dirty", "Both", "Dry"]
        case .potty where !pottyAndNappy: ["Wee", "Poo", "Tried", "Accident"]
        default: nil
        }
    }

    private var saveTitle: String {
        if pottyAndNappy { return nappyChoice != nil && choice != nil ? "Save both" : "Save" }
        guard kind == .care else { return "Save \(kindWord.lowercased())" }
        let name = CareItem.name(forKey: care).lowercased()
        return bookedVisit ? "Book \(name)" : "Save \(name)"
    }

    private var careItem: CareItem? { store.careItem(care) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    // One child: nothing to pick, and their name is in the title (Tom, 20 November 2026).
                    if children.count > 1 { childPicker }
                    details
                    TextField("Note", text: $note, axis: .vertical)
                        .spokenName("Note", typed: note)
                        .padding(14)
                        .background(Palette.input, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    // Saving in one tap: the buttons come last, nearest the thumb, after anything to set first.
                    if let options = oneTapOptions { quickChoices(options) }
                    if let editing, store.canChange(editing) {
                        Button("Delete entry", role: .destructive) { confirmingDelete = true }
                    .foregroundStyle(Palette.waratah)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .alert("Delete this entry?", isPresented: $confirmingDelete) {
                                Button("Delete", role: .destructive) { deleteEntry() }
                                Button("Keep it", role: .cancel) {}
                            }
                    }
                }
                .padding(16)
                .measuredForSheet()
            }
            .scrollBounceBehavior(.basedOnSize)
            .background(Palette.sand)
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { close() } }
                // With Save pinned above the keyboard, the way to put the keyboard down sits beside Save: here it
                // floated over the end of the button (28 November 2026).
                if !needsSaveButton {
                    ToolbarItemGroup(placement: .keyboard) {
                        Spacer()
                        Button("Done") { hideKeyboard() }
                    }
                }
            }
            .safeAreaInset(edge: .bottom) {
                if needsSaveButton {
                    VStack(spacing: 6) {
                    // A dimmed Save says what it is waiting for, right where the thumb is.
                    if let whyNot {
                        Text(whyNot)
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(Palette.muted)
                            .frame(maxWidth: .infinity)
                            .multilineTextAlignment(.center)
                    }
                    HStack(spacing: 8) {
                        // Solid on purpose: as glass, the main action let the form show through
                        // and all but vanished when disabled.
                        Button(isEditing ? "Save changes" : saveTitle) { save() }
                            .buttonStyle(PillButtonStyle())
                            .disabled(!canSave)
                            .opacity(canSave ? 1 : 0.5)
                        if keyboardUp {
                            Button { hideKeyboard() } label: {
                                Image(systemName: "keyboard.chevron.compact.down")
                                    .font(.body.weight(.semibold))
                                    .frame(width: 54, height: 54)
                                    .background(Palette.field, in: Circle())
                                    .contentShape(Circle())
                            }
                            .buttonStyle(PressStyle(scale: 0.94))
                            .accessibilityLabel("Hide keyboard")
                            .transition(.scale(scale: 0.6).combined(with: .opacity))
                        }
                    }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Palette.sand)
                    .animation(.spring(duration: 0.3, bounce: 0.2), value: keyboardUp)
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in keyboardUp = true }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in keyboardUp = false }
            .closeWithoutSaving($confirmingClose, editing: isEditing) { dismiss() }
            .alert("Too soon?", isPresented: Binding(get: { tooSoon != nil }, set: { if !$0 { tooSoon = nil } })) {
                Button("Save anyway") {
                    confirmedTooSoon = true
                    save()
                }
                Button("Don't save", role: .cancel) {}
            } message: {
                Text(tooSoon ?? "")
            }
            .alert("Woke up before falling asleep?", isPresented: $backwards) {
                Button("Change the times", role: .cancel) {}
            } message: {
                Text("Woke up is set earlier than Fell asleep. Change one of them to save.")
            }
            .alert("Before the birthday?", isPresented: Binding(get: { beforeBirth != nil }, set: { if !$0 { beforeBirth = nil } })) {
                Button("Save anyway") {
                    confirmedBeforeBirth = true
                    save()
                }
                Button("Change the day", role: .cancel) {}
            } message: {
                Text(beforeBirth ?? "")
            }
            .alert("Two sleeps at once?", isPresented: Binding(get: { overlap != nil }, set: { if !$0 { overlap = nil } })) {
                Button("Save anyway") {
                    confirmedOverlap = true
                    save()
                }
                Button("Don't save", role: .cancel) {}
            } message: {
                Text(overlap ?? "")
            }
            .alert("Logged twice?", isPresented: Binding(get: { twice != nil }, set: { if !$0 { twice = nil } })) {
                Button("Save anyway") {
                    confirmedTwice = true
                    save()
                }
                Button("Don't save", role: .cancel) {}
            } message: {
                Text(twice ?? "")
            }
        }
        .landsFood(landing, from: plateProbe) { dismiss() }
        .foregroundStyle(Palette.ink)
        // Full height at the largest text sizes, where half a screen is not enough room.
        // The title bar, and the Save button pinned below when there is one.
        .fittedSheet(chrome: 64 + (needsSaveButton ? 70 : 0), full: landing != nil)
        .onAppear(perform: load)
        // Once something is entered or changed, no way of closing the sheet throws it away unasked.
        .askBeforeClosing(begun && landing == nil) { close() }
        // Undo is on Today, behind this sheet: its half a minute starts when it can be seen.
        .onDisappear { if landing != nil { store.keepSavedBar() } }
        .onChange(of: selected) { _, _ in rememberLastBottle() }
    }

    // MARK: Setup

    private func load() {
        guard !loaded else { return }
        loaded = true
        if let event = editing {
            selected = Set(event.sortedChildren.map(NSManagedObjectIDWrapper.init))
            time = event.startedAt ?? .now
            endTime = event.endedAt ?? .now
            stillAsleep = kind == .sleep && event.endedAt == nil && !endingSleep
            note = event.note ?? ""
            switch kind {
            case .bottle:
                // A bottle saved with no amount opens at 0, not at the 150 a new one starts on: saving the
                // edit used to write 150 ml into it (review, 4 December 2026).
                amount = max(event.amountML, 0)
                milk = event.detail ?? milk
                amountTouched = true
            case .breastfeed:
                side = event.detail ?? side
                let timed = event.feedSeconds("Left") + event.feedSeconds("Right")
                if timed > 0 {
                    minutes = min(max(1, (timed / 60).rounded()), 90)
                } else if let end = event.endedAt {
                    minutes = min(max(1, (end.timeIntervalSince(time) / 60).rounded()), 90)
                }
                loadedFeed = (side, minutes)
            case .solids:
                food = event.detail ?? ""
                extra = event.dose ?? ""
            case .nappy, .potty:
                choice = event.detail
                extra = event.dose ?? ""
            case .medicine:
                medicine = event.detail ?? ""
                doseText = event.dose ?? ""
                gapText = Self.savedGap(for: medicine)
                limitText = Self.savedLimit(for: medicine)
                rulesShownFor = MedicineRules.key(medicine)
            case .temperature:
                temperature = event.value > 0 ? event.value : nil
                place = event.detail ?? ""
            case .vaccination:
                vaccine = event.detail ?? ""
            case .weight:
                grams = event.value > 0 ? event.value : nil
            case .milestone:
                milestone = event.detail ?? ""
            case .care:
                care = event.detail ?? ""
                bookedVisit = event.isBooked
                if bookedVisit { visitTime = event.startedAt ?? visitTime }
            case .sleep, .note, .pump:
                break
            }
        } else {
            care = careKey ?? CareItem.bath.key
            chooseDefaultChild()
            rememberLastBottle()
        }
        openedWith = filled
    }

    /// Everything a person can put into the sheet, to compare how it is with how it opened.
    struct Filled {
        /// The child is left out for a new entry: picking one is only the start.
        var children: Set<NSManagedObjectIDWrapper>?
        var times: [Date]
        var numbers: [Double?]
        var ownAmounts: [NSManagedObjectIDWrapper: Double]
        /// The milk is second, for `rememberLastBottle`.
        var words: [String]
        var switches: [Bool]

        func differs(from other: Filled) -> Bool {
            // The clock's wheel drops the seconds, which is not a change.
            let moved = zip(times, other.times).contains {
                ($0.timeIntervalSinceReferenceDate / 60).rounded(.down) != ($1.timeIntervalSinceReferenceDate / 60).rounded(.down)
            }
            func trimmed(_ words: [String]) -> [String] { words.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) } }
            return moved || children != other.children || numbers != other.numbers || ownAmounts != other.ownAmounts
                || trimmed(words) != trimmed(other.words) || switches != other.switches
        }
    }

    private var filled: Filled {
        Filled(children: isEditing ? selected : nil,
               times: [time, stillAsleep ? .distantPast : endTime, bookedVisit ? visitTime : .distantPast],
               numbers: [amount, minutes, temperature, grams],
               ownAmounts: amounts,
               words: [note, milk, side, food, choice ?? "", nappyChoice ?? "", medicine, doseText, gapText, limitText,
                       place, vaccine, milestone, care, extra],
               switches: [stillAsleep, bookedVisit])
    }

    /// Whether anything has been entered or changed since the sheet opened. It counted only typed words and the
    /// times of a new entry, so an amount, a temperature, a weight or any edit went without a word
    /// (22 December 2026).
    private var begun: Bool { openedWith.map(filled.differs) ?? false }

    private func close() {
        if begun { confirmingClose = true } else { dismiss() }
    }

    /// Open on the child last logged for this activity. For children born on the
    /// same day never guess: the parent picks one, or several.
    private func chooseDefaultChild() {
        guard selected.isEmpty else { return }
        if everyone, !ChildActions.oneChildOnly.contains(kind) {
            selected = Set(children.map(NSManagedObjectIDWrapper.init))
            return
        }
        if children.count == 1, let only = children.first {
            selected = [NSManagedObjectIDWrapper(only)]
            return
        }
        let days = children.compactMap { $0.birthDate.map { Calendar.current.startOfDay(for: $0) } }
        guard Set(days).count == days.count else { return }
        let byAge = children.sorted { ($0.birthDate ?? .distantPast) > ($1.birthDate ?? .distantPast) }
        let pick = store.lastChild(for: kind, among: children)
            ?? (kind == .potty ? byAge.last : byAge.first)
        if let pick { selected = [NSManagedObjectIDWrapper(pick)] }
    }

    /// A new bottle starts from that child's last amount and milk.
    private func rememberLastBottle() {
        guard kind == .bottle, !isEditing, !amountTouched,
              chosenChildren.count == 1, let child = chosenChildren.first,
              let last = store.latest(.bottle, for: child) else { return }
        if last.amountML > 0 { amount = last.amountML }
        if let what = last.detail, !what.isEmpty { milk = what }
        // The app filled these in, not the person.
        openedWith?.numbers[0] = amount
        openedWith?.words[1] = milk
    }

    // MARK: Children

    private var chosenChildren: [Child] {
        children.filter { selected.contains(NSManagedObjectIDWrapper($0)) }
    }

    private var childPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(children) { child in
                    let key = NSManagedObjectIDWrapper(child)
                    let isOn = selected.contains(key)
                    Button {
                        Haptics.selection()
                        if isEditing {
                            selected = [key]
                        } else if isOn {
                            selected.remove(key)
                        } else {
                            selected.insert(key)
                        }
                    } label: {
                        ChildChip(child: child, selected: isOn, ticked: isOn, large: true)
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel(child.displayName)
                    .accessibilityAddTraits(isOn ? .isSelected : [])
                }
                if children.count > 1, !isEditing {
                    Button("Everyone") {
                        Haptics.selection()
                        selected = Set(children.map(NSManagedObjectIDWrapper.init))
                    }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Palette.ink)
                        .padding(.horizontal, 14)
                        .frame(minHeight: 40)
                        .background(Palette.field, in: Capsule())
                }
            }
            .padding(.vertical, 2)
        }
        .fadingSides()
    }

    // MARK: Details

    /// A new nappy or potty entry saves from its choice buttons.
    private var needsSaveButton: Bool { isEditing || pottyAndNappy || !(kind == .nappy || kind == .potty) }

    /// Learning the potty and still in nappies: the potty sheet has a nappy row too. Pick from either or both,
    /// then save, for the usual check of a dry nappy and then a wee on the potty (Tom, 19 November 2026).
    private var pottyAndNappy: Bool {
        kind == .potty && !isEditing && !chosenChildren.isEmpty && chosenChildren.allSatisfy { $0.uses(.nappy) }
    }

    /// What Save is waiting for, or nil when it can be pressed.
    private var whyNot: String? {
        guard !canSave else { return nil }
        if chosenChildren.isEmpty { return "Choose who this is for to save." }
        if pottyAndNappy { return "Choose what happened to save." }
        switch kind {
        case .medicine: return "Add the medicine's name to save."
        case .temperature: return "Add a temperature to save."
        case .vaccination: return "Add the vaccine's name to save."
        case .weight: return "Add a weight to save."
        case .milestone: return "Add what happened to save."
        case .care: return "Choose what was done to save."
        default: return nil
        }
    }

    private var canSave: Bool {
        guard !chosenChildren.isEmpty else { return false }
        if pottyAndNappy { return choice != nil || nappyChoice != nil }
        switch kind {
        case .medicine: return !medicine.trimmingCharacters(in: .whitespaces).isEmpty
        case .temperature: return (temperature ?? 0) > 0
        case .vaccination: return !vaccine.trimmingCharacters(in: .whitespaces).isEmpty
        case .weight: return (grams ?? 0) > 0
        case .milestone: return !milestone.trimmingCharacters(in: .whitespaces).isEmpty
        case .care: return !care.isEmpty
        default: return true
        }
    }

    // MARK: Medicine gaps

    /// The smallest gap the parent set for each medicine, in hours, by name.
    /// The app only ever checks against this; it never suggests one.
    private static func savedGap(for name: String) -> String {
        MedicineRules.gap(for: name).map { $0.formatted(.number.precision(.fractionLength(0...1))) } ?? ""
    }

    private static func savedLimit(for name: String) -> String {
        MedicineRules.limit(for: name).map(String.init) ?? ""
    }

    /// The box was changed or removed from its own page: the two fields here follow it. Left as they were, saving
    /// the dose wrote the old gap and limit back for the whole family.
    private func followBox() {
        let gap = Self.savedGap(for: medicine), limit = Self.savedLimit(for: medicine)
        guard (gap, limit) != ruleBeforeBox else { return }
        gapText = gap
        limitText = limit
        rulesShownFor = gap.isEmpty && limit.isEmpty ? "" : MedicineRules.key(medicine)
    }

    private var limitCount: Int? { Int(limitText).flatMap { $0 > 0 ? $0 : nil } }

    private var gapHours: Double? {
        Double(gapText.replacingOccurrences(of: ",", with: ".")).flatMap { $0 > 0 ? $0 : nil }
    }

    private func rememberGap() {
        // A helper logs against the family's rules and doesn't change them.
        guard store.isParent else { return }
        MedicineRules.set(gap: gapHours, limit: limitCount, for: medicine)
    }

    private func tooSoonWarning(for who: [Child]) -> String? {
        for child in who {
            if let warning = store.doseWarning(for: medicine, child: child, at: time, gap: gapHours, limit: limitCount, besides: editing) {
                return warning
            }
        }
        return nil
    }

    /// Whether this save gives a dose a new place among the others. Correcting the note or the amount of one
    /// already logged asks nothing; moving its time, or changing its medicine or its child, does.
    private func doseMoved(to who: [Child]) -> Bool {
        guard let editing else { return true }
        return editing.startedAt != time || MedicineRules.key(editing.detail ?? "") != MedicineRules.key(medicine)
            || editing.children != Set(who)
    }

    /// Another sleep of the same child that shares some of this one's time.
    private func overlapWarning(for who: [Child]) -> String? {
        let end = stillAsleep ? Date.now : endTime
        for child in who {
            let other = (child.events ?? []).first { event in
                guard event.kind == .sleep, event.isLive, event != editing, let start = event.startedAt else { return false }
                return start < end && (event.endedAt ?? .now) > time
            }
            guard let other, let start = other.startedAt else { continue }
            let from = start.formatted(date: .omitted, time: .shortened)
            let to = other.endedAt.map { "from \(from) to \($0.formatted(date: .omitted, time: .shortened))" } ?? "that began at \(from)"
            return "\(child.displayName) already has a sleep \(to). Save this one as well?"
        }
        return nil
    }

    /// Medicines this family has logged, newest first, with the last dose written.
    private var pastMedicines: [(name: String, dose: String)] {
        var all: [Event] = []
        for child in children {
            all += (child.events ?? []).filter { $0.kind == .medicine }
        }
        all.sort { ($0.startedAt ?? .distantPast) > ($1.startedAt ?? .distantPast) }
        var seen = Set<String>()
        var result: [(name: String, dose: String)] = []
        // Regular medicines set up as reminders come first, so the name always matches.
        let ids = Set(children.compactMap { $0.id?.uuidString })
        for reminder in ReminderStore.shared.reminders where reminder.kind == .medicine && ids.contains(reminder.childID) {
            let name = reminder.medicine.trimmingCharacters(in: .whitespaces)
            if !name.isEmpty, seen.insert(name.lowercased()).inserted { result.append((name, reminder.dose)) }
        }
        for event in all {
            let name = (event.detail ?? "").trimmingCharacters(in: .whitespaces)
            if !name.isEmpty, seen.insert(name.lowercased()).inserted {
                result.append((name, event.dose ?? ""))
            }
            if result.count == 6 { break }
        }
        return result
    }

    /// A labelled number, so the label stays once something is typed.
    private func ruleField(_ label: String, text: Binding<String>, keyboard: UIKeyboardType) -> some View {
        HStack {
            Text(label)
            Spacer()
            TextField("Optional", text: text)
                .keyboardType(keyboard)
                .multilineTextAlignment(.trailing)
                .frame(width: 90)
                .accessibilityLabel(label)
        }
        .padding(14)
        .background(Palette.input, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func field(_ prompt: String, name: String, text: Binding<String>) -> some View {
        TextField(prompt, text: text)
            .spokenName(name, typed: text.wrappedValue)
            .padding(14)
            .background(Palette.input, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func chip(_ title: String, isOn: Bool = false, action: @escaping () -> Void) -> some View {
        Button {
            Haptics.selection()
            action()
        } label: {
            HStack(spacing: 4) {
                if isOn { Image(systemName: "checkmark").font(.caption2.weight(.bold)) }
                // One line, at its own width: squeezed, a chip broke its words ("Not toda-y").
                Text(title).lineLimit(1).fixedSize()
            }
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Palette.ink)
            .padding(.horizontal, 12)
            .frame(minHeight: 44)
            .background(Palette.field, in: Capsule())
            .overlay(Capsule().strokeBorder(Palette.ink, lineWidth: isOn ? 1.5 : 0))
            .animation(.easeOut(duration: 0.15), value: isOn)
        }
        .buttonStyle(PressStyle())
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    private func bigNumber(_ prompt: String, value: Binding<Double?>, digits: Int, unit: String, label: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Spacer()
            TextField(prompt, value: value, format: .number.precision(.fractionLength(digits)))
                .keyboardType(digits == 0 ? .numberPad : .decimalPad)
                .displayFont(56)
                .monospacedDigit()
                .multilineTextAlignment(.trailing)
                .fixedSize()
                .accessibilityLabel(label)
            Text(unit).foregroundStyle(Palette.muted).lineLimit(1).fixedSize()
            Spacer()
        }
    }

    /// Under the milk: the family's saved tin, with any row change coming up, or a way to read one.
    @ViewBuilder private var tinRow: some View {
        if let tin = store.formulaGuide() {
            VStack(spacing: 10) {
                ForEach(chosenChildren) { child in RowNoticeCard(guide: tin, child: child) }
                Button { openGuide = tin } label: {
                    let big = textSize.isAccessibilitySize
                    let layout = big ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4)) : AnyLayout(HStackLayout())
                    layout {
                        Label(tin.name ?? "Formula", systemImage: "tablecells")
                        if !big { Spacer() }
                        HStack {
                            Text("See the table").foregroundStyle(Palette.muted)
                            Image(systemName: "chevron.right").font(.footnote).foregroundStyle(Palette.muted)
                        }
                    }
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 14).padding(.vertical, big ? 10 : 0).frame(minHeight: 48)
                    .background(Palette.input, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)
                .sheet(item: $openGuide) { GuideView(guide: $0, children: chosenChildren) }
            }
        } else if store.isParent {
            Button { readingTin = true } label: {
                Label("Read the tin", systemImage: "camera.viewfinder")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .frame(minHeight: 44)
            }
            .foregroundStyle(Palette.ink)
            .accessibilityHint("Types up the table of ages, water and scoops from a photo, for the family.")
            .sheet(isPresented: $readingTin) { BoxReaderView(kind: .formula).modifier(TinIntro()) }
        }
    }

    @ViewBuilder private var details: some View {
        switch kind {
        case .bottle:
            VStack(spacing: 16) {
                if ownAmounts {
                    ForEach(chosenChildren) { child in ownAmountRow(child) }
                } else {
                    HStack {
                        stepButton("minus", label: "Less") {
                            // Less than nothing stays nothing: an edited bottle can open at 0.
                            if amount > Units.volumeFloor { amount = max(Units.volumeFloor, amount - Units.volumeStep(from: amount, down: true)) }
                        }
                        Spacer()
                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            // Shown and typed in the parent's units; stored in millilitres.
                            TextField("0", value: Binding(get: { Units.volumeValue(amount) },
                                                          set: { amount = Units.volumeFromValue($0) }),
                                      format: .number.precision(.fractionLength(0...2)))
                                .keyboardType(Units.ounces ? .decimalPad : .numberPad)
                                .focused($amountFocused)
                                .displayFont(64)
                                .monospacedDigit()
                                .multilineTextAlignment(.trailing)
                                .fixedSize()
                                .accessibilityLabel(Units.ounces ? "Amount in ounces" : "Amount in millilitres")
                            // On one line and no bigger than the largest ordinary size: beside a number this big,
                            // a full-size unit was squeezed to a letter a line.
                            Text(Units.volumeUnit).foregroundStyle(Palette.muted)
                                .lineLimit(1).fixedSize().dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                        }
                        Spacer()
                        stepButton("plus", label: "More") { amount = min(400, amount + Units.volumeStep(from: amount, down: false)) }
                    }
                }
                Picker("Milk", selection: $milk) {
                    ForEach(["Formula", "Breast milk", "Mixed"], id: \.self) { Text($0) }
                }
                .pickerStyle(.segmented)
                if milk != "Breast milk", !isEditing { tinRow }
                if milk == "Breast milk", !isEditing {
                    let onHand = store.milkOnHand()
                    if onHand.total > 0 {
                        Text("On hand: \(Units.volume(onHand.fridge)) in the fridge, \(Units.volume(onHand.freezer)) in the freezer.")
                            .font(.footnote)
                            .foregroundStyle(Palette.muted)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                timeRow("Time", $time)
                timeShortcuts
            }
            .onChange(of: amountFocused) { _, focused in if focused { amountTouched = true } }
        case .breastfeed:
            VStack(spacing: 16) {
                Picker("Side", selection: $side) {
                    ForEach(["Left", "Right", "Both"], id: \.self) { Text($0) }
                }
                .pickerStyle(.segmented)
                Stepper("\(Int(minutes)) minutes", value: $minutes, in: 1...90)
                    .padding(14)
                    .background(Palette.field, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                timeRow("Started", $time)
                timeShortcuts
            }
        case .solids:
            VStack(alignment: .leading, spacing: 16) {
                // Left out at the largest text sizes, where the words need the room.
                if !textSize.isAccessibilitySize {
                    FoodFormPlate(food: food).platePlace(plateProbe)
                        .opacity(landing == nil ? 1 : 0) // the one that flies has taken over
                        .frame(maxWidth: .infinity)
                }
                TextField(foodPrompt, text: $food)
                    .spokenName("Food", typed: food)
                    .padding(14)
                    .background(Palette.input, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                if !pastFoods.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(pastFoods, id: \.self) { item in
                                Button(item) { food = item }
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(Palette.ink)
                                    .padding(.horizontal, 12)
                                    .frame(minHeight: 44)
                                    .background(Palette.field, in: Capsule())
                            }
                        }
                    }
                    .fadingSides()
                }
                Text("How it went (optional)").font(.footnote.weight(.semibold)).foregroundStyle(Palette.muted)
                FlowLayout(spacing: 8) {
                    ForEach(["Loved it", "Some", "Not today"], id: \.self) { option in
                        chip(option, isOn: extra == option) { extra = (extra == option ? "" : option) }
                    }
                }
                timeRow("Time", $time)
                timeShortcuts
            }
        case .sleep:
            VStack(spacing: 16) {
                // A nap happening now can start from here. The sheet opens from the Live Activity, a widget
                // and the Lock Screen, and it had no way to start one (Tom, 20 December 2026).
                if let child = canStartSleepFor {
                    Button {
                        if let last = store.recentNightSleep(for: child) {
                            backToSleep = last
                        } else {
                            store.startSleep(for: child)
                            Haptics.success()
                            dismiss()
                        }
                    } label: {
                        Label("Start sleep now", systemImage: "moon")
                            .font(.body.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 52)
                    }
                    .buttonStyle(PillButtonStyle())
                    .accessibilityLabel("Start \(child.displayName)'s sleep now")
                    .confirmationDialog("Back to sleep?",
                                        isPresented: Binding(get: { backToSleep != nil }, set: { if !$0 { backToSleep = nil } }),
                                        titleVisibility: .visible, presenting: backToSleep) { sleep in
                        Button("Carry on the same sleep") { store.resumeSleep(sleep); Haptics.success(); dismiss() }
                        Button("Start a new sleep") { store.startSleep(for: child); Haptics.success(); dismiss() }
                        Button("Cancel", role: .cancel) {}
                    } message: { sleep in
                        let woke = (sleep.endedAt ?? .now).formatted(date: .omitted, time: .shortened)
                        Text("\(child.displayName) woke at \(woke). Carry on to keep the night as one sleep.")
                    }
                    Text("Or add a sleep that has ended:")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Palette.muted)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                timeRow("Fell asleep", $time)
                if isEditing, editing?.endedAt == nil {
                    Toggle("Still asleep", isOn: $stillAsleep)
                        .padding(.horizontal, 14)
                        .frame(minHeight: 52)
                        .background(Palette.field, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                if !stillAsleep {
                    timeRow("Woke up", $endTime)
                }
                if !isEditing, canStartSleepFor == nil {
                    Text("For a nap happening now, use Start sleep on Today.")
                        .font(.footnote)
                        .foregroundStyle(Palette.muted)
                }
            }
        case .nappy:
            VStack(alignment: .leading, spacing: 12) {
                // Optional, and picked before the one-tap choice: each colour as itself, all of them in sight.
                Text("Colour (optional)").font(.footnote.weight(.semibold)).foregroundStyle(Palette.muted)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: textSize.isAccessibilitySize ? 2 : 3), spacing: 8) {
                    ForEach(Self.nappyColours, id: \.name) { colour in
                        swatch(colour.name, colour.hex, isOn: extra == colour.name) { extra = (extra == colour.name ? "" : colour.name) }
                    }
                }
                timeRow("Time", $time)
                timeShortcuts
            }
        case .potty:
            if pottyAndNappy {
                VStack(alignment: .leading, spacing: 12) {
                    pickRow(Terms.nappy, icon: EventKind.nappy.iconName, ["Wet", "Dirty", "Dry"], $nappyChoice)
                    pickRow("Potty", icon: EventKind.potty.iconName, ["Wee", "Poo", "Tried", "Accident"], $choice)
                    timeRow("Time", $time)
                    timeShortcuts
                }
            } else {
                VStack(alignment: .leading, spacing: 12) {
                    timeRow("Time", $time)
                    timeShortcuts
                }
            }
        case .note:
            timeRow("Time", $time)
        case .medicine:
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 8) {
                    field("Which medicine?", name: "Medicine", text: $medicine)
                        // A name typed in gets the family's rule for it, as tapping its chip does. Without
                        // this the boxes stayed empty, so a second dose saved with no "too soon" question
                        // and the empty boxes were written back over the rule (found in review, 4 December 2026).
                        .onChange(of: medicine) { _, name in
                            let key = MedicineRules.key(name)
                            guard key != rulesShownFor else { return }
                            let gap = Self.savedGap(for: name), limit = Self.savedLimit(for: name)
                            if !gap.isEmpty || !limit.isEmpty {
                                gapText = gap
                                limitText = limit
                                rulesShownFor = key
                            } else if !rulesShownFor.isEmpty {
                                // The boxes still show another medicine's rule: it does not belong to this one.
                                gapText = ""
                                limitText = ""
                                rulesShownFor = ""
                            }
                        }
                    if store.isParent {
                        Button { readingLabel = true } label: {
                            Image(systemName: "camera.viewfinder")
                                .font(.title3)
                                .frame(width: 50, height: 50)
                                .background(Palette.field, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                        .foregroundStyle(Palette.ink)
                        .accessibilityLabel("Read the box")
                        .sheet(isPresented: $readingLabel) {
                            BoxReaderView(kind: .medicine, existing: store.medicineBox(named: medicine), startName: medicine) { guide in
                                medicine = guide.name ?? medicine
                                rulesShownFor = MedicineRules.key(medicine)
                                gapText = guide.gapHours > 0 ? guide.gapHours.formatted(.number.precision(.fractionLength(0...1))) : ""
                                limitText = guide.doseLimit > 0 ? String(guide.doseLimit) : ""
                            }
                        }
                    }
                }
                if let box = store.medicineBox(named: medicine) {
                    Button {
                        ruleBeforeBox = (Self.savedGap(for: medicine), Self.savedLimit(for: medicine))
                        openGuide = box
                    } label: {
                        Label("See the \(box.name ?? "medicine") box", systemImage: "tablecells")
                            .font(.subheadline.weight(.semibold))
                    }
                    .foregroundStyle(Palette.ink)
                    .frame(minHeight: 44)
                }
                if chosenChildren.count == 1, let child = chosenChildren.first, !isEditing,
                   let summary = store.doseSummary(of: medicine, for: child) {
                    Text(summary)
                        .font(.subheadline)
                        .foregroundStyle(Palette.muted)
                        .monospacedDigit()
                }
                if !pastMedicines.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(pastMedicines, id: \.name) { item in
                                chip(item.dose.isEmpty ? item.name : "\(item.name), \(item.dose)") {
                                    medicine = item.name
                                    rulesShownFor = MedicineRules.key(item.name)
                                    doseText = item.dose
                                    gapText = Self.savedGap(for: item.name)
                                    limitText = Self.savedLimit(for: item.name)
                                }
                            }
                        }
                    }
                    .fadingSides()
                }
                field("Dose, as on the label or as prescribed", name: "Dose", text: $doseText)
                Group {
                    ruleField("Smallest gap, in hours", text: $gapText, keyboard: .decimalPad)
                    ruleField("Most doses in 24 hours", text: $limitText, keyboard: .numberPad)
                }
                .disabled(!store.isParent)
                Text(store.isParent ? "Shared with your family, so every iPhone makes the same check."
                                    : "Set by \(store.whoToAsk), and the same on every iPhone in the family.")
                    .font(.footnote)
                    .foregroundStyle(Palette.muted)
                    .fixedSize(horizontal: false, vertical: true)
                Text("From the box or prescription. The app asks before a dose that goes past them, and never suggests one.")
                    .font(.footnote)
                    .foregroundStyle(Palette.muted)
                timeRow("Time", $time)
                timeShortcuts
            }
            // On the whole form, not the button that opens it: that button goes when the box is removed.
            .sheet(item: $openGuide, onDismiss: followBox) { GuideView(guide: $0, children: chosenChildren) }
        case .temperature:
            VStack(alignment: .leading, spacing: 16) {
                bigNumber("0.0", value: Binding(get: { temperature.map(Units.temperatureValue) }, set: { temperature = $0.map(Units.temperatureFromValue) }),
                          digits: 1, unit: Units.temperatureUnit, label: Units.fahrenheit ? "Temperature in degrees Fahrenheit" : "Temperature in degrees Celsius")
                FlowLayout(spacing: 8) {
                    ForEach(["Ear", "Forehead", "Underarm", "Mouth"], id: \.self) { option in
                        chip(option, isOn: place == option) { place = (place == option ? "" : option) }
                    }
                }
                timeRow("Time", $time)
                timeShortcuts
            }
        case .vaccination:
            VStack(alignment: .leading, spacing: 16) {
                field("Which vaccination?", name: "Vaccination", text: $vaccine)
                timeRow("Time", $time)
                timeShortcuts
            }
        case .weight:
            VStack(alignment: .leading, spacing: 16) {
                weightInput
                if let change = weightChange {
                    Text(change).foregroundStyle(Palette.muted)
                }
                timeRow("Time", $time)
                timeShortcuts
            }
        case .milestone:
            VStack(alignment: .leading, spacing: 16) {
                field("What happened?", name: "Milestone", text: $milestone)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(Self.firsts, id: \.self) { item in
                            chip(item, isOn: milestone == item) { milestone = item }
                        }
                    }
                }
                .fadingSides()
                timeRow("When", $time)
            }
        case .pump:
            EmptyView()
        case .care:
            careDetails
        }
    }

    /// Looking after: which thing, then when. A dentist or doctor visit can be booked for later, and marked
    /// done once it has happened.
    private var careDetails: some View {
        VStack(alignment: .leading, spacing: 16) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(store.careItems()) { item in
                        Button {
                            Haptics.selection()
                            care = item.key
                            if !item.appointment { bookedVisit = false }
                        } label: {
                            HStack(spacing: 6) {
                                item.image().frame(width: 18, height: 18)
                                Text(item.name).font(.subheadline.weight(.semibold))
                            }
                            .padding(.horizontal, 12)
                            .frame(minHeight: 44)
                            .background(care == item.key ? Palette.wattle.opacity(0.45) : Palette.field, in: Capsule())
                        }
                        .buttonStyle(PressStyle())
                        .foregroundStyle(Palette.ink)
                        .accessibilityAddTraits(care == item.key ? .isSelected : [])
                    }
                }
                .padding(.vertical, 2)
            }
            .fadingSides()
            if careItem?.appointment == true {
                Toggle("Booked for later", isOn: $bookedVisit)
                    // Switched off, the visit is done, so it cannot be dated later than now.
                    .onChange(of: bookedVisit) { _, booked in if !booked, time > .now { time = .now } }
                    .padding(.horizontal, 14)
                    .frame(minHeight: 52)
                    .background(Palette.field, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            if bookedVisit {
                DatePicker("When", selection: $visitTime, in: Date.now.addingTimeInterval(-86_400 * 30)...)
                    .padding(.horizontal, 14)
                    .frame(minHeight: 52)
                    .background(Palette.field, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                if let editing, editing.isBooked {
                    Button("Mark as done") {
                        Haptics.success()
                        store.markDone(editing)
                        dismiss()
                    }
                    .buttonStyle(PillButtonStyle())
                }
            } else {
                timeRow("When", $time)
                timeShortcuts
            }
        }
    }

    /// Firsts to pick from. No ages are attached: they happen when they happen.
    private static let firsts = ["First smile", "First laugh", "Rolled over", "Sat up", "First tooth",
                                 "First food", "Crawled", "First word", "First steps", "Slept through"]

    // MARK: Own amounts

    /// Several children on one bottle sheet get a row each.
    private var ownAmounts: Bool { !isEditing && chosenChildren.count > 1 }

    /// A child's amount: what was typed here, else their last bottle, else the sheet's amount.
    private func ownAmount(_ child: Child) -> Double {
        if let typed = amounts[NSManagedObjectIDWrapper(child)] { return typed }
        if let last = store.latest(.bottle, for: child), last.amountML > 0 { return last.amountML }
        return amount
    }

    private func ownAmountRow(_ child: Child) -> some View {
        let key = NSManagedObjectIDWrapper(child)
        let value = Binding<Double>(get: { ownAmount(child) }, set: { amounts[key] = $0 })
        return HStack(spacing: 10) {
            ChildChip(child: child)
            Spacer(minLength: 0)
            smallStep("minus", label: "Less for \(child.displayName)") { amounts[key] = max(10, ownAmount(child) - Units.volumeStep) }
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                TextField("0", value: Binding(get: { Units.volumeValue(value.wrappedValue) },
                                              set: { value.wrappedValue = Units.volumeFromValue($0) }),
                          format: .number.precision(.fractionLength(0...2)))
                    .keyboardType(Units.ounces ? .decimalPad : .numberPad)
                    .displayFont(34)
                    .monospacedDigit()
                    .multilineTextAlignment(.trailing)
                    .fixedSize()
                    .accessibilityLabel("\(child.displayName)'s amount in \(Units.ounces ? "ounces" : "millilitres")")
                Text(Units.volumeUnit).foregroundStyle(Palette.muted)
            }
            .frame(minWidth: 96, alignment: .trailing)
            smallStep("plus", label: "More for \(child.displayName)") { amounts[key] = min(400, ownAmount(child) + Units.volumeStep) }
        }
        .padding(.horizontal, 14)
        .frame(minHeight: 64)
        .background(Palette.paper, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func smallStep(_ symbol: String, label: String, action: @escaping () -> Void) -> some View {
        Button {
            Haptics.step()
            action()
        } label: {
            Image(systemName: symbol)
                .font(.headline)
                .frame(width: 44, height: 44)
                .background(Palette.field, in: Circle())
        }
        .foregroundStyle(Palette.ink)
        .buttonRepeatBehavior(.enabled)
        .accessibilityLabel(label)
    }

    /// Grams, or pounds and ounces side by side; stored in grams either way.
    @ViewBuilder private var weightInput: some View {
        if Units.pounds {
            let totalOunces = (grams ?? 0) / Units.gramsPerOunce
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Spacer()
                TextField("0", value: Binding(get: { grams == nil ? nil : Double(Int(totalOunces.rounded()) / 16) },
                                              set: { lb in
                                                  let oz = Double(Int(totalOunces.rounded()) % 16)
                                                  grams = ((lb ?? 0) * 16 + oz) * Units.gramsPerOunce
                                              }),
                          format: .number.precision(.fractionLength(0)))
                    .keyboardType(.numberPad).displayFont(56).monospacedDigit()
                    .multilineTextAlignment(.trailing).fixedSize()
                    .accessibilityLabel("Weight, pounds")
                Text("lb").foregroundStyle(Palette.muted)
                TextField("0", value: Binding(get: { grams == nil ? nil : Double(Int(totalOunces.rounded()) % 16) },
                                              set: { oz in
                                                  let lb = Double(Int(totalOunces.rounded()) / 16)
                                                  grams = (lb * 16 + min(max(oz ?? 0, 0), 15)) * Units.gramsPerOunce
                                              }),
                          format: .number.precision(.fractionLength(0)))
                    .keyboardType(.numberPad).displayFont(56).monospacedDigit()
                    .multilineTextAlignment(.trailing).fixedSize()
                    .accessibilityLabel("and ounces")
                Text("oz").foregroundStyle(Palette.muted)
                Spacer()
            }
        } else {
            bigNumber("0", value: $grams, digits: 0, unit: "g", label: "Weight in grams")
        }
    }

    /// The change from the first weight logged, as a plain number. The app
    /// does not say whether it is fine.
    private var weightChange: String? {
        guard chosenChildren.count == 1, let child = chosenChildren.first,
              let first = store.firstWeight(for: child), first != editing,
              let now = grams, now > 0 else { return nil }
        return "Change since the first weight logged: \(Units.weightChange(now - first.value))"
    }

    /// Foods this family has logged before, newest first.
    private var pastFoods: [String] {
        var solids: [Event] = []
        for child in children {
            solids += (child.events ?? []).filter { $0.kind == .solids }
        }
        solids.sort { ($0.startedAt ?? .distantPast) > ($1.startedAt ?? .distantPast) }
        var seen = Set<String>()
        var foods: [String] = []
        for event in solids {
            let name = (event.detail ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            if !name.isEmpty, seen.insert(name.lowercased()).inserted { foods.append(name) }
            if foods.count == 8 { break }
        }
        return foods
    }

    /// A labelled row of choices, one of which may be picked; a second tap unpicks it.
    private func pickRow(_ title: String, icon: String, _ options: [String], _ picked: Binding<String?>) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 5) {
                Image(icon + "-plain").renderingMode(.template).resizable().scaledToFit().frame(width: 14, height: 14)
                    .accessibilityHidden(true)
                Text(title)
            }
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Palette.muted)
            // Two to a row at the largest text sizes: four across cut "Tried" and "Accident" short.
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: textSize.isAccessibilitySize ? 2 : options.count), spacing: 8) {
                ForEach(options, id: \.self) { option in
                    let isOn = picked.wrappedValue == option
                    Button {
                        Haptics.selection()
                        picked.wrappedValue = isOn ? nil : option
                    } label: {
                        Text(option)
                            .font(.subheadline.weight(.semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                            .frame(maxWidth: .infinity, minHeight: 56)
                            .foregroundStyle(isOn ? Palette.paper : Palette.ink)
                            .background(isOn ? Palette.ink : Palette.paper, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .buttonStyle(PressStyle())
                    .accessibilityLabel("\(title), \(option)")
                    .accessibilityAddTraits(isOn ? .isSelected : [])
                }
            }
        }
    }

    private func quickChoices(_ options: [String]) -> some View {
        VStack(spacing: 12) {
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                ForEach(options, id: \.self) { option in
                    let isOn = isEditing && choice == option
                    Button {
                        if isEditing { choice = option } else { save(detail: option) }
                    } label: {
                        HStack(spacing: 6) {
                            if isOn { Image(systemName: "checkmark").font(.subheadline.weight(.bold)) }
                            Text(option)
                        }
                        .font(.title3.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 72)
                        .background(Palette.paper, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Palette.ink, lineWidth: isOn ? 2 : 0))
                    }
                    .buttonStyle(PressStyle())
                    .foregroundStyle(Palette.ink)
                    .disabled(chosenChildren.isEmpty)
                    .accessibilityAddTraits(isOn ? .isSelected : [])
                }
            }
            if !isEditing {
                Text(chosenChildren.isEmpty ? "Choose who it's for first." : "One tap saves it.")
                    .font(.footnote)
                    .foregroundStyle(Palette.muted)
            }
        }
    }

    private func stepButton(_ symbol: String, label: String, action: @escaping () -> Void) -> some View {
        Button {
            amountTouched = true
            Haptics.step()
            action()
        } label: {
            Image(systemName: symbol)
                .font(.title2.weight(.semibold))
                .frame(width: 56, height: 56)
                .background(Palette.field, in: Circle())
        }
        .foregroundStyle(Palette.ink)
        .buttonRepeatBehavior(.enabled)
        .accessibilityLabel(label)
    }

    /// The day says "Today" or "Yesterday", and a date only further back (Tom, 20 November 2026); tapping it
    /// opens the calendar. The time beside it is the system's own.
    private func timeRow(_ label: String, _ date: Binding<Date>) -> some View {
        // At the largest text sizes the label goes above the day and time, so none of them is squeezed.
        let big = textSize.isAccessibilitySize
        let layout = big ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout())
        return layout {
            Text(label)
            if !big { Spacer() }
            HStack {
                DayButton(label: label, date: date)
                DatePicker(label, selection: date, in: ...Date.now.addingTimeInterval(60), displayedComponents: .hourAndMinute)
                    .labelsHidden()
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 14)
        .padding(.vertical, big ? 10 : 0)
        .frame(minHeight: 52)
        .background(Palette.field, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    /// A nappy's colour is kept only for a dirty one (Dirty or Both): picked and then Wet or Dry tapped, it is
    /// dropped (Tom, 20 November 2026).
    static func colour(_ picked: String, for detail: String?) -> String? {
        guard !picked.isEmpty, detail == "Dirty" || detail == "Both" else { return nil }
        return picked
    }

    static func dayName(_ date: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) { return "Today" }
        if calendar.isDateInYesterday(date) { return "Yesterday" }
        let sameYear = calendar.isDate(date, equalTo: .now, toGranularity: .year)
        return sameYear ? date.formatted(.dateTime.day().month(.abbreviated)) : date.formatted(.dateTime.day().month(.abbreviated).year())
    }

    private static let nappyColours: [(name: String, hex: UInt32)] = [
        ("Yellow", 0xF2C94C), ("Mustard", 0xC9A227), ("Green", 0x6E8B3D),
        ("Brown", 0x7A5230), ("Black", 0x2B2522), ("Pale", 0xEFE8D6),
    ]

    private func swatch(_ name: String, _ hex: UInt32, isOn: Bool, action: @escaping () -> Void) -> some View {
        Button {
            Haptics.selection()
            action()
        } label: {
            HStack(spacing: 7) {
                Circle().fill(Color(hex: hex))
                    .overlay(Circle().stroke(Palette.ink.opacity(0.25), lineWidth: 1))
                    .frame(width: 16, height: 16)
                Text(name).lineLimit(1).minimumScaleFactor(0.6)
                Spacer(minLength: 0)
                if isOn { Image(systemName: "checkmark").font(.caption2.weight(.bold)) }
            }
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Palette.ink)
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(Palette.field, in: Capsule())
            .overlay(Capsule().strokeBorder(Palette.ink, lineWidth: isOn ? 1.5 : 0))
        }
        .buttonStyle(PressStyle())
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    /// One tap for the common "I forgot to log it" cases.
    private var timeShortcuts: some View {
        // They wrap on to a second row when the text is large, in place of squeezing and breaking words.
        FlowLayout(spacing: 8) {
            shortcut("Now") { time = .now }
            // Says what it does (Tom, 20 November 2026): "Earlier today" moved the time back an hour.
            shortcut("15 min ago") { time = .now.addingTimeInterval(-15 * 60) }
            shortcut("1 hour ago") { time = .now.addingTimeInterval(-3600) }
            shortcut("Yesterday") {
                if let moved = Calendar.current.date(byAdding: .day, value: -1, to: .now) { time = moved }
            }
        }
    }

    private func shortcut(_ title: String, action: @escaping () -> Void) -> some View {
        Button {
            Haptics.selection()
            action()
        } label: { Text(title).lineLimit(1).fixedSize() }
        .buttonStyle(PressStyle())
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Palette.ink)
            .padding(.horizontal, 12)
            .frame(minHeight: 44)
            .background(Palette.field, in: Capsule())
    }

    // MARK: Save

    private func save(detail: String? = nil) {
        let who = chosenChildren
        guard !who.isEmpty else { return }
        let trimmedNote = note.trimmingCharacters(in: .whitespacesAndNewlines)
        let noteValue = trimmedNote.isEmpty ? nil : trimmedNote
        let ml = min(max(amount, 0), 1000)
        let trimmedFood = food.trimmingCharacters(in: .whitespacesAndNewlines)
        let medicineName = medicine.trimmingCharacters(in: .whitespacesAndNewlines)
        let doseValue = doseText.trimmingCharacters(in: .whitespacesAndNewlines)
        let vaccineName = vaccine.trimmingCharacters(in: .whitespacesAndNewlines)
        let milestoneName = milestone.trimmingCharacters(in: .whitespacesAndNewlines)

        // The same thing within five minutes is probably one thing logged twice: two parents, or a double tap.
        // It was asked for a bottle only; now for anything that happens at a moment (Tom, 6 December 2026).
        let about = kind == .medicine ? medicineName : kind == .vaccination ? vaccineName : kind == .care ? care : ""
        if !isEditing, !confirmedTwice, !(kind == .care && bookedVisit),
           let warning = store.loggedTwiceQuestion(kind, subject: about, for: who, at: time) {
            twice = warning
            Haptics.warning()
            return
        }

        // A sleep that ends before it starts used to save with its times swapped, as a 24 hour sleep, and one
        // laid over another saved without a word (review, 4 December 2026).
        if kind == .sleep {
            if !stillAsleep, endTime < time {
                backwards = true
                Haptics.warning()
                return
            }
            if !confirmedOverlap, let warning = overlapWarning(for: who) {
                overlap = warning
                Haptics.warning()
                return
            }
        }

        // A first dated before the child was born used to save without a word (review, 4 December 2026).
        if kind == .milestone, !confirmedBeforeBirth,
           let child = who.first(where: { ($0.birthDate).map { Calendar.current.startOfDay(for: time) < Calendar.current.startOfDay(for: $0) } ?? false }),
           let birth = child.birthDate {
            beforeBirth = "\(child.displayName) was born on \(birth.formatted(.dateTime.day().month(.wide).year())). This first is dated before that."
            Haptics.warning()
            return
        }

        if kind == .medicine {
            if doseMoved(to: who), !confirmedTooSoon, let warning = tooSoonWarning(for: who) {
                tooSoon = warning
                Haptics.warning()
                return
            }
            rememberGap()
        }

        if let event = editing {
            event.children = Set(who)
            event.note = noteValue
            switch kind {
            case .bottle:
                event.startedAt = time
                event.amountML = ml
                event.detail = milk
            case .breastfeed:
                event.startedAt = time
                event.endedAt = time.addingTimeInterval(minutes * 60)
                event.detail = side
                // Changing the side or the length replaces what the timers recorded.
                if loadedFeed?.side != side || loadedFeed?.minutes != minutes || event.runningSide != nil {
                    event.leftSeconds = 0
                    event.rightSeconds = 0
                }
                event.runningSide = nil
                event.sideStartedAt = nil
            case .solids:
                event.startedAt = time
                event.detail = trimmedFood
                event.dose = extra.isEmpty ? nil : extra
            case .sleep:
                if stillAsleep {
                    event.startedAt = time
                    event.endedAt = nil
                } else {
                    event.startedAt = min(time, endTime)
                    event.endedAt = max(time, endTime)
                }
                // A waking the new times leave outside the sleep is no longer one of its wakings.
                event.keepWakingsInside()
            case .nappy, .potty:
                event.startedAt = time
                event.detail = choice
                if kind == .nappy { event.dose = Self.colour(extra, for: choice) }
                // An accident earns no sticker, so one given before the edit goes.
                if kind == .potty, choice == "Accident" { event.sticker = nil }
            case .note:
                event.startedAt = time
            case .medicine:
                event.startedAt = time
                event.detail = medicineName
                event.dose = doseValue.isEmpty ? nil : doseValue
            case .temperature:
                event.startedAt = time
                event.value = temperature ?? 0
                event.detail = place.isEmpty ? nil : place
            case .vaccination:
                event.startedAt = time
                event.detail = vaccineName
            case .weight:
                event.startedAt = time
                event.value = grams ?? 0
            case .milestone:
                event.startedAt = time
                event.detail = milestoneName
            case .care:
                event.startedAt = bookedVisit ? visitTime : min(time, .now)
                event.detail = care
                event.dose = bookedVisit ? Event.booked : nil
            case .pump:
                break
            }
            store.saveEdit(event)
        } else {
            let events: [Event]
            let tried = kind == .solids && who.count == 1 ? store.foodsTried(for: who[0]) : nil
            switch kind {
            case .bottle:
                if ownAmounts {
                    let each = who.map { (child: $0, ml: min(max(ownAmount($0), 0), 1000)) }
                    events = store.logBottles(each, at: time, detail: milk, note: noteValue)
                } else {
                    events = store.logEach(.bottle, for: who, at: time, amountML: ml, detail: milk, note: noteValue)
                }
            case .breastfeed:
                // "When" opens at now, so a ten minute feed used to end ten minutes from now. It is taken as
                // just finished: the start moves back so the feed ends no later than now.
                let began = Event.feedStart(at: time, minutes: minutes)
                events = store.logEach(.breastfeed, for: who, at: began, end: began.addingTimeInterval(minutes * 60), detail: side, note: noteValue)
            case .solids:
                events = store.logEach(.solids, for: who, at: time, detail: trimmedFood, note: noteValue,
                                       dose: extra.isEmpty ? nil : extra)
            case .sleep:
                events = store.logEach(.sleep, for: who, at: min(time, endTime), end: max(time, endTime), note: noteValue)
            case .potty where pottyAndNappy:
                // The nappy first, a moment before: it was checked, then the potty was tried.
                let nappy = nappyChoice.map { store.logEach(.nappy, for: who, at: time.addingTimeInterval(-1), detail: $0, note: choice == nil ? noteValue : nil) } ?? []
                let potty = choice.map { store.logEach(.potty, for: who, at: time, detail: $0, note: noteValue) } ?? []
                events = nappy + potty
            case .nappy, .potty:
                events = store.logEach(kind, for: who, at: time, detail: detail, note: noteValue,
                                       dose: kind == .nappy ? Self.colour(extra, for: detail) : nil)
            case .note:
                events = store.logEach(.note, for: who, at: time, note: noteValue)
            case .medicine:
                events = store.logEach(.medicine, for: who, at: time, detail: medicineName, note: noteValue,
                                       dose: doseValue.isEmpty ? nil : doseValue)
            case .temperature:
                events = store.logEach(.temperature, for: who, at: time, detail: place.isEmpty ? nil : place,
                                       note: noteValue, value: temperature ?? 0)
            case .vaccination:
                events = store.logEach(.vaccination, for: who, at: time, detail: vaccineName, note: noteValue)
            case .weight:
                events = store.logEach(.weight, for: who, at: time, note: noteValue, value: grams ?? 0)
            case .milestone:
                events = store.logEach(.milestone, for: who, at: time, detail: milestoneName, note: noteValue)
            case .care:
                events = store.logEach(.care, for: who, at: bookedVisit ? visitTime : time, detail: care, note: noteValue,
                                       dose: bookedVisit ? Event.booked : nil)
            case .pump:
                events = []
            }
            onSaved(events)
            // The entry is saved. A food this child has not had before lands on their shelf before the sheet closes.
            if let tried, let first = FoodLanding(child: who[0].displayName, before: tried, after: store.foodsTried(for: who[0])) {
                Haptics.success()
                plateProbe.raise()
                landing = first
                return
            }
        }
        // Played here, not from a view modifier: the sheet is already on its way out.
        Haptics.success()
        dismiss()
    }

    private func deleteEntry() {
        guard let event = editing else { return }
        Haptics.tap()
        dismiss()
        store.delete(event)
    }
}

/// Lets a Set hold Core Data objects by identity.
struct NSManagedObjectIDWrapper: Hashable {
    let id: NSManagedObjectID
    init(_ object: NSManagedObject) { id = object.objectID }
}

/// The day of an entry, in words, opening a calendar to pick another.
private struct DayButton: View {
    let label: String
    @Binding var date: Date
    @State private var picking = false

    var body: some View {
        Button { picking = true } label: {
            Text(LogSheet.dayName(date))
                .lineLimit(1)
                .fixedSize()
                .padding(.horizontal, 11)
                .padding(.vertical, 6)
                .background(Palette.input, in: Capsule())
                // Drawn small, but a full 44 points to the finger.
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
        .foregroundStyle(Palette.ink)
        .accessibilityLabel("\(label) day, \(LogSheet.dayName(date))")
        .popover(isPresented: $picking) {
            DatePicker(label, selection: dayOnly, in: ...Date.now, displayedComponents: .date)
                .datePickerStyle(.graphical)
                .labelsHidden()
                .padding()
                .frame(minWidth: 320)
                .presentationCompactAdaptation(.popover)
        }
    }

    /// Picking a day keeps the time of day, and closes the calendar.
    private var dayOnly: Binding<Date> {
        Binding(get: { date }, set: { day in
            let calendar = Calendar.current
            let time = calendar.dateComponents([.hour, .minute], from: date)
            let moved = calendar.date(bySettingHour: time.hour ?? 0, minute: time.minute ?? 0, second: 0, of: day) ?? day
            date = min(moved, .now)
            picking = false
        })
    }
}
