//
//  SplashScreenView.swift
//  Chronix
//
//  Created by Jatin on 05/08/25.
//

import SwiftUI

public struct SplashScreenView: View {
    @State private var shown = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init() {}

    public var body: some View {
        ZStack {
            Color(.systemBackground).ignoresSafeArea()

            VStack(spacing: 16) {
                BrandMark(size: 72)
                    .scaleEffect(shown || reduceMotion ? 1 : 0.6)
                    .opacity(shown ? 1 : 0)
                VStack(spacing: 6) {
                    Text("Chronix")
                        .font(.title.weight(.semibold))
                    Text("Host events people remember")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .opacity(shown ? 1 : 0)
                .offset(y: shown || reduceMotion ? 0 : 12)
                .animation(Motion.gentle.delay(0.2), value: shown)
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.55, dampingFraction: 0.65)) { shown = true }
        }
    }
}
