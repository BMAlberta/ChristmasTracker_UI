//
//  FullErrorStateView.swift
//  ChristmasTracker
//
//  The one full-error state (design language 5.12): a failed read with nothing to show.
//  Centered in the content area: a destructive-tint tile with the alert icon, a bold title,
//  the policy sentence, "Nothing was lost", and one primary Retry button. The tile text is one
//  accessibility element, the Retry button its own element after it, and the text is announced
//  when the state appears.
//

import SwiftUI

struct FullErrorStateView: View {
    let state: FullErrorState
    let onRetry: () -> Void
    /// Optional identifier hooks for UI tests: the message element and the Retry button.
    var messageIdentifier: String?
    var retryIdentifier: String?

    init(
        state: FullErrorState,
        onRetry: @escaping () -> Void,
        messageIdentifier: String? = nil,
        retryIdentifier: String? = nil
    ) {
        self.state = state
        self.onRetry = onRetry
        self.messageIdentifier = messageIdentifier
        self.retryIdentifier = retryIdentifier
    }

    var body: some View {
        VStack(spacing: AppSpacing.xl) {
            VStack(spacing: AppSpacing.md) {
                iconTile
                Text(state.title)
                    .font(.appTitle3)
                    .foregroundStyle(Color.textPrimaryColor)
                Text(state.message)
                    .font(.appBody)
                    .foregroundStyle(Color.textPrimaryColor)
                Text(state.reassurance)
                    .font(.appSubheadline)
                    .foregroundStyle(Color.textMutedColor)
            }
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(state.accessibilityLabel)
            .optionalIdentifier(messageIdentifier)

            Button(action: onRetry) {
                Text(state.actionTitle)
                    .frame(minHeight: AppSize.minTarget)
            }
            .buttonStyle(PrimaryButtonStyle())
            .optionalIdentifier(retryIdentifier)
        }
        .padding(AppSpacing.xl)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear {
            AccessibilityNotification.Announcement(state.announcement).post()
        }
    }

    private var iconTile: some View {
        Image(systemName: AppIcons.alert)
            .font(.appTitle2)
            .foregroundStyle(Color.destructiveColor)
            .padding(AppSpacing.lg)
            .background(
                Color.destructiveColor.opacity(InlineErrorBannerStyle.backgroundOpacity),
                in: .rect(cornerRadius: AppRadius.tile)
            )
            .accessibilityHidden(true)
    }
}

private extension View {
    /// Sets the identifier only when there is one.
    @ViewBuilder
    func optionalIdentifier(_ identifier: String?) -> some View {
        if let identifier {
            accessibilityIdentifier(identifier)
        } else {
            self
        }
    }
}

#Preview("Light") {
    FullErrorStateView(
        state: FullErrorState(what: "your lists", message: "Couldn't reach the server."),
        onRetry: {}
    )
    .background(Color.backgroundPrimaryColor)
    .preferredColorScheme(.light)
}

#Preview("Dark") {
    FullErrorStateView(
        state: FullErrorState(what: "this list", message: "Couldn't reach the server."),
        onRetry: {}
    )
    .background(Color.backgroundPrimaryColor)
    .preferredColorScheme(.dark)
}

#Preview("Large type") {
    FullErrorStateView(
        state: FullErrorState(
            what: "your purchases",
            message: "The server had a problem. Please try again in a moment."
        ),
        onRetry: {}
    )
    .background(Color.backgroundPrimaryColor)
    .dynamicTypeSize(.accessibility3)
}
