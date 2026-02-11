//
//  ClipboardMonitorService.swift
//  ELQ
//
//  Created by BongChun An on 2/11/26.
//

import AppKit
import Combine
import Foundation

// MARK: - Clipboard Monitor Service

final class ClipboardMonitorService: ObservableObject {
    static let shared = ClipboardMonitorService()

    // MARK: - Published Properties

    @Published private(set) var isMonitoring = false

    // MARK: - Callbacks

    var onClipboardChange: ((String) -> Void)?

    // MARK: - Private Properties

    private var timer: Timer?
    private var lastChangeCount: Int = 0

    // MARK: - Initialization

    private init() {
        lastChangeCount = NSPasteboard.general.changeCount
    }

    deinit {
        stopMonitoring()
    }

    // MARK: - Public Methods

    func startMonitoring() {
        guard !isMonitoring else { return }
        isMonitoring = true
        lastChangeCount = NSPasteboard.general.changeCount

        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.checkClipboard()
        }
    }

    func stopMonitoring() {
        timer?.invalidate()
        timer = nil
        isMonitoring = false
    }

    // MARK: - Private Methods

    private func checkClipboard() {
        let currentCount = NSPasteboard.general.changeCount
        guard currentCount != lastChangeCount else { return }
        lastChangeCount = currentCount

        guard let text = NSPasteboard.general.string(forType: .string),
              !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return
        }

        DispatchQueue.main.async { [weak self] in
            self?.onClipboardChange?(text)
        }
    }
}
