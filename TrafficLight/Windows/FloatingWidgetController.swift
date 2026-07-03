//
//  FloatingWidgetController.swift
//  TrafficLight
//

import AppKit
import SwiftUI
import Combine

@MainActor
final class FloatingWidgetController {
    private static let sizeDefaultsKey = "widgetSize"
    private static let orientationDefaultsKey = "widgetOrientation"

    private(set) var size: WidgetSize
    private(set) var orientation: WidgetOrientation
    private var window: NSWindow?
    private var hostingView: NSHostingView<TrafficLightView>?
    private var cancellable: AnyCancellable?

    init() {
        let storedSize = UserDefaults.standard.string(forKey: Self.sizeDefaultsKey)
        size = storedSize.flatMap(WidgetSize.init(rawValue:)) ?? .medium

        let storedOrientation = UserDefaults.standard.string(forKey: Self.orientationDefaultsKey)
        orientation = storedOrientation.flatMap(WidgetOrientation.init(rawValue:)) ?? .horizontal
    }

    func show() {
        if window == nil {
            makeWindow()
        }
        window?.orderFrontRegardless()
    }

    func hide() {
        window?.orderOut(nil)
    }

    func setSize(_ newSize: WidgetSize) {
        size = newSize
        UserDefaults.standard.set(newSize.rawValue, forKey: Self.sizeDefaultsKey)
        applyLayoutChange()
    }

    func setOrientation(_ newOrientation: WidgetOrientation) {
        orientation = newOrientation
        UserDefaults.standard.set(newOrientation.rawValue, forKey: Self.orientationDefaultsKey)
        applyLayoutChange()
    }

    private func windowSize(for size: WidgetSize, orientation: WidgetOrientation) -> CGSize {
        let natural = size.windowSize
        switch orientation {
        case .vertical: return natural
        case .horizontal: return CGSize(width: natural.height, height: natural.width)
        }
    }

    private func applyLayoutChange() {
        guard let window, let hostingView else { return }
        hostingView.rootView = TrafficLightView(state: StatusWatcher.shared.state, size: size, orientation: orientation)

        let newSize = windowSize(for: size, orientation: orientation)
        var frame = window.frame
        let origin = NSPoint(x: frame.maxX - newSize.width, y: frame.maxY - newSize.height)
        frame.size = newSize
        frame.origin = origin
        window.setFrame(frame, display: true, animate: true)
    }

    private func makeWindow() {
        let hosting = NSHostingView(
            rootView: TrafficLightView(state: StatusWatcher.shared.state, size: size, orientation: orientation)
        )

        let panel = NSWindow(
            contentRect: NSRect(origin: .zero, size: windowSize(for: size, orientation: orientation)),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        panel.level = .floating
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.isMovableByWindowBackground = true
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary]
        panel.hidesOnDeactivate = false
        panel.contentView = hosting

        if let screen = NSScreen.main {
            let origin = NSPoint(
                x: screen.visibleFrame.maxX - panel.frame.width,
                y: screen.visibleFrame.maxY - panel.frame.height
            )
            panel.setFrameOrigin(origin)
        }

        window = panel
        hostingView = hosting

        cancellable = StatusWatcher.shared.$state
            .receive(on: DispatchQueue.main)
            .sink { [weak self] state in
                guard let self else { return }
                self.hostingView?.rootView = TrafficLightView(state: state, size: self.size, orientation: self.orientation)
            }
    }
}
