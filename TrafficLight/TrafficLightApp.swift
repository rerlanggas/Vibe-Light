//
//  TrafficLightApp.swift
//  TrafficLight
//
//  Created by Rian Erlangga on 01/07/26.
//

import SwiftUI

@main
struct TrafficLightApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        Settings {
            EmptyView()
        }
    }
}
