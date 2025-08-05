//
//  EventStatusBadge.swift
//  Chronix
//
//  Created by Jatin on 05/08/25.
//

import SwiftUI

struct EventStatusBadge: View {
    let event: EventEntity

    private var status: (text: String, color: Color) {
        let now = Date()
        guard let start = event.startDateTime, let end = event.endDateTime else {
            return ("Unknown", .gray)
        }

        if now > end {
            return ("Completed", .gray)
        }
        if now >= start && now <= end {
            return ("Running", .green)
        }
        return ("Upcoming", .blue)
    }

    var body: some View {
        Text(status.text)
            .font(.caption2)
            .fontWeight(.medium)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(status.color.opacity(0.15))
            .foregroundColor(status.color)
            .cornerRadius(12)
    }
}
