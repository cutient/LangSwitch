import AppKit
import Carbon

/// Recognizes an isolated Fn tap from flagsChanged events.
struct FnTapDetector {
    private var pressedAt: TimeInterval?
    private let longPressThreshold: TimeInterval = 0.2

    mutating func shouldSwitch(keyCode: UInt16, flags: NSEvent.ModifierFlags, timestamp: TimeInterval) -> Bool {
        // Any intervening modifier event cancels the tap, even if released before Fn.
        // Caps Lock already enabled at the start of the tap is harmless.
        let modifiers = flags.intersection(.deviceIndependentFlagsMask).subtracting(.capsLock)
        guard keyCode == UInt16(kVK_Function) else {
            pressedAt = nil
            return false
        }

        if modifiers == .function {
            pressedAt = timestamp
            return false
        }

        defer { pressedAt = nil }
        guard modifiers.isEmpty, let start = pressedAt else { return false }
        return timestamp >= start && timestamp < start + longPressThreshold
    }
}
