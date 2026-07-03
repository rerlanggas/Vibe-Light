//
//  AppDelegate.swift
//  TrafficLight
//

import AppKit
import SwiftUI
import Combine

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    static private(set) var shared: AppDelegate!

    let widgetController = FloatingWidgetController()

    private var statusItem: NSStatusItem?
    private var stateMenuItem: NSMenuItem?
    private var widgetMenuItem: NSMenuItem?
    private var sizeMenuItems: [NSMenuItem] = []
    private var orientationMenuItems: [NSMenuItem] = []
    private var cancellable: AnyCancellable?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        AppDelegate.shared = self

        setupStatusItem()

        if UserDefaults.standard.bool(forKey: "showFloatingWidget") {
            widgetController.show()
        }

        cancellable = StatusWatcher.shared.$state
            .receive(on: DispatchQueue.main)
            .sink { [weak self] state in
                self?.updateStatusItem(for: state)
            }
    }

    private func setupStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        let menu = NSMenu()

        let stateItem = NSMenuItem(title: TrafficState.green.label, action: nil, keyEquivalent: "")
        stateItem.isEnabled = false
        menu.addItem(stateItem)
        stateMenuItem = stateItem

        menu.addItem(.separator())

        let widgetItem = NSMenuItem(title: "Show Floating Widget", action: #selector(toggleWidget), keyEquivalent: "")
        widgetItem.target = self
        widgetItem.state = UserDefaults.standard.bool(forKey: "showFloatingWidget") ? .on : .off
        menu.addItem(widgetItem)
        widgetMenuItem = widgetItem

        let sizeParentItem = NSMenuItem(title: "Widget Size", action: nil, keyEquivalent: "")
        let sizeMenu = NSMenu()
        for widgetSize in WidgetSize.allCases {
            let item = NSMenuItem(title: widgetSize.label, action: #selector(selectWidgetSize(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = widgetSize
            item.state = widgetSize == widgetController.size ? .on : .off
            sizeMenu.addItem(item)
            sizeMenuItems.append(item)
        }
        sizeParentItem.submenu = sizeMenu
        menu.addItem(sizeParentItem)

        let orientationParentItem = NSMenuItem(title: "Widget Orientation", action: nil, keyEquivalent: "")
        let orientationMenu = NSMenu()
        for widgetOrientation in WidgetOrientation.allCases {
            let item = NSMenuItem(
                title: widgetOrientation.label,
                action: #selector(selectWidgetOrientation(_:)),
                keyEquivalent: ""
            )
            item.target = self
            item.representedObject = widgetOrientation
            item.state = widgetOrientation == widgetController.orientation ? .on : .off
            orientationMenu.addItem(item)
            orientationMenuItems.append(item)
        }
        orientationParentItem.submenu = orientationMenu
        menu.addItem(orientationParentItem)

        menu.addItem(.separator())

        let quitItem = NSMenuItem(title: "Quit", action: #selector(quit), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        item.menu = menu
        statusItem = item
        updateStatusItem(for: StatusWatcher.shared.state)
    }

    private func updateStatusItem(for state: TrafficState) {
        guard let button = statusItem?.button else { return }
        button.attributedTitle = NSAttributedString(
            string: "●",
            attributes: [
                .foregroundColor: NSColor(state.color),
                .font: NSFont.systemFont(ofSize: 16, weight: .bold)
            ]
        )
        stateMenuItem?.title = state.label
    }

    @objc private func toggleWidget(_ sender: NSMenuItem) {
        let newValue = sender.state != .on
        sender.state = newValue ? .on : .off
        UserDefaults.standard.set(newValue, forKey: "showFloatingWidget")
        if newValue {
            widgetController.show()
        } else {
            widgetController.hide()
        }
    }

    @objc private func selectWidgetSize(_ sender: NSMenuItem) {
        guard let selected = sender.representedObject as? WidgetSize else { return }
        widgetController.setSize(selected)
        for item in sizeMenuItems {
            item.state = (item.representedObject as? WidgetSize) == selected ? .on : .off
        }
    }

    @objc private func selectWidgetOrientation(_ sender: NSMenuItem) {
        guard let selected = sender.representedObject as? WidgetOrientation else { return }
        widgetController.setOrientation(selected)
        for item in orientationMenuItems {
            item.state = (item.representedObject as? WidgetOrientation) == selected ? .on : .off
        }
    }

    @objc private func quit() {
        NSApplication.shared.terminate(nil)
    }
}
