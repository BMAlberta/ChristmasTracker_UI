//
//  ListComponents.swift
//  ChristmasTracker
//
//  Small building blocks shared by the list screens. LST1-6c removed the old role badge, the archived
//  badge and the counts view with the old list detail screen; what is left is the visibility sentence
//  used by the create and edit forms.
//

import Foundation

// MARK: - Visibility description

extension ListVisibility {
    /// One line explaining who can see a list with this visibility.
    var summary: String {
        switch self {
        case .private: return "Only you can see this list."
        case .inviteOnly: return "Only people you invite can see this list."
        case .friendsOnly: return "Your friends can see this list."
        case .public: return "Anyone with the link can see this list."
        }
    }
}
