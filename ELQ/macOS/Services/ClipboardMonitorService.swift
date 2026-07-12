//
//  ClipboardMonitorService.swift
//  ELQ
//
//  Created by BongChun An on 2/11/26.
//

import AppKit
import Combine
import Foundation

// MARK: - Clipboard Double Copy Detector

internal struct ClipboardDoubleCopyDetector {
    private let interval: TimeInterval
    private var candidate: (text: String, date: Date)?

    internal init(interval: TimeInterval) {
        self.interval = interval
    }

    internal mutating func register(text: String, at date: Date) -> String? {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            reset()
            return nil
        }

        return registerSingleObservation(text: text, at: date)
    }

    internal mutating func reset() {
        candidate = nil
    }

    private mutating func registerSingleObservation(text: String, at date: Date) -> String? {
        guard let candidate else {
            self.candidate = (text, date)
            return nil
        }

        let elapsedTime = date.timeIntervalSince(candidate.date)
        guard candidate.text == text,
              elapsedTime >= 0,
              elapsedTime <= interval else {
            self.candidate = (text, date)
            return nil
        }

        reset()
        return text
    }
}

// MARK: - Clipboard Read Snapshot

internal struct ClipboardReadSnapshot {
    internal enum Decision {
        case process(changeCount: Int, text: String?)
        case discard(latestChangeCount: Int)
    }

    private let changeCountBefore: Int
    private let text: String?
    private let changeCountAfter: Int

    internal init(changeCountBefore: Int, text: String?, changeCountAfter: Int) {
        self.changeCountBefore = changeCountBefore
        self.text = text
        self.changeCountAfter = changeCountAfter
    }

    internal var decision: Decision {
        guard changeCountBefore == changeCountAfter else {
            return .discard(latestChangeCount: changeCountAfter)
        }

        return .process(changeCount: changeCountBefore, text: text)
    }
}

// MARK: - Clipboard Double Copy Monitor State

internal struct ClipboardDoubleCopyMonitorState {
    internal private(set) var lastChangeCount: Int
    private var detector: ClipboardDoubleCopyDetector

    internal init(initialChangeCount: Int, interval: TimeInterval) {
        lastChangeCount = initialChangeCount
        detector = ClipboardDoubleCopyDetector(interval: interval)
    }

    internal mutating func process(changeCount: Int, text: String?, at date: Date) -> String? {
        guard changeCount != lastChangeCount else { return nil }

        let previousChangeCount = lastChangeCount
        lastChangeCount = changeCount
        let (expectedChangeCount, overflowed) = previousChangeCount.addingReportingOverflow(1)

        guard !overflowed, changeCount == expectedChangeCount, let text else {
            detector.reset()
            return nil
        }

        return detector.register(text: text, at: date)
    }

    internal mutating func process(snapshot: ClipboardReadSnapshot, at date: Date) -> String? {
        switch snapshot.decision {
        case let .process(changeCount, text):
            return process(changeCount: changeCount, text: text, at: date)
        case let .discard(latestChangeCount):
            reset(changeCount: latestChangeCount)
            return nil
        }
    }

    internal mutating func reset(changeCount: Int) {
        lastChangeCount = changeCount
        detector.reset()
    }
}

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
    private var monitorState: ClipboardDoubleCopyMonitorState

    private let pollingInterval: TimeInterval = 0.02

    // MARK: - Initialization

    private init() {
        monitorState = ClipboardDoubleCopyMonitorState(
            initialChangeCount: NSPasteboard.general.changeCount,
            interval: 0.8
        )
    }

    deinit {
        timer?.invalidate()
        timer = nil
    }

    // MARK: - Public Methods

    internal func startMonitoring() {
        guard !isMonitoring else { return }
        isMonitoring = true
        monitorState.reset(changeCount: NSPasteboard.general.changeCount)

        let timer = Timer(timeInterval: pollingInterval, repeats: true) { [weak self] _ in
            self?.checkClipboard()
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    internal func stopMonitoring() {
        timer?.invalidate()
        timer = nil
        isMonitoring = false
        monitorState.reset(changeCount: NSPasteboard.general.changeCount)
    }

    // MARK: - Private Methods

    private func checkClipboard() {
        guard isMonitoring else { return }

        let pasteboard = NSPasteboard.general
        let changeCountBefore = pasteboard.changeCount
        guard changeCountBefore != monitorState.lastChangeCount else { return }

        let snapshot = ClipboardReadSnapshot(
            changeCountBefore: changeCountBefore,
            text: pasteboard.string(forType: .string),
            changeCountAfter: pasteboard.changeCount
        )

        guard let confirmedText = monitorState.process(
            snapshot: snapshot,
            at: Date()
        ) else { return }
        onClipboardChange?(confirmedText)
    }
}
