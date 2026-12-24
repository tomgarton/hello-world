import CoreData
import SwiftUI

/// What the child form edits, for a new child or an existing one.
struct ChildDraft: Equatable {
    var name = ""
    var birthDate = Date.now
    /// False for a new child until the parent has picked the date. It decides
    /// which tiles show, so it is never guessed.
    var birthDateChosen = false
    var colour = 0
    var feeding: Feeding?
    var pottyTraining = false
    /// More about the birth, all optional. The weight is kept as it was typed, in the units being shown.
    var birthTime: Date?
    var birthPlace = ""
    var weightKilograms = "", weightPounds = "", weightOunces = ""

    init() {}

    init(child: Child) {
        name = child.name ?? ""
        birthDate = child.birthDate ?? .now
        birthDateChosen = true
        colour = Int(child.colourIndex)
        feeding = child.feeding
        pottyTraining = child.pottyTraining
        if let minutes = child.birthMinutes?.intValue {
            birthTime = Calendar.current.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: birthDate)
        }
        birthPlace = child.birthPlace ?? ""
        if let grams = child.birthWeight?.doubleValue {
            weightKilograms = Units.kilogramsText(grams)
            (weightPounds, weightOunces) = Units.poundsAndOunces(grams)
        }
    }

    /// The time born as minutes after midnight, or nil if none was given.
    var birthMinutesToSave: NSNumber? {
        guard let birthTime else { return nil }
        let parts = Calendar.current.dateComponents([.hour, .minute], from: birthTime)
        return NSNumber(value: (parts.hour ?? 0) * 60 + (parts.minute ?? 0))
    }
    var birthPlaceToSave: String? {
        let place = birthPlace.trimmingCharacters(in: .whitespacesAndNewlines)
        return place.isEmpty ? nil : String(place.prefix(24))
    }
    /// The weight in grams, from whichever units are being shown, or nil if none was given.
    var birthWeightToSave: NSNumber? {
        let grams = Units.pounds ? Units.grams(pounds: weightPounds, ounces: weightOunces) : Units.grams(kilograms: weightKilograms)
        return grams.map { NSNumber(value: $0) }
    }

    var ageMonths: Int {
        max(Calendar.current.dateComponents([.month], from: birthDate, to: .now).month ?? 0, 0)
    }

    /// Babies are asked how they feed; older children about the potty.
    var asksFeeding: Bool { birthDateChosen && ageMonths < 24 }
    var asksPotty: Bool { birthDateChosen && ageMonths >= 18 }

    var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    /// The name, and for a baby an answer to how they feed.
    var isComplete: Bool { !trimmedName.isEmpty && birthDateChosen && (!asksFeeding || feeding != nil) }

    /// What is still needed before the child can be added, or nil when nothing is.
    var missing: String? {
        if trimmedName.isEmpty { return "Add a name to carry on." }
        if !birthDateChosen { return "Choose a birth date to carry on." }
        if asksFeeding && feeding == nil { return "Choose how they feed to carry on." }
        return nil
    }

    /// An older child who was never asked about feeding gets "neither", so
    /// their Today shows only what applies to them.
    var feedingToSave: Feeding? { asksFeeding ? feeding : (feeding ?? .neither) }
    var pottyToSave: Bool { asksPotty && pottyTraining }
}

/// Name, birth date, colour, and the two setup questions that build Today.
struct ChildForm: View {
    @Binding var draft: ChildDraft
    /// The optional questions about the birth. Left off when a child is first added, to keep that short.
    var birthDetails = false
    /// The line saying what is still needed. Off where the screen says it beside its own button.
    var showsMissing = true
    /// True once "Choose" has been tapped here, so the date wheel is open and ready.
    @State private var picking = false


