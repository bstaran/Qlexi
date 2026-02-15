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

@MainActor
final class ClipboardMonitorService: ObservableObject {
    static let shared = ClipboardMonitorService()

    // MARK: - Published Properties

    @Published private(set) var isMonitoring = false

    // MARK: - Callbacks

    internal var onClipboardChange: ((String) -> Void)?

    // MARK: - Private Properties

    private var timer: Timer?
    private var lastChangeCount: Int = 0

    private let doubleCopyInterval: TimeInterval = 0.8
    private let pollingInterval: TimeInterval = 0.2
    private var firstChangeTime: Date?
    private var firstChangeText: String?
    private var pendingWorkItem: DispatchWorkItem?

    // MARK: - Initialization

    private init() {
        lastChangeCount = NSPasteboard.general.changeCount
    }

    deinit {
        timer?.invalidate()
        timer = nil
        pendingWorkItem?.cancel()
    }

    // MARK: - Public Methods

    internal func startMonitoring() {
        guard !isMonitoring else { return }
        isMonitoring = true
        lastChangeCount = NSPasteboard.general.changeCount
        resetDoubleCopyState()

        timer = Timer.scheduledTimer(withTimeInterval: pollingInterval, repeats: true) { [weak self] _ in
            self?.checkClipboard()
        }
    }

    internal func stopMonitoring() {
        timer?.invalidate()
        timer = nil
        isMonitoring = false
        resetDoubleCopyState()
    }

    // MARK: - Private Methods

    private func checkClipboard() {
        let currentCount = NSPasteboard.general.changeCount
        guard currentCount != lastChangeCount else { return }
        lastChangeCount = currentCount

        guard let text = NSPasteboard.general.string(forType: .string),
              !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            resetDoubleCopyState()
            return
        }

        if let firstTime = firstChangeTime,
           Date().timeIntervalSince(firstTime) <= doubleCopyInterval {
            resetDoubleCopyState()
            DispatchQueue.main.async { [weak self] in
                self?.onClipboardChange?(text)
            }
        } else {
            resetDoubleCopyState()
            firstChangeTime = Date()
            firstChangeText = text

            let workItem = DispatchWorkItem { [weak self] in
                self?.resetDoubleCopyState()
            }
            pendingWorkItem = workItem
            DispatchQueue.main.asyncAfter(deadline: .now() + doubleCopyInterval, execute: workItem)
        }
    }

    private func resetDoubleCopyState() {
        firstChangeTime = nil
        firstChangeText = nil
        pendingWorkItem?.cancel()
        pendingWorkItem = nil
    }
}
