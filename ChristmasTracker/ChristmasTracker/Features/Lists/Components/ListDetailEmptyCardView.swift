//
//  ListDetailEmptyCardView.swift
//  ChristmasTracker
//
//  LST1-6b / spec 02 section 7: the empty state of a list as one card. A tinted gift tile (brand green for your
//  own list, the person's hue otherwise), the title, one sentence and, when the content model has a button title,
//  a primary button. There is no button when nothing can be added, and a blind view's copy never mentions
//  purchases or surprises (the words come from `ListDetailEmptyState`). The tap is a parameter.
//

import SwiftUI

struct ListDetailEmptyCardView: View {
    let state: ListDetailEmptyState
    let hue: PersonHue
    let onAdd: () -> Void

    var body: some View {
        VStack(spacing: AppSpacing.lg) {
            AvatarTile(
                state: AvatarTileState(name: state.title, style: state.usesGiftTile ? .own : .person(hue)),
                size: AppSize.minRowHeight,
                iconName: AppIcons.gift
            )
            VStack(spacing: AppSpacing.xs) {
                Text(state.title)
                    .appText(.headline)
                    .foregroundStyle(Color.textPrimaryColor)
                    .accessibilityAddTraits(.isHeader)
                Text(state.message)
                    .appText(.body)
                    .foregroundStyle(Color.textMutedColor)
            }
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityElement(children: .combine)
            if let buttonTitle = state.buttonTitle {
                Button(buttonTitle, action: onAdd)
                    .buttonStyle(PrimaryButtonStyle())
                    .accessibilityIdentifier("list.empty.add")
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, AppSpacing.lg)
        .appCard()
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("list.empty")
    }
}

// MARK: - Previews

private struct EmptyPreview: View {
    let scenario: ListDetailBodyScenario

    var body: some View {
        if let state = scenario.content().empty {
            ListDetailEmptyCardView(state: state, hue: .c4, onAdd: {})
                .padding(AppSpacing.lg)
                .background(Color.backgroundPrimaryColor)
        }
    }
}

#Preview("Empty, can add") {
    EmptyPreview(scenario: .emptyCanAdd)
}

#Preview("Empty, recipient, dark") {
    EmptyPreview(scenario: .emptyRecipient)
        .preferredColorScheme(.dark)
}

#Preview("Empty, cannot add, largest text") {
    EmptyPreview(scenario: .emptyCannotAdd)
        .dynamicTypeSize(.accessibility5)
}

#Preview("Empty, can add, largest text") {
    EmptyPreview(scenario: .emptyCanAdd)
        .dynamicTypeSize(.accessibility5)
}
