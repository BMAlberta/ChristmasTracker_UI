//
//  ListRelation.swift
//  ChristmasTracker
//
//  DSH-2: how the signed-in user relates to a list, decided from the capability flags only, never
//  from the role. This is the single place the dashboard's logic reads the flags, so the dashboard
//  types bind to this state and not to raw capabilities.
//

import Foundation

nonisolated enum ListRelation: Equatable, Sendable {
    /// `isRecipient`: the signed-in user's own list.
    case own
    /// `canPurchase` and not `isRecipient`: a list you can buy on.
    case buyable
    /// Neither: a viewer or a co-owner who cannot purchase. `canEditList` is the flag of that name.
    case following(canEditList: Bool)
}

nonisolated extension GiftList {
    var relation: ListRelation {
        if capabilities.isRecipient { return .own }
        if capabilities.canPurchase { return .buyable }
        return .following(canEditList: capabilities.canEditList)
    }
}
