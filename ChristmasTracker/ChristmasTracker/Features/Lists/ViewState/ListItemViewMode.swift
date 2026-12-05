//
//  ListItemViewMode.swift
//  ChristmasTracker
//
//  LST1-5c / spec 02 section 5.1: the item view of a list (detailed, compact in-store, gallery images),
//  remembered on the device. It has its own key, separate from the Dashboard's list view, and like it is a
//  device preference: it survives sign-out and is cleared only by the UI-test launch reset.
//

import Foundation

nonisolated enum ListItemViewMode: String, CaseIterable, Equatable, Sendable {
    case detailed, compact, gallery
}

nonisolated protocol ListItemViewModeStoring: Sendable {
    var mode: ListItemViewMode { get }
    func set(_ mode: ListItemViewMode)
}

/// Stores the mode as its raw value under one UserDefaults key. A missing or invalid value reads as detailed.
nonisolated final class UserDefaultsListItemViewModeStore: ListItemViewModeStoring {

    /// The one key written; the launch-state reset removes it.
    static let storageKey = "list.itemViewMode"

    // nonisolated(unsafe): UserDefaults is documented as thread-safe; a single key is read and written.
    nonisolated(unsafe) private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var mode: ListItemViewMode {
        defaults.string(forKey: Self.storageKey).flatMap(ListItemViewMode.init(rawValue:)) ?? .detailed
    }

    func set(_ mode: ListItemViewMode) {
        defaults.set(mode.rawValue, forKey: Self.storageKey)
    }
}

extension ListItemViewMode {
    /// VoiceOver label of the group of three buttons.
    static var switchGroupLabel: String { "Item view" }

    static var switchOptions: [ViewModeOption<ListItemViewMode>] {
        [
            ViewModeOption(
                mode: .detailed, iconName: AppIcons.viewDetailed,
                label: "Detailed", identifier: "list.itemView.detailed"
            ),
            ViewModeOption(
                mode: .compact, iconName: AppIcons.viewRows,
                label: "Compact, in store", identifier: "list.itemView.compact"
            ),
            ViewModeOption(
                mode: .gallery, iconName: AppIcons.gallery,
                label: "Gallery, images", identifier: "list.itemView.gallery"
            )
        ]
    }
}
