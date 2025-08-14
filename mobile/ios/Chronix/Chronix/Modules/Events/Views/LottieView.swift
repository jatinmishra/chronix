//
//  LottieView.swift
//  Chronix
//
//  Created by Jatin on 13/08/25.
//

import SwiftUI
import Lottie

/// A SwiftUI view that plays a Lottie animation.
public struct LottieView: UIViewRepresentable {
    let name: String
    let loopMode: LottieLoopMode
    var onAnimationFinished: (() -> Void)?

    public init(name: String, loopMode: LottieLoopMode = .playOnce, onAnimationFinished: (() -> Void)? = nil) {
        self.name = name
        self.loopMode = loopMode
        self.onAnimationFinished = onAnimationFinished
    }

    public func makeUIView(context: Context) -> UIView {
        let view = UIView(frame: .zero)
        let animationView = LottieAnimationView()
        animationView.animation = LottieAnimation.named(name)
        animationView.contentMode = .scaleAspectFit
        animationView.loopMode = loopMode
        
        animationView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(animationView)
        
        NSLayoutConstraint.activate([
            animationView.heightAnchor.constraint(equalTo: view.heightAnchor),
            animationView.widthAnchor.constraint(equalTo: view.widthAnchor),
        ])

        // Play the animation and call the completion handler
        animationView.play { finished in
            if finished {
                onAnimationFinished?()
            }
        }
        
        return view
    }

    public func updateUIView(_ uiView: UIView, context: Context) {}
}
