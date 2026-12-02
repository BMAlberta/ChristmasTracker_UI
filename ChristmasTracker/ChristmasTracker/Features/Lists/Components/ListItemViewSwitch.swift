//
//  ListItemViewSwitch.swift
//  ChristmasTracker
//
//  LST1-5c / spec 02 section 5.1: the item view switch of a list (Detailed, Compact in store, Gallery images).
//  The generic `ViewModeSwitch` with the list options: icon-only, 44pt targets, a pressed state, identifiers
//  `list.itemView.<mode>`, and a group labelled "Item view". It goes in the first group header's accessory
//  slot in LST1-6.
//

import SwiftUI

struct ListItemViewSwitch: View {
    let selection: ListItemViewMode
    let onSelect: (ListItemViewMode) -> Void

    var body: some View {
        ViewModeSwitch(
            options: ListItemViewMode.switchOptions,
            selection: selection,
            groupLabel: ListItemViewMode.switchGroupLabel,
            showsPressedState: true,
            onSelect: onSelect
        )
    }
}

#Preview("Item view switch") {
    ItemViewSwitchGallery()
}

#Preview("Item view switch, dark") {
    ItemViewSwitchGallery()
        .preferredColorScheme(.dark)
}

#Preview("Item view switch, largest text") {
    ItemViewSwitchGallery()
        .dynamicTypeSize(.accessibility5)
}

private struct ItemViewSwitchGallery: View {
    var body: some View {
        VStack(spacing: AppSpacing.lg) {
            ForEach(ListItemViewMode.allCases, id: \.self) { mode in
                ListItemViewSwitch(selection: mode, onSelect: { _ in })
            }
        }
        .padding(AppSpacing.lg)
        .background(Color.backgroundPrimaryColor)
    }
}
