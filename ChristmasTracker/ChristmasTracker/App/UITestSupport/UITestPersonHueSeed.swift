//
//  UITestPersonHueSeed.swift
//  ChristmasTracker
//
//  POLISH6-3 (F13): UI-test and screenshot launches write a fixed person-to-hue mapping after the launch
//  reset, so frames do not depend on the order people are first seen. Person n of `people` gets
//  PersonHue.assignmentOrder[n % 8], the same rule the assigner uses. An id outside the seed takes the
//  next free slot by the assigner's own rule (saved mapping count % 8), so new ids continue counting
//  from `people.count`. Reachable only through `UITestLaunchOptions.seedPersonHuesIfRequested`, which
//  does nothing unless `-uiTestResetState` was parsed, and `parse` returns `.none` in production.
//

import Foundation

nonisolated enum UITestPersonHueSeed {

    /// Every person id the mock repositories and UI-test scenarios show, in a stable explicit order. The
    /// first eight (one per hue) are the people the dashboard and list detail frames lean on most.
    static let people: [String] = [
        "mock-child-charlie",   // Tommy
        "mock-user-jordan",     // Jordan
        "mock-user-pat",        // Pat
        "mock-user-me",         // Alex (current user in the mock lists)
        "mock-user-riley",      // Riley
        "mock-user-casey",      // Casey
        "mock-test",            // the signed-in UI-test user
        "mock-user-cody",       // Cody
        "mock-user-dana",
        "mock-user-robin",
        "mock-user-sage",
        "mock-user-lane",
        "mock-user-rory",
        "mock-user-paige",
        "mock-user-sam",
        "mock-user-quinn",
        "recipient-1",          // list detail body scenarios
        "owner-1",
        "user-me"
    ]

    /// The saved mapping, as the assigner stores it (person id to hue raw value).
    static var storedMapping: [String: String] {
        let order = PersonHue.assignmentOrder
        var mapping: [String: String] = [:]
        for (index, id) in people.enumerated() {
            mapping[id] = order[index % order.count].rawValue
        }
        return mapping
    }

    /// Writes the mapping, replacing whatever is stored.
    static func apply(to defaults: UserDefaults) {
        defaults.set(storedMapping, forKey: PersistedPersonHueAssigner.storageKey)
    }
}

extension UITestLaunchOptions {

    /// Seeds the fixed person hues after the launch reset. A no-op unless `-uiTestResetState` was given;
    /// never in production (`parse` returns `.none` there).
    func seedPersonHuesIfRequested(into defaults: UserDefaults) {
        guard resetState else { return }
        UITestPersonHueSeed.apply(to: defaults)
    }
}