    var body: some View {
        Section {
            TextField("Name", text: $draft.name).spokenName("Name", typed: draft.name)
                .textContentType(.givenName)
                .typingRow()
            if draft.birthDateChosen && picking {
                // Open at once: no second tap, and nothing to close.
                VStack(alignment: .leading, spacing: 0) {
                    Text("Birth date").foregroundStyle(Palette.ink)
                    DatePicker("Birth date", selection: $draft.birthDate, in: ...Date.now, displayedComponents: .date)
                        .datePickerStyle(.wheel)
                        .labelsHidden()
                        .frame(maxWidth: .infinity)
                }
            } else if draft.birthDateChosen {
                DatePicker("Birth date", selection: $draft.birthDate, in: ...Date.now, displayedComponents: .date)
            } else {
                Button {
                    Haptics.selection()
                    // The keyboard goes, or the date wheel opens underneath it and the button pinned above it.
                    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                    draft.birthDateChosen = true
                    picking = true
                } label: {
                    HStack {
                        Text("Birth date").foregroundStyle(Palette.ink)
                        Spacer()
                        Text("Choose").fontWeight(.semibold).foregroundStyle(Palette.ink)
                            .padding(.horizontal, 12).frame(minHeight: 34)
                            .background(Palette.field, in: Capsule())
                    }
                }
                .accessibilityHint("Opens the date wheel, starting from today")
            }
        } footer: {
            if !draft.birthDateChosen {
                Text("Their age decides what shows on Today.")
            }
        }
        .listRowBackground(Palette.paper)
        if draft.asksFeeding {
            Section {
                ForEach([Feeding.bottle, .breast, .both, .neither]) { option in
                    choiceRow(option.title, isOn: draft.feeding == option) {
                        Haptics.selection()
                        draft.feeding = option
                    }
                }
            } header: {
                Text("How do they feed?")
            } footer: {
                Text("This decides which tiles show on Today. You can change it any time.")
            }
            .listRowBackground(Palette.paper)
        }
        if draft.asksPotty {
            Section {
                Toggle("Potty training", isOn: $draft.pottyTraining)
            } footer: {
                Text("Adds a Potty tile. Leave it off if not yet.")
            }
            .listRowBackground(Palette.paper)
        }
        if birthDetails {
            Section {
                if let time = draft.birthTime {
                    DatePicker("Time born", selection: Binding(get: { time }, set: { draft.birthTime = $0 }), displayedComponents: .hourAndMinute)
                    Button("Remove the time") { draft.birthTime = nil }.foregroundStyle(Palette.ink)
                } else {
                    Button {
                        Haptics.selection()
                        draft.birthTime = Calendar.current.date(bySettingHour: 12, minute: 0, second: 0, of: draft.birthDate) ?? draft.birthDate
                    } label: {
                        HStack {
                            Text("Time born").foregroundStyle(Palette.ink)
                            Spacer()
                            Text("Add").fontWeight(.semibold).foregroundStyle(Palette.ink)
                                .padding(.horizontal, 12).frame(minHeight: 34)
                                .background(Palette.field, in: Capsule())
                        }
                    }
                }
                HStack {
                    Text("Place born").foregroundStyle(Palette.ink)
                    TextField("Town or city", text: $draft.birthPlace)
                        .textContentType(.addressCity)
                        .multilineTextAlignment(.trailing)
                        .accessibilityLabel("Place born")
                }
                // In the units chosen under Settings, Units and words. It is stored once, so changing units keeps it.
                if Units.pounds {
                    HStack {
                        Text("Weight at birth").foregroundStyle(Palette.ink)
                        Spacer()
                        TextField("0", text: $draft.weightPounds).keyboardType(.numberPad).multilineTextAlignment(.trailing).frame(width: 44)
                            .accessibilityLabel("Weight at birth, pounds")
                        Text("lb").foregroundStyle(Palette.muted)
                        TextField("0", text: $draft.weightOunces).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 44)
                            .accessibilityLabel("Weight at birth, ounces")
                        Text("oz").foregroundStyle(Palette.muted)
                    }
                } else {
                    HStack {
                        Text("Weight at birth").foregroundStyle(Palette.ink)
                        Spacer()
                        TextField("0", text: $draft.weightKilograms).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 70)
                            .accessibilityLabel("Weight at birth, kilograms")
                        Text("kg").foregroundStyle(Palette.muted)
                    }
                }
            } header: {
                Text("More about the birth")
            } footer: {
                Text("Add any you like, or none.")
            }
            .listRowBackground(Palette.paper)
        }
        // Says what is still needed, so a greyed-out button is never a puzzle.
        if showsMissing, let missing = draft.missing {
            Section {
                Label(missing, systemImage: "arrow.up")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Palette.muted)
                    .listRowBackground(Color.clear)
            }
        }
        Section("Colour") {
            // Four a row, each with its name, so two close colours can still be told apart.
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 12) {
                ForEach(Palette.childColours.indices, id: \.self) { index in
                    Button {
                        Haptics.selection()
                        draft.colour = index
                    } label: {
                        VStack(spacing: 4) {
                            Circle()
                                .fill(Palette.childColours[index])
                                .frame(width: 44, height: 44)
                                .overlay(Circle().stroke(Palette.ink, lineWidth: draft.colour == index ? 3 : 0))
                                .overlay {
                                    if draft.colour == index {
                                        Image(systemName: "checkmark").font(.footnote.weight(.bold)).foregroundStyle(Palette.ink)
                                    }
                                }
                            Text(Palette.childColourNames[index])
                                .font(.footnote)
                                .foregroundStyle(draft.colour == index ? Palette.ink : Palette.muted)
                        }
                        .frame(maxWidth: .infinity)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Palette.childColourNames[index])
                    .accessibilityAddTraits(draft.colour == index ? .isSelected : [])
                }
            }
        }
        .listRowBackground(Palette.paper)
    }

    private func choiceRow(_ title: String, isOn: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Text(title).foregroundStyle(Palette.ink)
                Spacer()
                if isOn { Image(systemName: "checkmark").fontWeight(.semibold).foregroundStyle(Palette.ink) }
            }
            .contentShape(Rectangle())
        }
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

