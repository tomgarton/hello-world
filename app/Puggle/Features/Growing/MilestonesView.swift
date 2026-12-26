import SwiftUI

/// A child's milestones in order, with their age worked out for each.
struct MilestonesView: View {
    @EnvironmentObject private var store: FamilyStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ObservedObject var child: Child

    @State private var adding = false
    @State private var editing: EditTarget?
    @State private var celebrating: String?

    var body: some View {
        let milestones = store.milestones(for: child)
        List {
            if milestones.isEmpty {
                Text("First smiles, first steps, and anything else worth remembering.")
                    .foregroundStyle(Palette.muted)
                    .listRowBackground(Palette.paper)
            }
            ForEach(milestones) { event in
                Button { editing = EditTarget(event: event) } label: {
                    HStack(spacing: 12) {
                        ActivityIcon(.milestone, size: 26)
                            .frame(width: 40, height: 40)
                            .background(Palette.field, in: Circle())
                        VStack(alignment: .leading, spacing: 2) {
                            Text(event.summary).font(.body.weight(.medium))
                            if let at = event.startedAt {
                                Text(when(at)).font(.subheadline).foregroundStyle(Palette.muted)
                            }
                        }
                        Spacer(minLength: 0)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .listRowBackground(Palette.paper)
                .accessibilityHint("Opens this milestone to change it")
            }
            if store.canLog {
                Button("Add a milestone") { adding = true }
                    .listRowBackground(Palette.paper)
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.sand)
        .foregroundStyle(Palette.ink)
        .navigationTitle("\(child.displayName)'s milestones")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $adding, onDismiss: {
            // The hooray waits for the sheet to go, so the two never overlap.
            if let title = pendingTitle {
                pendingTitle = nil
                if wrapped {
                    // No slide up from the foot: the colour grows in by itself.
                    var plain = Transaction()
                    plain.disablesAnimations = true
                    withTransaction(plain) { celebrating = title }
                } else {
                    withAnimation(reduceMotion ? nil : .spring(duration: 0.5)) { celebrating = title }
                }
            }
        }) {
            LogSheet(kind: .milestone, children: [child]) { events in
                pendingTitle = events.first?.detail
                pendingWhen = events.first?.startedAt.map { when($0) }
            }
        }
        .sheet(item: $editing) { target in
            if store.canChange(target.event) {
                LogSheet(kind: .milestone, children: [child], editing: target.event)
            } else {
                EntryDetailView(event: target.event)
            }
        }
        // The first arrives wrapped, in the child's colour, and waits for a tap (Tom, 11 December 2026). It has
        // a cover of its own, so the title, the back button and the menu are under it. The sheet has gone by
        // then, so nothing is stacked. The yellow hooray it replaced is kept: "-debugFirst hooray".
        .fullScreenCover(isPresented: Binding(get: { wrapped && celebrating != nil }, set: { if !$0 { celebrating = nil } })) {
            FirstCover(name: child.displayName, title: celebrating ?? "", colour: Palette.childColour(child.colourIndex), when: pendingWhen) {
                var plain = Transaction()
                plain.disablesAnimations = true
                withTransaction(plain) { celebrating = nil }
            }
        }
        .overlay {
            if wrapped {
                // The wrapped first covers the whole screen from its own cover, below.
            } else if let title = celebrating {
                Hooray(name: child.displayName, title: title) {
                    withAnimation(reduceMotion ? nil : .easeOut(duration: 0.25)) { celebrating = nil }
                }
                .transition(.opacity)
            }
        }
    }

    @State private var pendingTitle: String?
    /// When the new milestone happened, in words, for the wrapped first.
    @State private var pendingWhen: String?

    /// The wrapped first, unless the yellow hooray is asked for.
    private var wrapped: Bool { UserDefaults.standard.string(forKey: "debugFirst") != "hooray" }

    /// "12 August 2026, at 3 months".
    private func when(_ date: Date) -> String {
        let day = date.formatted(.dateTime.day().month(.wide).year())
        let age = child.ageText(at: date)
        return age.isEmpty ? day : "\(day), at \(age)"
    }
}

/// A new milestone waiting to be shown wrapped, from somewhere other than the Milestones page.
struct FirstPresent: Identifiable {
    let id = UUID()
    let name: String
    let title: String
    let colour: Color
    let when: String?

    init(_ event: Event, child: Child) {
        name = child.displayName
        title = event.detail ?? "Milestone"
        colour = Palette.childColour(child.colourIndex)
        when = event.startedAt.map { date in
            let day = date.formatted(.dateTime.day().month(.wide).year())
            let age = child.ageText(at: date)
            return age.isEmpty ? day : "\(day), at \(age)"
        }
    }

    /// The wrapped first, unless the yellow hooray is asked for ("-debugFirst hooray"), which only the
    /// Milestones page shows.
    static var wrapped: Bool { UserDefaults.standard.string(forKey: "debugFirst") != "hooray" }

    /// One for each new milestone that has a child.
    static func all(for events: [Event]) -> [FirstPresent] {
        guard wrapped else { return [] }
        return events.flatMap { event in
            (event.children ?? []).sorted { $0.displayName < $1.displayName }.map { FirstPresent(event, child: $0) }
        }
    }
}

/// Shows the presents waiting, one at a time, each on a clear cover of its own.
struct FirstPresents: ViewModifier {
    @Binding var presents: [FirstPresent]

    func body(content: Content) -> some View {
        content.fullScreenCover(isPresented: Binding(get: { !presents.isEmpty }, set: { if !$0 { presents = [] } })) {
            if let present = presents.first {
                FirstCover(name: present.name, title: present.title, colour: present.colour, when: present.when) {
                    var plain = Transaction()
                    plain.disablesAnimations = true
                    withTransaction(plain) { if !presents.isEmpty { presents.removeFirst() } }
                }
                .id(present.id)
            }
        }
    }
}

/// The wrapped first on a clear cover of its own. It fades by itself before the cover goes.
struct FirstCover: View {
    let name: String
    let title: String
    let colour: Color
    var when: String? = nil
    let onDone: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var gone = false
    /// Held, so the words stay while it fades.
    @State private var held: String?

    var body: some View {
        FirstMoment(name: name, title: held ?? title, colour: colour, when: when) {
            withAnimation(.easeOut(duration: reduceMotion ? 0.1 : 0.25)) { gone = true }
            Task {
                try? await Task.sleep(for: .seconds(reduceMotion ? 0.1 : 0.25))
                onDone()
            }
        }
        .opacity(gone ? 0 : 1)
        .presentationBackground(.clear)
        .onAppear { held = title }
    }
}

/// The yellow hooray, kept behind "-debugFirst hooray": the wrapped first took its place on 11 December 2026.
/// Tap anywhere, or wait, and it goes.
private struct Hooray: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let name: String
    let title: String
    let onDone: () -> Void

    /// The windup: she gathers for a moment, then lets go.
    @State private var wound = false
    @State private var burst = false

    var body: some View {
        ZStack {
            Palette.wattle.ignoresSafeArea()
            // Stars stand in for the quatrefoils and the shiny sticker.
            ForEach(0..<10, id: \.self) { index in
                let angle = Double(index) / 10 * 2 * .pi
                Image(systemName: "star.fill")
                    .font(.system(size: index.isMultiple(of: 2) ? 30 : 20))
                    .foregroundStyle(Palette.fixedPaper)
                    .offset(x: cos(angle) * (burst ? 150 : 40), y: sin(angle) * (burst ? 210 : 60))
                    .opacity(burst ? 1 : 0)
                    .accessibilityHidden(true)
            }
            // Confetti goes up from behind her as she lets go, and falls past the words.
            // Paper since 20 December 2026, as the wrapped first has.
            Group {
                if ConfettiAir.chosen {
                    PaperConfetti(trigger: burst, from: UnitPoint(x: 0.5, y: 0.52))
                } else {
                    ParticleBurst(kind: .milestone, trigger: burst, from: UnitPoint(x: 0.5, y: 0.52))
                }
            }
            .ignoresSafeArea()
            VStack(spacing: 10) {
                PuggleStanding(height: 170)
                    .scaleEffect(burst ? 1 : (wound ? 0.72 : 0.85), anchor: .bottom)
                Text("A first").displayFont(54)
                    .scaleEffect(burst ? 1 : 0.6)
                    .opacity(burst ? 1 : 0)
                Text("\(name): \(title)")
                    .font(.title3.weight(.semibold))
                    .multilineTextAlignment(.center)
                    .opacity(burst ? 1 : 0)
            }
            .foregroundStyle(Palette.fixedInk)
            .padding(24)
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: onDone)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityHint("Closes")
        .task {
            // The haptic has its own windup, timed to the squash and release below.
            Haptics.celebrate()
            if reduceMotion {
                burst = true
            } else {
                // Every big action needs a windup: a short squash, then the release.
                withAnimation(.easeIn(duration: 0.28)) { wound = true }
                try? await Task.sleep(for: .seconds(0.28))
                withAnimation(.spring(duration: 0.6, bounce: 0.35)) { burst = true }
            }
            try? await Task.sleep(for: .seconds(3))
            onDone()
        }
    }
}
