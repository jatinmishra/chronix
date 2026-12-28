//
//  UnsavedChanges.swift
//  Chronix
//
//  Stops an editor from closing over unsaved work, by button or by swipe.
//

import SwiftUI
import UIKit

extension View {
    func confirmsDiscarding(_ hasChanges: Bool, isAsking: Binding<Bool>, discard: @escaping () -> Void) -> some View {
        interactiveDismissDisabled(hasChanges)
            .background(DismissAttemptDetector { isAsking.wrappedValue = true })
            .alert("Discard changes?", isPresented: isAsking) {
                Button("Discard changes", role: .destructive, action: discard)
                Button("Keep editing", role: .cancel) {}
            } message: {
                Text("You have unsaved changes that will be lost.")
            }
    }
}

/// SwiftUI can block a swipe-to-dismiss but does not report it, so this listens to UIKit.
/// Everything else is passed on to the delegate SwiftUI installed.
private struct DismissAttemptDetector: UIViewControllerRepresentable {
    let onAttempt: () -> Void

    func makeUIViewController(context: Context) -> Detector { Detector() }

    func updateUIViewController(_ detector: Detector, context: Context) {
        detector.onAttempt = onAttempt
        DispatchQueue.main.async { detector.install() }
    }

    final class Detector: UIViewController, UIAdaptivePresentationControllerDelegate {
        var onAttempt: () -> Void = {}
        private weak var original: UIAdaptivePresentationControllerDelegate?

        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            install()
        }

        func install() {
            var top: UIViewController = self
            while let parent = top.parent { top = parent }
            guard let presentation = top.presentationController, presentation.delegate !== self else { return }
            original = presentation.delegate
            presentation.delegate = self
        }

        func presentationControllerDidAttemptToDismiss(_ presentationController: UIPresentationController) {
            original?.presentationControllerDidAttemptToDismiss?(presentationController)
            onAttempt()
        }

        override func responds(to aSelector: Selector!) -> Bool {
            super.responds(to: aSelector) || (original?.responds(to: aSelector) ?? false)
        }

        override func forwardingTarget(for aSelector: Selector!) -> Any? { original }
    }
}