/// Add a child, from Today or the Family tab.
struct AddChildView: View {
    @EnvironmentObject private var store: FamilyStore
    @Environment(\.dismiss) private var dismiss
    @FetchRequest(sortDescriptors: []) private var children: FetchedResults<Child>
    @State private var draft = ChildDraft()
    /// The form as it opened, with the colour chosen for them.
    @State private var openedWith: ChildDraft?
    @State private var confirmingClose = false
    private var changed: Bool { openedWith.map { $0 != draft } ?? false }

    private func close() {
        if changed { confirmingClose = true } else { dismiss() }
    }

    /// The child just added: their mark is drawn before the sheet closes.
    @State private var added: Child?

    var body: some View {
        if let added {
            MedallionWelcomeMock(child: added, doneLabel: "Done") { dismiss() }
                .transition(.opacity)
        } else {
            form.transition(.opacity)
        }
    }

    private var form: some View {
        NavigationStack {
            Form { ChildForm(draft: $draft) }
                .scrollContentBackground(.hidden)
                .background(Palette.sand)
                .navigationTitle("Add a child")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Cancel") { close() } }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Add") {
                            let child = store.addChild(name: draft.trimmedName, birthDate: draft.birthDate, colourIndex: draft.colour,
                                                       feeding: draft.feedingToSave, pottyTraining: draft.pottyToSave)
                            Haptics.success()
                            withAnimation(.easeInOut(duration: 0.6)) { added = child }
                        }
                        .disabled(!draft.isComplete)
                    }
                }
                .closeWithoutSaving($confirmingClose, editing: false) { dismiss() }
                .onAppear {
                    guard openedWith == nil else { return }
                    draft.colour = children.count % Palette.childColours.count
                    openedWith = draft
                    // For filming the mark after adding: "-debugSettings addchild -debugAddChild Kit".
                    if let name = UserDefaults.standard.string(forKey: "debugAddChild") {
                        draft.name = name
                        draft.birthDate = Calendar.current.date(byAdding: .day, value: -40, to: .now) ?? .now
                        draft.birthDateChosen = true
                    }
                }
        }
        .foregroundStyle(Palette.ink)
        .askBeforeClosing(changed) { close() }
    }
}

/// A child's page: their details, and removing them.
struct ChildDetailView: View {
    @EnvironmentObject private var store: FamilyStore
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var child: Child
    @State private var draft = ChildDraft()
    /// The details as the page opened, to know whether anything has been changed since.
    @State private var openedWith: ChildDraft?
    @State private var confirmingClose = false
    private var changed: Bool { store.isParent && (openedWith.map { $0 != draft } ?? false) }
    @State private var confirmingDelete = false
    @State private var showingStamps = false
    @State private var confirmingAgain = false
    @State private var confirmingHide = false

    /// The timers hiding the child would end: "sleep timer is", "feed timer is" or "sleep and feed timers are".
    private var runningTimers: (words: String, many: Bool)? {
        let sleep = store.activeSleep(for: child) != nil, feed = store.activeFeed(for: child) != nil
        if sleep && feed { return ("sleep and feed timers are", true) }
        if sleep { return ("sleep timer is", false) }
        if feed { return ("feed timer is", false) }
        return nil
    }

    /// A row's label with an icon from our own set, in one colour (Tom, 6 December 2026).
    private static func row(_ title: String, _ icon: String) -> some View {
        Label {
            Text(title)
        } icon: {
            Image(icon + "-plain").resizable().renderingMode(.template).scaledToFit()
                .frame(width: 24, height: 24)
                .foregroundStyle(Palette.ink)
        }
    }

