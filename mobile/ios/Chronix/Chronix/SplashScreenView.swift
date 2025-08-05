//
//  SplashScreenView.swift
//  Chronix
//
//  Created by Jatin on 05/08/25.
//

import SwiftUI

public struct SplashScreenView: View {
    public init() {}

    public var body: some View {
        ZStack {
            Color(UIColor.systemBackground)
                .edgesIgnoringSafeArea(.all)

            VStack(spacing: 16) {
                Image(systemName: "calendar.badge.checkmark")
                    .font(.system(size: 60))
                    .foregroundColor(.primary)

                Text("Welcome to Chronix")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .multilineTextAlignment(.center)

                Text("The effortless way to manage your events and guests. Organize, invite, and celebrate with ease.")
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
            .padding()
        }
    }
}
