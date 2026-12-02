//
//  EnvironmentValues+Lists.swift
//  ChristmasTracker
//
//  LST1-5c: the environment key of the list detail's device-local item view store. Its own key and its own
//  storage, separate from the Dashboard's `viewModeStore`. The app injects the real object; the default is the
//  standard UserDefaults.
//

import SwiftUI

private struct ListItemViewModeStoreKey: EnvironmentKey {
    static let defaultValue: any ListItemViewModeStoring = UserDefaultsListItemViewModeStore()
}

extension EnvironmentValues {
    var listItemViewModeStore: any ListItemViewModeStoring {
        get { self[ListItemViewModeStoreKey.self] }
        set { self[ListItemViewModeStoreKey.self] = newValue }
    }
}
