//
//  PersonHueAssigning.swift
//  ChristmasTracker
//
//  DSH-2 / design language 3.2: each person gets one of eight hues, assigned on the device and reused
//  everywhere. The nth distinct person id (first seen) gets PersonHue.assignmentOrder[n % 8]. The
//  mapping is saved in UserDefaults and forgotten at sign-out, so identities do not carry over to
//  the next account.
//

import Foundation

nonisolated protocol PersonHueAssigning: Sendable {
    func hue(forPersonID personID: String) -> PersonHue
    func clear()
}

// Not a repository or service: a device-local identity store with no I/O beyond UserDefaults, so it is
// not instrumented. The lock makes read-assign-write atomic across threads.
nonisolated final class PersistedPersonHueAssigner: PersonHueAssigning, SessionClearable {

    /// The one key written; the launch-state reset removes it.
    static let storageKey = "dashboard.personHues"

    // nonisolated(unsafe): UserDefaults is documented as thread-safe; the lock below makes the
    // read-assign-write of the mapping atomic.
    nonisolated(unsafe) private let defaults: UserDefaults
    private let lock = NSLock()

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func hue(forPersonID personID: String) -> PersonHue {
        lock.lock()
        defer { lock.unlock() }
        var mapping = defaults.dictionary(forKey: Self.storageKey) as? [String: String] ?? [:]
        if let saved = mapping[personID].flatMap(PersonHue.init(rawValue:)) {
            return saved
        }
        let order = PersonHue.assignmentOrder
        let assigned = order[mapping.count % order.count]
        mapping[personID] = assigned.rawValue
        defaults.set(mapping, forKey: Self.storageKey)
        return assigned
    }

    func clear() {
        lock.lock()
        defer { lock.unlock() }
        defaults.removeObject(forKey: Self.storageKey)
    }

    // MARK: - SessionClearable

    func clearForSession() async throws {
        clear()
    }
}
