//
//  WidgetSize.swift
//  TrafficLight
//

import CoreGraphics

enum WidgetSize: String, CaseIterable {
    case small
    case medium
    case large

    var label: String {
        switch self {
        case .small: return "Small"
        case .medium: return "Medium"
        case .large: return "Large"
        }
    }

    var lampSize: CGFloat {
        switch self {
        case .small: return 20
        case .medium: return 32
        case .large: return 44
        }
    }

    var spacing: CGFloat {
        switch self {
        case .small: return 8
        case .medium: return 12
        case .large: return 16
        }
    }

    var padding: CGFloat {
        switch self {
        case .small: return 10
        case .medium: return 14
        case .large: return 18
        }
    }

    var windowSize: CGSize {
        CGSize(
            width: lampSize + padding * 2,
            height: lampSize * 3 + spacing * 2 + padding * 2
        )
    }
}
