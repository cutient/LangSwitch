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
    private var monitor: Any?
    private let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "com.bittywaves.LangSwitch",
        category: "LanguageSwitcher"
    )

    init() {
        monitor = NSEvent.addGlobalMonitorForEvents(matching: .flagsChanged) { [weak self] event in
            guard let self else { return }
            if self.detector.shouldSwitch(keyCode: event.keyCode, flags: event.modifierFlags,
                                          timestamp: event.timestamp) {
                self.switchKeyboardLanguage()
            }
        }
    }

    private func switchKeyboardLanguage() {
        guard let currentSource = TISCopyCurrentKeyboardInputSource()?.takeRetainedValue() else {
            logger.error("Failed to read the current keyboard input source.")
            return
        }

        let sources = inputSources()
        guard !sources.isEmpty,
              let currentIndex = sources.firstIndex(where: { $0 == currentSource }) else {
            logger.error("Failed to locate the current keyboard input source.")
            return
        }

        let nextSource = sources[(currentIndex + 1) % sources.count]
        let status = TISSelectInputSource(nextSource)
        if status != noErr {
            logger.error("Failed to select keyboard input source (OSStatus \(status)).")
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
