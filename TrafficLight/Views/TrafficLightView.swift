//
//  TrafficLightView.swift
//  TrafficLight
//

import SwiftUI

struct TrafficLightView: View {
    let state: TrafficState
    var size: WidgetSize = .medium
    var orientation: WidgetOrientation = .vertical

    private var layout: AnyLayout {
        switch orientation {
        case .vertical: return AnyLayout(VStackLayout(spacing: size.spacing))
        case .horizontal: return AnyLayout(HStackLayout(spacing: size.spacing))
        }
    }

    var body: some View {
        layout {
            lamp(.red)
            lamp(.orange)
            lamp(.green)
        }
        .padding(size.padding)
        .background(
            RoundedRectangle(cornerRadius: size.padding, style: .continuous)
                .fill(Color.black.opacity(0.85))
        )
    }

    private func lamp(_ lamp: TrafficState) -> some View {
        let isActive = lamp == state
        return Circle()
            .fill(lamp.color.opacity(isActive ? 1 : 0.22))
            .frame(width: size.lampSize, height: size.lampSize)
            .shadow(color: isActive ? lamp.color : .clear, radius: isActive ? size.lampSize * 0.6 : 0)
    }
}

#Preview("Red") {
    TrafficLightView(state: .red)
}

#Preview("Orange") {
    TrafficLightView(state: .orange)
}

#Preview("Green") {
    TrafficLightView(state: .green)
}

#Preview("Horizontal") {
    TrafficLightView(state: .orange, orientation: .horizontal)
}
