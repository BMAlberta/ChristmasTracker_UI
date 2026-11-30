//
//  DashboardViewMode.swift
//  ChristmasTracker
//
//  DSH-2 / spec 5: the list view setting (detailed cards, compact cards, rows), remembered on the
//  device. It is a device preference, so it survives sign-out; it is not a SessionClearable.
//

import Foundation

nonisolated enum DashboardViewMode: String, CaseIterable, Equatable, Sendable {
    case detailed, compact, rows
}

nonisolated protocol DashboardViewModeStoring: Sendable {
    var mode: DashboardViewMode { get }
    func set(_ mode: DashboardViewMode)
}

/// Stores the mode as its raw value under one UserDefaults key. A missing or invalid value reads as detailed.
nonisolated final class UserDefaultsDashboardViewModeStore: DashboardViewModeStoring {

    /// The one key written; the launch-state reset removes it.
    static let storageKey = "dashboard.viewMode"

    // nonisolated(unsafe): UserDefaults is documented as thread-safe; a single key is read and written.
    nonisolated(unsafe) private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var mode: DashboardViewMode {
        defaults.string(forKey: Self.storageKey).flatMap(DashboardViewMode.init(rawValue:)) ?? .detailed
    }

    func set(_ mode: DashboardViewMode) {
        defaults.set(mode.rawValue, forKey: Self.storageKey)
    }
}
