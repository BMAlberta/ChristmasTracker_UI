//
//  MembersRowLayout.swift
//  ChristmasTracker
//
//  POLISH5-1 (F1, spec 02 section 9): how a Members sheet row lays out. At normal sizes it is one line (avatar,
//  name and role, an icon-only Remove). At accessibility sizes it stacks: the person on top at full width and
//  Remove as a full-width text button below, so a name or a role never breaks mid-word.
//

import Foundation

nonisolated enum MembersRowLayout: Equatable, Sendable {
    case inline
    case stacked

    init(isAccessibilitySize: Bool) {
        self = isAccessibilitySize ? .stacked : .inline
    }

    var isStacked: Bool { self == .stacked }

    /// True when Remove shows its words ("Remove NAME") instead of only an icon.
    var removeShowsTitle: Bool { isStacked }
}
