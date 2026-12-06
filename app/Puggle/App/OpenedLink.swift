import Foundation

/// A link from a widget or the Lock Screen, waiting for Today to open its sheet. Today may not be on screen
/// yet (the app was closed, or first run, or the lock is up), so the link is held here until it is.
@MainActor
final class OpenedLink: ObservableObject {
    static let shared = OpenedLink()

    struct Pending: Equatable {
        let fact: String
        let childID: String
    }

    @Published var pending: Pending?
    /// The last link taken and when, so the same tap delivered twice is taken once.
    private var last: (url: URL, at: Date)?

    /// True if the address was one of Puggle's links.
    @discardableResult
    func open(_ url: URL) -> Bool {
        guard let link = PuggleLink.parse(url) else { return false }
        // One tap on a widget reaches the app twice: by SwiftUI's `onOpenURL` and by the scene delegate. The
        // second used to close the sheet the first had opened and open it again (Tom, 26 November 2026).
        if url == last?.url, let at = last?.at, Date.now.timeIntervalSince(at) < 2 { return true }
        last = (url, .now)
        pending = Pending(fact: link.fact, childID: link.child)
        return true
    }

    func take() -> Pending? {
        defer { pending = nil }
        return pending
    }
}
