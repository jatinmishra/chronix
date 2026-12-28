//
//  EventStatusBadge.swift
//  Chronix
//
//  Created by Jatin on 05/08/25.
//

import SwiftUI

struct EventStatusBadge: View {
    let status: EventStatus

    private var style: (text: LocalizedStringKey, color: Color) {
        switch status {
        case .live: return ("Live now", .green)
        case .upcoming: return ("Upcoming", .accentColor)
        case .past: return ("Ended", .secondary)
        }
    }

    var body: some View {
        Text(style.text)
            .font(.caption2.weight(.semibold))
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .background(style.color.opacity(0.14), in: Capsule())
            .foregroundStyle(style.color)
    }
}
