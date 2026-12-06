//
//  DashboardCardChipPlacement.swift
//  ChristmasTracker
//
//  POLISH3-1 (R7): where the tag chip of the Detailed dashboard card sits. At normal text sizes it is at the top right
//  of the card; at accessibility sizes it would squeeze the name and list title into a narrow column, so it sits
//  below them, leading aligned, and the name and title take the full width beside the avatar.
//

import Foundation

enum DashboardCardChipPlacement: Equatable, Sendable {
    case trailing
    case stacked

    init(isAccessibilitySize: Bool) {
        self = isAccessibilitySize ? .stacked : .trailing
    }
}
