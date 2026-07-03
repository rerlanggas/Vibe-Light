//
//  WidgetOrientation.swift
//  TrafficLight
//

enum WidgetOrientation: String, CaseIterable {
    case vertical
    case horizontal

    var label: String {
        switch self {
        case .vertical: return "Vertical"
        case .horizontal: return "Horizontal"
        }
    }
}
