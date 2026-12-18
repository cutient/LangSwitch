//
//  LanguageSwitcher.swift
//  LangSwitch
//
//  Created by ANTON NIKEEV on 05.07.2023.
//

import AppKit
import Carbon
import os

/// Observes modifier changes and cycles through enabled keyboard input sources.
@MainActor
final class LanguageSwitcher {
    private var detector = FnTapDetector()
    private var globalMonitor: Any?
    private var localMonitor: Any?
    private let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "com.bittywaves.LangSwitch",
        category: "LanguageSwitcher"
    )

    func startMonitoring() {
        if globalMonitor == nil {
            globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: .flagsChanged) { [weak self] event in
                self?.handle(event)
            }
            if globalMonitor == nil {
                logger.error("Could not monitor modifier changes in other apps.")
            }
        }

        // The global monitor excludes events delivered to LangSwitch itself.
        if localMonitor == nil {
            localMonitor = NSEvent.addLocalMonitorForEvents(matching: .flagsChanged) { [weak self] event in
                self?.handle(event)
                return event
            }
            if localMonitor == nil {
                logger.error("Could not monitor modifier changes inside LangSwitch.")
            }
        }
    }

    func stopMonitoring() {
        if let globalMonitor {
            NSEvent.removeMonitor(globalMonitor)
        }
        if let localMonitor {
            NSEvent.removeMonitor(localMonitor)
        }
        globalMonitor = nil
        localMonitor = nil
        detector = FnTapDetector()
    }

    private func handle(_ event: NSEvent) {
        if detector.shouldSwitch(
            keyCode: event.keyCode,
            flags: event.modifierFlags,
            timestamp: event.timestamp
        ) {
            switchKeyboardLanguage()
        }
    }

    private func switchKeyboardLanguage() {
        do {
            try InputSourceCycle.advance(
                through: inputSources(),
                current: TISCopyCurrentKeyboardInputSource()?.takeRetainedValue(),
                select: { TISSelectInputSource($0) }
            )
        } catch {
            switch error {
            case .noSources:
                logger.error("No selectable keyboard input sources found.")
            case .currentSourceMissing:
                logger.error("Failed to locate the current keyboard input source.")
            case .selectionFailed(let status):
                logger.error("Failed to select keyboard input source (OSStatus \(status)).")
            }
        }
    }

    private func inputSources() -> [TISInputSource] {
        guard let list = TISCreateInputSourceList(nil, false)?
            .takeRetainedValue() as? [TISInputSource] else {
            return []
        }

        return list.filter {
            $0.category == TISInputSource.Category.keyboardInputSource && $0.isSelectable
        }
    }
}

extension TISInputSource {
    enum Category {
        static var keyboardInputSource: String {
            kTISCategoryKeyboardInputSource as String
        }
    }

    private func getProperty(_ key: CFString) -> AnyObject? {
        guard let cfType = TISGetInputSourceProperty(self, key) else { return nil }
        return Unmanaged<AnyObject>.fromOpaque(cfType).takeUnretainedValue()
    }

    var category: String? {
        getProperty(kTISPropertyInputSourceCategory) as? String
    }

    var isSelectable: Bool {
        getProperty(kTISPropertyInputSourceIsSelectCapable) as? Bool ?? false
    }
}
