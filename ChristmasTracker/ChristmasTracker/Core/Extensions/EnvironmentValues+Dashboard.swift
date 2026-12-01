//
//  EnvironmentValues+Dashboard.swift
//  ChristmasTracker
//
//  DSH-2: environment keys for the clock seam and the dashboard's device-local stores. The app
//  injects the real objects; the defaults are the live clock and the standard UserDefaults.
//

import SwiftUI

private struct DateProviderKey: EnvironmentKey {
    static let defaultValue: any DateProviding = LiveDateProvider()
}

private struct PersonHueAssignerKey: EnvironmentKey {
    static let defaultValue: any PersonHueAssigning = PersistedPersonHueAssigner()
}

private struct ViewModeStoreKey: EnvironmentKey {
    static let defaultValue: any DashboardViewModeStoring = UserDefaultsDashboardViewModeStore()
}

extension EnvironmentValues {
    var dateProvider: any DateProviding {
        get { self[DateProviderKey.self] }
        set { self[DateProviderKey.self] = newValue }
    }

    var personHueAssigner: any PersonHueAssigning {
        get { self[PersonHueAssignerKey.self] }
        set { self[PersonHueAssignerKey.self] = newValue }
    }

    var viewModeStore: any DashboardViewModeStoring {
        get { self[ViewModeStoreKey.self] }
        set { self[ViewModeStoreKey.self] = newValue }
    }
}
