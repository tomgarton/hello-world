import SwiftUI
import UIKit

extension View {
    /// On a sheet's content: while `changed`, a pull down runs `ask` and the sheet stays. A tap above
    /// it does nothing then, as iOS has it.
    /// SwiftUI can hold a sheet open (`interactiveDismissDisabled`) but does not say that someone tried to close
    /// it, so the sheet only sprang back without a word (Tom, 22 December 2026: "Yes, fix it").
    func askBeforeClosing(_ changed: Bool, ask: @escaping () -> Void) -> some View {
        interactiveDismissDisabled(changed)
            .background(CloseAttempts(ask: ask).frame(width: 0, height: 0).accessibilityHidden(true))
    }

    /// The question itself, in the same words on every sheet that saves.
    func closeWithoutSaving(_ asking: Binding<Bool>, editing: Bool, close: @escaping () -> Void) -> some View {
        alert("Close without saving?", isPresented: asking) {
            Button("Don't save", role: .destructive, action: close)
            Button("Keep editing", role: .cancel) {}
        } message: {
            Text(editing ? "Your changes aren't saved yet." : "What you've entered isn't saved yet.")
        }
    }
}

/// Listens on the sheet for a held-back attempt to close it.
private struct CloseAttempts: UIViewControllerRepresentable {
    let ask: () -> Void

    func makeUIViewController(context: Context) -> Listener { Listener() }
    func updateUIViewController(_ listener: Listener, context: Context) {
        listener.relay.ask = ask
        listener.attach()
    }

    final class Listener: UIViewController {
        let relay = Relay()

        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            attach()
        }

        func attach() {
            var top: UIViewController = self
            while let parent = top.parent { top = parent }
            guard top !== self, top.presentingViewController != nil, let sheet = top.presentationController,
                  sheet.delegate !== relay else { return }
            relay.others = sheet.delegate
            sheet.delegate = relay
            // UIKit does not hold on to a delegate. Kept by the sheet, it lasts until the sheet has gone.
            objc_setAssociatedObject(sheet, &Relay.key, relay, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        }
    }

    /// Stands in front of SwiftUI's own delegate, answers the one question, and passes everything else on.
    final class Relay: NSObject, UIAdaptivePresentationControllerDelegate {
        nonisolated(unsafe) static var key: UInt8 = 0
        /// Only ever touched by UIKit and SwiftUI, on the main thread.
        nonisolated(unsafe) weak var others: UIAdaptivePresentationControllerDelegate?
        var ask: () -> Void = {}

        func presentationControllerDidAttemptToDismiss(_ presentationController: UIPresentationController) {
            others?.presentationControllerDidAttemptToDismiss?(presentationController)
            ask()
        }

        nonisolated override func responds(to selector: Selector!) -> Bool {
            super.responds(to: selector) || (others as? NSObject)?.responds(to: selector) == true
        }

        nonisolated override func forwardingTarget(for selector: Selector!) -> Any? { others }
    }
}
