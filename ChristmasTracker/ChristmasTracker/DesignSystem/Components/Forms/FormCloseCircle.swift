//
//  FormCloseCircle.swift
//  ChristmasTracker
//
//  FRM1-1 (spec 04 D1): the close circle at the left of a form's header; it replaces the toolbar Cancel. The
//  form passes its existing identifier (`createList.cancelButton`, `editList.cancelButton`, ...). Wire `action`
//  to `FormDiscardRule.request(...)` so a dirty form asks first.
//

import SwiftUI

struct FormCloseCircle: View {
    let identifier: String
    let action: () -> Void

    var body: some View {
        CircleIconButton(iconName: AppIcons.close, label: "Close", action: action)
            .accessibilityIdentifier(identifier)
    }
}

#Preview("Close circle") {
    FormCloseCircle(identifier: "preview.close") {}
        .padding(AppSpacing.lg)
        .background(Color.backgroundPrimaryColor)
}
