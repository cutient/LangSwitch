import Carbon
import ServiceManagement
import XCTest

final class InputSourceCycleTests: XCTestCase {
    func testCyclesThroughThreeSourcesAndWraps() throws {
        let sources = ["A", "B", "C"]
        var current = "A"
        for expected in ["B", "C", "A"] {
            try InputSourceCycle.advance(through: sources, current: current) { next in
                current = next
                return noErr
            }
            XCTAssertEqual(current, expected)
        }
    }

    func testOneSourceSkipsSelection() throws {
        try InputSourceCycle.advance(through: ["A"], current: "A") { _ in
            XCTFail("Should not reselect the only source")
            return noErr
        }
    }

    func testEmptyListAndMissingCurrentSource() {
        for (sources, current, expected): ([String], String?, InputSourceCycle.Failure) in [
            ([], "A", .noSources),
            (["A", "B"], nil, .currentSourceMissing),
            (["A", "B"], "C", .currentSourceMissing)
        ] {
            XCTAssertThrowsError(try InputSourceCycle.advance(through: sources, current: current) { _ in
                XCTFail("Unexpected selection")
                return noErr
            }) { error in
                XCTAssertEqual(error as? InputSourceCycle.Failure, expected)
            }
        }
    }

    func testCarbonFailurePreservesStatus() {
        XCTAssertThrowsError(try InputSourceCycle.advance(through: ["A", "B"], current: "B") { source in
            XCTAssertEqual(source, "A")
            return -50
        }) { error in
            XCTAssertEqual(error as? InputSourceCycle.Failure, .selectionFailed(-50))
        }
    }
}

final class LoginItemTests: XCTestCase {
    private enum MockError: Error { case denied }
    private var actions: [String] = []

    private func toggle(
        _ initial: SMAppService.Status,
        afterRegistration: SMAppService.Status = .enabled,
        fails: Bool = false
    ) throws {
        var status = initial
        try LoginItem.toggle(
            status: { status },
            register: {
                actions.append("register")
                status = afterRegistration
                if fails { throw MockError.denied }
            },
            unregister: { actions.append("unregister") },
            openSettings: { actions.append("settings") }
        )
    }

    func testEnable() throws {
        try toggle(.notRegistered)
        XCTAssertEqual(actions, ["register"])
    }

    func testDisable() throws {
        try toggle(.enabled)
        XCTAssertEqual(actions, ["unregister"])
    }

    func testPendingApprovalDoesNotRegisterAgain() throws {
        try toggle(.requiresApproval)
        XCTAssertEqual(actions, ["settings"])
    }

    func testApprovalAfterRegistration() throws {
        try toggle(.notRegistered, afterRegistration: .requiresApproval)
        XCTAssertEqual(actions, ["register", "settings"])
    }

    func testApprovalAfterRegistrationError() throws {
        try toggle(.notRegistered, afterRegistration: .requiresApproval, fails: true)
        XCTAssertEqual(actions, ["register", "settings"])
    }

    func testRegistrationFailureIsReported() {
        XCTAssertThrowsError(try toggle(.notRegistered, afterRegistration: .notRegistered, fails: true)) {
            XCTAssertTrue($0 is MockError)
        }
        XCTAssertEqual(actions, ["register"])
    }

    func testMissingServiceDoesNotRegister() {
        XCTAssertThrowsError(try toggle(.notFound))
        XCTAssertTrue(actions.isEmpty)
    }
}