    var body: some View {
        Form {
            Section {
                NavigationLink { MilestonesView(child: child) } label: { Self.row("Milestones", "icon-milestone") }
                NavigationLink { FoodsView(child: child) } label: { Self.row("Foods", "icon-solids") }
                NavigationLink { GrowthView(child: child) } label: { Self.row("Growth", "icon-growth") }
                NavigationLink { EarnedStickersView(child: child) } label: { Self.row("Stickers", "icon-sticker") }
                if child.pottyTraining || !store.stickers(for: child).isEmpty {
                    Button { showingStamps = true } label: { Self.row("Stamp book", "icon-stamp") }
                }
                if store.isParent {
                    NavigationLink { SummaryView(child: child) } label: { Self.row("Summary for the doctor", "icon-summary") }
                }
            }
            // Every card on this page is the app's paper; without this these rows took the system's white.
            .listRowBackground(Palette.paper)
            if store.isParent {
            ChildForm(draft: $draft, birthDetails: true)
            Section {
                Button(child.archived ? "Show on Today again" : "Hide from Today") {
                    // Hiding ends a running sleep or feed, with no Undo, so it asks first when one is
                    // running (review, 4 December 2026). With nothing running it is still one tap.
                    if !child.archived, runningTimers != nil { confirmingHide = true }
                    else { store.setArchived(!child.archived, for: child) }
                }
                .confirmationDialog("Hide \(child.displayName) from Today?", isPresented: $confirmingHide, titleVisibility: .visible) {
                    Button("Hide and end \(runningTimers?.many == true ? "them" : "it")") { store.setArchived(true, for: child) }
                    Button("Keep it", role: .cancel) {}
                } message: {
                    Text(runningTimers.map { "\(child.displayName)'s \($0.words) running. Hiding ends \($0.many ? "them" : "it") now." } ?? "")
                }
            } footer: {
                Text(child.archived
                     ? "\(child.displayName) is hidden from Today and Insights. Everything logged for them is kept."
                     : "Hides \(child.displayName) from Today and Insights and keeps everything logged for them. You can bring them back any time.")
            }
            .listRowBackground(Palette.paper)
            Section {
                Button("Delete \(draft.trimmedName.isEmpty ? "this child" : draft.trimmedName)", role: .destructive) {
                    confirmingDelete = true
                }
                .foregroundStyle(Palette.waratah)
                .confirmationDialog("Delete \(child.displayName)?", isPresented: $confirmingDelete, titleVisibility: .visible) {
                    Button("Delete", role: .destructive) { confirmingAgain = true }
                    Button("Keep it", role: .cancel) {}
                } message: {
                    Text("This removes \(child.displayName) and everything logged for them, for everyone in the family.")
                }
            } footer: {
                Text("Deleting asks twice. A backup is made first, so you can bring them back.")
            }
            .listRowBackground(Palette.paper)
            } else {
                Section {
                    LabeledContent("Born") { Text(child.birthDate?.formatted(date: .abbreviated, time: .omitted) ?? "") }
                } footer: {
                    Text("\(store.whoToAsk.prefix(1).uppercased() + store.whoToAsk.dropFirst()) can change \(child.displayName)'s details.")
                }
                .listRowBackground(Palette.paper)
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.sand)
        .navigationTitle(child.displayName)
        .sheet(isPresented: $showingStamps) { StampBookView(children: [child]) }
        .navigationBarTitleDisplayMode(.inline)
        // With something changed, going back asks first, as the sheets do (Tom, 22 December 2026). The system's own
        // back button and the swipe cannot be made to ask, so they stand aside for this one only until it is saved.
        .navigationBarBackButtonHidden(changed)
        .closeWithoutSaving($confirmingClose, editing: true) { dismiss() }
        .toolbar {
            if changed {
                ToolbarItem(placement: .topBarLeading) {
                    Button { confirmingClose = true } label: { Image(systemName: "chevron.backward") }
                        .accessibilityLabel("Back")
                }
            }
            ToolbarItem(placement: .confirmationAction) {
                if store.isParent {
                    Button("Save") { save() }.disabled(!draft.isComplete)
                }
            }
        }
        .alert("Delete \(child.displayName) for everyone?", isPresented: $confirmingAgain) {
            Button("Delete \(child.displayName) and their entries", role: .destructive) {
                dismiss()
                store.delete(child)
            }
            Button("Keep it", role: .cancel) {}
        } message: {
            Text("\(child.displayName)'s entries will be gone from every iPhone in the family.")
        }
        .onAppear {
            guard openedWith == nil else { return }
            draft = ChildDraft(child: child)
            openedWith = draft
        }
    }

    private func save() {
        // A child from before medallions were written down has theirs fixed as it is now, before any change here.
        child.fixMedallion()
        child.name = draft.trimmedName
        child.birthDate = draft.birthDate
        child.colourIndex = Int16(draft.colour)
        child.feeding = draft.feedingToSave
        child.pottyTraining = draft.pottyToSave
        child.birthMinutes = draft.birthMinutesToSave
        child.birthPlace = draft.birthPlaceToSave
        child.birthWeight = draft.birthWeightToSave
        store.saveChild()
        dismiss()
    }
}
