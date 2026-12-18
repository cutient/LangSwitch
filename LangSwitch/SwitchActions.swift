import Carbon
import Foundation
import ServiceManagement

enum InputSourceCycle {
    enum Failure: Error, Equatable {
        case noSources
        case currentSourceMissing
        case selectionFailed(OSStatus)
    }

    static func advance<Source: Equatable>(
        through sources: [Source],
        current: Source?,
        select: (Source) -> OSStatus
    ) throws(Failure) {
        guard !sources.isEmpty else { throw .noSources }
        guard sources.count > 1 else { return }
        guard let current, let index = sources.firstIndex(of: current) else {
            throw .currentSourceMissing
        }

        let status = select(sources[(index + 1) % sources.count])
        guard status == noErr else { throw .selectionFailed(status) }
    }
}

enum LoginItem {
    enum Failure: LocalizedError {
        case notFound, unknownStatus

        var errorDescription: String? {
            switch self {
            case .notFound: "macOS could not find the login item for LangSwitch."
            case .unknownStatus: "macOS reported an unknown login item status."
            }
        }
    }

    static func toggle(
        status: () -> SMAppService.Status,
        register: () throws -> Void,
        unregister: () throws -> Void,
        openSettings: () -> Void
    ) throws {
        switch status() {
        case .enabled:
            try unregister()
        case .requiresApproval:
            openSettings()
        case .notRegistered:
            do {
                try register()
            } catch {
                guard status() == .requiresApproval else { throw error }
                openSettings()
                return
            }
            if status() == .requiresApproval {
                openSettings()
            }
        case .notFound:
            throw Failure.notFound
        @unknown default:
            throw Failure.unknownStatus
        }
    }
}
