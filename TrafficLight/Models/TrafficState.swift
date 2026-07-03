//
//  TrafficState.swift
//  TrafficLight
//

import SwiftUI

enum TrafficState: String, Codable, CaseIterable {
    case red
    case orange
    case green

    var color: Color {
        switch self {
        case .red: return Color(red: 0.95, green: 0.18, blue: 0.16)
        case .orange: return Color(red: 1.0, green: 0.6, blue: 0.0)
        case .green: return Color(red: 0.16, green: 0.82, blue: 0.35)
        }
    }

    var label: String {
        switch self {
        case .red: return "Working"
        case .orange: return "Needs attention"
        case .green: return "Ready"
        }
    }
}

struct StatusPayload: Codable {
    let state: TrafficState
    let event: String?
    let session_id: String?
    let ts: Int
}
