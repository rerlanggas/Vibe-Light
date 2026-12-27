//
//  StatusWatcher.swift
//  TrafficLight
//

import Foundation
import Combine

@MainActor
final class StatusWatcher: ObservableObject {
    static let shared = StatusWatcher()

    @Published private(set) var state: TrafficState = .green
    @Published private(set) var lastEventDescription: String = "Idle"

    private static let staleAfterSeconds: TimeInterval = 900
    private static let staleCheckInterval: TimeInterval = 20
    private static let debounceInterval: TimeInterval = 0.2

    private let statusDir: URL
    private let statusFile: URL

    private var directoryFD: Int32 = -1
    private var dispatchSource: DispatchSourceFileSystemObject?
    private var debounceTask: Task<Void, Never>?
    private var staleTimer: Timer?
    private var lastPayload: StatusPayload?

    private init() {
        let home = FileManager.default.homeDirectoryForCurrentUser
        statusDir = home.appendingPathComponent(".claude/traffic-light", isDirectory: true)
        statusFile = statusDir.appendingPathComponent("status.json")

        try? FileManager.default.createDirectory(at: statusDir, withIntermediateDirectories: true)

        reload()
        startWatching()
        startStaleTimer()
    }

    private func startWatching() {
        directoryFD = open(statusDir.path, O_EVTONLY)
        guard directoryFD >= 0 else { return }

        let source = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: directoryFD,
            eventMask: [.write, .rename],
            queue: DispatchQueue.global(qos: .utility)
        )
        source.setEventHandler { [weak self] in
            Task { @MainActor in
                self?.scheduleReload()
            }
        }
        source.setCancelHandler { [directoryFD] in
            close(directoryFD)
        }
        source.resume()
        dispatchSource = source
    }

    private func scheduleReload() {
        debounceTask?.cancel()
        debounceTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(Self.debounceInterval * 1_000_000_000))
            guard !Task.isCancelled else { return }
            self?.reload()
        }
    }

    private func reload() {
        guard let data = try? Data(contentsOf: statusFile),
              let payload = try? JSONDecoder().decode(StatusPayload.self, from: data) else {
            return
        }
        lastPayload = payload
        state = payload.state
        lastEventDescription = payload.event ?? payload.state.label
    }

    private func startStaleTimer() {
        staleTimer = Timer.scheduledTimer(withTimeInterval: Self.staleCheckInterval, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.checkStale()
            }
        }
    }

    private func checkStale() {
        guard let payload = lastPayload, state != .green else { return }
        let age = Date().timeIntervalSince1970 - Double(payload.ts)
        if age > Self.staleAfterSeconds {
            state = .green
            lastEventDescription = "Idle (timed out)"
        }
    }
}
