//
//  ListDetailSkeletonSpec.swift
//  ChristmasTracker
//
//  LST1-5c / spec 02 section 7: what the list detail loading state is made of. A header skeleton (title block
//  and sentence) and three skeleton groups, read by VoiceOver as one busy element.
//

import Foundation

nonisolated enum ListDetailSkeletonSpec {
    static let groupCount = 3
    static let rowsPerGroup = 2
    static let accessibilityLabel = "Loading list"
    static let identifier = "list.loading"
}
