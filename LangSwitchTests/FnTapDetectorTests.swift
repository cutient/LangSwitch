import AppKit
import Carbon
import XCTest

final class FnTapDetectorTests: XCTestCase {
    private var detector = FnTapDetector()
    private let fn = UInt16(kVK_Function)

    func testQuickTapsSwitchOncePerRelease() {
        for start in [1.0, 1.15] {
            XCTAssertFalse(detector.shouldSwitch(keyCode: fn, flags: .function, timestamp: start))
            XCTAssertTrue(detector.shouldSwitch(keyCode: fn, flags: [], timestamp: start + 0.1))
            XCTAssertFalse(detector.shouldSwitch(keyCode: fn, flags: [], timestamp: start + 0.11))
        }
    }

    func testOrphanReleaseDoesNotSwitch() {
        XCTAssertFalse(detector.shouldSwitch(keyCode: fn, flags: [], timestamp: 0.01))
    }

    func testCapsLockAlreadyOnAllowsTap() {
        XCTAssertFalse(detector.shouldSwitch(keyCode: fn, flags: [.function, .capsLock], timestamp: 1))
        XCTAssertTrue(detector.shouldSwitch(keyCode: fn, flags: .capsLock, timestamp: 1.1))
    }

    func testUsesEventTimesEvenWhenDeliveredTogether() {
        for end in [0.99, 1.2, 1.8] {
            XCTAssertFalse(detector.shouldSwitch(keyCode: fn, flags: .function, timestamp: 1))
            XCTAssertFalse(detector.shouldSwitch(keyCode: fn, flags: [], timestamp: end))
        }
        XCTAssertFalse(detector.shouldSwitch(keyCode: fn, flags: .function, timestamp: 2))
        XCTAssertTrue(detector.shouldSwitch(keyCode: fn, flags: [], timestamp: 2.199))
    }

    func testModifierPressedAndReleasedWithinTapCancelsIt() {
        let keys: [(Int, NSEvent.ModifierFlags)] = [
            (kVK_Shift, .shift), (kVK_Control, .control), (kVK_Option, .option),
            (kVK_Command, .command), (kVK_RightShift, .shift)
        ]
        for (code, flag) in keys {
            XCTAssertFalse(detector.shouldSwitch(keyCode: fn, flags: .function, timestamp: 1))
            XCTAssertFalse(detector.shouldSwitch(keyCode: UInt16(code), flags: [.function, flag], timestamp: 1.03))
            XCTAssertFalse(detector.shouldSwitch(keyCode: UInt16(code), flags: .function, timestamp: 1.06))
            XCTAssertFalse(detector.shouldSwitch(keyCode: fn, flags: [], timestamp: 1.12))
        }
        XCTAssertFalse(detector.shouldSwitch(keyCode: fn, flags: .function, timestamp: 2))
        XCTAssertTrue(detector.shouldSwitch(keyCode: fn, flags: [], timestamp: 2.1))
    }

    func testModifierAtEitherEndCancelsTap() {
        XCTAssertFalse(detector.shouldSwitch(keyCode: fn, flags: [.function, .command], timestamp: 1))
        XCTAssertFalse(detector.shouldSwitch(keyCode: fn, flags: [], timestamp: 1.1))
        XCTAssertFalse(detector.shouldSwitch(keyCode: fn, flags: .function, timestamp: 2))
        XCTAssertFalse(detector.shouldSwitch(keyCode: fn, flags: .option, timestamp: 2.1))
        XCTAssertFalse(detector.shouldSwitch(keyCode: fn, flags: [], timestamp: 2.15))
    }
}
