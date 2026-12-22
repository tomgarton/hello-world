import SwiftUI

/// The copies of the family kept on this iPhone, and the two ways to go back to one.
struct BackupsView: View {
    @EnvironmentObject private var store: FamilyStore
    @State private var entries: [BackupEntry] = []
    @State private var opened: BackupEntry?
    @State private var note: String?

    var body: some View {
        List {
            Section {
                Text("A copy of the children, entries and medicine rules is kept each day the app is opened, and before anything that's hard to undo.")
                Text("Copies stay on this iPhone, and are part of the iPhone's own iCloud backup if that's on.")
            }
            .listRowBackground(Palette.paper)

            Section {
                Button("Back up now") {
                    Haptics.tap()
                    note = store.backUp(.manual) == nil ? "There's nothing to back up yet." : "Backed up."
                    reload()
                }
            } footer: {
                if let note { Text(note) }
            }
            .listRowBackground(Palette.paper)

            Section {
                if entries.isEmpty {
                    Text("No backups yet. The first is made the next time the app opens with something logged.")
                        .foregroundStyle(Palette.muted)
                }
                ForEach(entries) { entry in
                    Button {
                        opened = entry
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(entry.takenAt.formatted(.dateTime.weekday(.wide).day().month(.wide).hour().minute()))
                                    .font(.headline)
                                Text("\(entry.reason) · \(Self.count(entry.children, "child", "children")) · \(Self.count(entry.entries, "entry", "entries"))")
                                    .font(.subheadline)
                                    .foregroundStyle(Palette.muted)
                            }
                            Spacer(minLength: 0)
                            Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Palette.muted)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            } header: {
                Text("Backups")
            } footer: {
                Text("Every one from the last 14 days is kept, then one a week for about 3 months.")
            }
            .listRowBackground(Palette.paper)
        }
        .scrollContentBackground(.hidden)
        .background(Palette.sand)
        .foregroundStyle(Palette.ink)
        .navigationTitle("Backups")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear(perform: reload)
        .onReceive(store.objectWillChange) { _ in DispatchQueue.main.async { reload() } }
        .sheet(item: $opened, onDismiss: reload) { BackupSheet(entry: $0) }
    }

    private func reload() { entries = store.backups.entries }

    static func count(_ n: Int, _ one: String, _ many: String) -> String { "\(n) \(n == 1 ? one : many)" }
}

/// One backup: what it holds, and what can be done with it.
private struct BackupSheet: View {
    @EnvironmentObject private var store: FamilyStore
    @Environment(\.dismiss) private var dismiss
    let entry: BackupEntry
    @State private var confirmingExact = false
    @State private var confirmingAgain = false
    @State private var confirmingBring = false
    @State private var copy: FamilySnapshot?
    @State private var origin = BackupOrigin.this
    @State private var result: String?

