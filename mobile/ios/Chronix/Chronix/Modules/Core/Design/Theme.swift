//
//  Theme.swift
//  Chronix
//
//  Colours and small building blocks shared by every screen. Matches the web app.
//

import SwiftUI

enum Theme {
    static let cornerRadius: CGFloat = 12
}

extension View {
    /// The raised surface used for rows and panels.
    func card(padding: CGFloat = 16) -> some View {
        self.padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
    }
}

/// Initials on a colour that stays the same for a given name.
struct Avatar: View {
    let name: String
    var size: CGFloat = 40

    private var initials: String {
        let letters = name.split(separator: " ").prefix(2).compactMap(\.first)
        return letters.isEmpty ? "?" : String(letters).uppercased()
    }

    var body: some View {
        Text(initials)
            .font(.system(size: size * 0.36, weight: .semibold, design: .default))
            .foregroundStyle(.secondary)
            .frame(width: size, height: size)
            .background(Color(.tertiarySystemFill), in: Circle())
            .accessibilityHidden(true)
    }
}

struct AvatarStack: View {
    let names: [String]
    var max = 3

    var body: some View {
        HStack(spacing: -6) {
            ForEach(Array(names.prefix(max).enumerated()), id: \.offset) { _, name in
                Avatar(name: name, size: 26)
                    .background(Color(.secondarySystemGroupedBackground), in: Circle())
            }
            if names.count > max {
                Text("+\(names.count - max)")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .padding(.leading, 10)
            }
        }
        .accessibilityElement()
        .accessibilityLabel("\(names.count) guests")
    }
}

struct BrandMark: View {
    var size: CGFloat = 64

    var body: some View {
        Image(systemName: "calendar.badge.checkmark")
            .font(.system(size: size * 0.45, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(Color.accentColor, in: RoundedRectangle(cornerRadius: size * 0.28, style: .continuous))
    }
}

/// Icon and title at the top of a form card.
struct SectionHeader: View {
    let title: LocalizedStringKey
    let icon: String
    var detail: LocalizedStringKey?

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 28, height: 28)
                .background(Color.accentColor, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                .accessibilityHidden(true)
            Text(title).font(.headline)
            Spacer()
            if let detail {
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .contentTransition(.numericText())
            }
        }
    }
}
