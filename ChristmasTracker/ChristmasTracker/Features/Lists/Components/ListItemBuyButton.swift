//
//  ListItemBuyButton.swift
//  ChristmasTracker
//
//  LST1-6b / spec 02 section 5.1 and 10: the trailing circular Buy button of an item row or gallery card. At
//  least 44pt, the cart icon on the primary fill. It is its own accessibility element ("Record purchase of
//  NAME"), never part of the row's element. The action is a parameter; the screen wires it in LST1-6c.
//

import SwiftUI

struct ListItemBuyButton: View {
    /// "Record purchase of NAME".
    let label: String
    let action: () -> Void

    @ScaledMetric(relativeTo: .body) private var scaledSize = AppSize.minTarget
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let size = AppSize.roundButtonSize(scaled: scaledSize)
        let iconColor = Color(label: PrimaryButtonLabelTable.label(mode: colorScheme.themeMode))
        Button(action: action) {
            Image(systemName: AppIcons.cart)
                .appText(.button)
                .foregroundStyle(iconColor)
                .frame(width: size, height: size)
                .background(Color.primaryColor, in: Circle())
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

#Preview("Buy button") {
    ListItemBuyButton(label: "Record purchase of Lego Set", action: {})
        .padding(AppSpacing.lg)
        .background(Color.backgroundPrimaryColor)
}

#Preview("Buy button, dark") {
    ListItemBuyButton(label: "Record purchase of Lego Set", action: {})
        .padding(AppSpacing.lg)
        .background(Color.backgroundPrimaryColor)
        .preferredColorScheme(.dark)
}

#Preview("Buy button, largest text") {
    ListItemBuyButton(label: "Record purchase of Lego Set", action: {})
        .padding(AppSpacing.lg)
        .background(Color.backgroundPrimaryColor)
        .dynamicTypeSize(.accessibility5)
}