    var body: some View {
        NavigationStack {
            List {
                Section {
                    LabeledContent("Made") { Text(entry.takenAt.formatted(date: .abbreviated, time: .shortened)) }
                    LabeledContent("Why") { Text(entry.reason) }
                    LabeledContent("Holds") {
                        Text("\(BackupsView.count(entry.children, "child", "children")), \(BackupsView.count(entry.entries, "entry", "entries"))")
                    }
                    if !names.isEmpty { LabeledContent("Children") { Text(names) } }
                }
                .listRowBackground(Palette.paper)

                if store.isParent {
                    Section {
                        Button("Bring back what's missing") {
                            look()
                            if origin == .this { bringBack() } else { confirmingBring = true }
                        }
                        .confirmationDialog("Add these to the family you're in now?", isPresented: $confirmingBring, titleVisibility: .visible) {
                            Button("Bring them back here") { bringBack() }
                            Button("Keep things as they are", role: .cancel) {}
                        } message: {
                            Text("\(whose) Everyone in this family will see what's added.")
                        }
                    } footer: {
                        Text("Adds back any child, entry or medicine rule that is in this backup and not in the app now. Nothing is removed, so what has been logged since is kept.")
                    }
                    .listRowBackground(Palette.paper)

                    Section {
                        if let copy, !store.canGoBackExactly(to: copy) {
                            Text("This backup is of a different family, so the family you joined can't be made to match it.")
                                .foregroundStyle(Palette.muted)
                        } else {
                            Button("Go back to exactly this", role: .destructive) { look(); confirmingExact = true }
                                .foregroundStyle(Palette.waratah)
                        }
                    } footer: {
                        if copy.map(store.canGoBackExactly) ?? true { Text("Makes the family what it was at this moment. Anything logged since goes. A backup of how things are now is made first, so this can be taken back.") }
                    }
                    .listRowBackground(Palette.paper)
                } else {
                    Section {
                        Text("\(store.whoToAsk.prefix(1).uppercased() + store.whoToAsk.dropFirst()) can go back to a backup.")
                            .foregroundStyle(Palette.muted)
                    }
                    .listRowBackground(Palette.paper)
                }

                Section {
                    ShareLink(item: store.backups.url(for: entry)) {
                        Label("Save a copy to Files", systemImage: "square.and.arrow.up")
                    }
                } footer: {
                    Text("The whole backup as one file, to keep somewhere else such as iCloud Drive.")
                }
                .listRowBackground(Palette.paper)

                if let result {
                    Text(result).font(.footnote.weight(.semibold)).listRowBackground(Color.clear)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Palette.sand)
            .foregroundStyle(Palette.ink)
            .navigationTitle("Backup")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
            }
            .confirmationDialog("Go back to this backup?", isPresented: $confirmingExact, titleVisibility: .visible) {
                Button("Go back", role: .destructive) { confirmingAgain = true }
                Button("Keep things as they are", role: .cancel) {}
            } message: {
                let everywhere = Persistence.cloudSyncEnabled ? ", on every iPhone in the family" : ""
                if origin == .this {
                    Text("Everything logged since \(entry.takenAt.formatted(date: .abbreviated, time: .shortened)) will go\(everywhere).")
                } else {
                    Text("\(whose) What's in the backup takes the place of everything in this family now\(everywhere).")
                }
            }
            .alert(origin == .this ? "Lose what's been logged since?" : "Replace everything in this family?", isPresented: $confirmingAgain) {
                Button("Go back to this backup", role: .destructive) { goBack() }
                Button("Keep things as they are", role: .cancel) {}
            } message: {
                Text("A backup of how things are now is made first.")
            }
        }
        .presentationDetents([.large])
        .onAppear(perform: look)
    }

    /// Reads the copy, and whose it is. Again at each button, since the family on screen can change.
    private func look() {
        copy = copy ?? store.backups.load(entry)
        origin = copy.map(store.origin) ?? .this
    }

    private var names: String {
        (copy?.children ?? []).sorted { ($0.createdAt ?? .distantPast) < ($1.createdAt ?? .distantPast) }
            .compactMap(\.name).filter { !$0.isEmpty }.formatted(.list(type: .and))
    }

    /// Said before anything is done with a backup that may not be of this family.
    private var whose: String {
        let holds = names.isEmpty ? "" : " It holds \(names)."
        return (origin == .another ? "This backup is of a different family." : "This backup is too old to say which family it's of.") + holds
    }

    private func bringBack() {
        guard let copy = store.backups.load(entry) else { result = "This backup couldn't be read."; return }
        let back = store.restoreMissing(from: copy)
        Haptics.success()
        result = back.isNothing ? "Nothing was missing."
            : "Brought back \(BackupsView.count(back.children, "child", "children")), \(BackupsView.count(back.entries, "entry", "entries")) and \(BackupsView.count(back.rules, "medicine rule", "medicine rules"))."
    }

    private func goBack() {
        guard let copy = store.backups.load(entry) else { result = "This backup couldn't be read."; return }
        result = store.restoreExactly(from: copy, knowing: origin) ? "Done. The family is as it was then." : "That didn't go through. Nothing was changed."
        Haptics.success()
    }
}

#if DEBUG
extension FamilyStore {
    /// One backup on a shelf of its own, away from this phone's real ones: of this family ("mine"), of
    /// another, or from before backups said whose they were ("old").
    func fillBackupsForChecking(_ whose: String) {
        backups = BackupShelf(directory: FileManager.default.temporaryDirectory.appendingPathComponent("backups-\(UUID().uuidString)"))
        guard var copy = snapshot(reason: .daily) else { return }
        if whose != "mine" { copy.familyID = whose == "another" ? UUID() : nil }
        backups.save(copy)
        objectWillChange.send()
    }
}
#endif
