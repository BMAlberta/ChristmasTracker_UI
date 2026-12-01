//
//  IsolatedDefaults.swift
//  ChristmasTrackerTests
//
//  DSH-2: a throwaway UserDefaults suite per test, so the hue store and view-mode store tests never
//  touch UserDefaults.standard and never see each other.
//

import Foundation

struct IsolatedDefaults {
    let defaults: UserDefaults
    let suiteName: String

    init() throws {
        let name = "com.christmastracker.tests.dashboard.\(UUID().uuidString)"
        guard let suite = UserDefaults(suiteName: name) else { throw IsolatedDefaultsError.cannotCreateSuite }
        self.defaults = suite
        self.suiteName = name
    }

    /// Removes everything the suite stored. Call from `defer`.
    func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
    }
}

enum IsolatedDefaultsError: Error {
    case cannotCreateSuite
}
