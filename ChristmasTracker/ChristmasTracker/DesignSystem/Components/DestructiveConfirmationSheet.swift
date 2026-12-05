//
//  DestructiveConfirmationSheet.swift
//  ChristmasTracker
//
//  The destructive sheet of the design language (section 4 and 5.8): a title that names the thing, a message that
//  spells out the consequences, a cranberry-FILLED confirm button and a plain Cancel. This is the only place in
//  the app where cranberry may fill a button; everywhere else a destructive action is a plain cranberry text row
//  or a bordered, tinted button. The identifiers are `<idPrefix>.title`, `.message`, `.confirm` and `.cancel`.
//

import SwiftUI

/// The cranberry fill of the destructive sheet's confirm button, with a contrast-tested label.
struct DestructiveFillButtonStyle: ButtonStyle {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        let labelColor = Color(label: DestructiveFillLabelTable.label(mode: colorScheme.themeMode))
        configuration.label
            .appText(.button)
            .foregroundStyle(labelColor)
            .padding(.horizontal, AppSpacing.lg)
            .frame(maxWidth: .infinity, minHeight: AppSize.minTarget)
            .background(Color.destructiveColor, in: Capsule())
            .opacity(isEnabled ? (configuration.isPressed ? 0.85 : 1) : 0.5)
            .contentShape(Capsule())
    }
}

struct DestructiveConfirmationSheet: View {
    let title: String
    let message: String
    let confirmTitle: String
    let cancelTitle: String
    /// Identifier prefix, for example `menu.archive` gives `menu.archive.confirm`.
    let idPrefix: String
    let isBusy: Bool
    let onConfirm: () -> Void
    let onCancel: () -> Void

    @State private var latch = ConfirmOnce()
    /// The measured height of the padded content (R4); nil until the first layout.
    @State private var contentHeight: CGFloat?
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppSpacing.lg) {
                Text(title)
                    .appText(.headline)
                    .foregroundStyle(Color.textPrimaryColor)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier(identifier("title"))
                Text(message)
                    .appText(.body)
                    .foregroundStyle(Color.textPrimaryColor)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier(identifier("message"))
                buttons
            }
            .padding(.horizontal, AppSpacing.lg)
            .padding(.top, AppSpacing.xl)
            .padding(.bottom, AppSpacing.lg)
            .frame(maxWidth: .infinity, alignment: .leading)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { contentHeight = $0 }
        }
        .appSheetChrome(detents: DestructiveSheetDetents.detents(
            measuredHeight: contentHeight, isAccessibilitySize: dynamicTypeSize.isAccessibilitySize
        ))
    }

    private var buttons: some View {
        VStack(spacing: AppSpacing.sm) {
            // The sheet is still on screen while it animates away: the latch lets the handler run once.
            Button(confirmTitle, role: .destructive) {
                if latch.claim() { onConfirm() }
            }
                .buttonStyle(DestructiveFillButtonStyle())
                .destructiveTint()
                .disabled(isBusy || latch.isUsed)
                .accessibilityIdentifier(identifier("confirm"))
            Button(cancelTitle, action: onCancel)
                .appText(.button)
                .foregroundStyle(Color.textPrimaryColor)
                .frame(maxWidth: .infinity, minHeight: AppSize.minTarget)
                .contentShape(Rectangle())
                .buttonStyle(.plain)
                .accessibilityIdentifier(identifier("cancel"))
        }
    }

    private func identifier(_ part: String) -> String {
        idPrefix + "." + part
    }
}

#Preview("Archive") {
    DestructiveConfirmationSheet(
        title: "Archive Tommy's Wishes?",
        message: "Tommy's list becomes read-only. Items stay, and purchases already recorded still count toward your spend and budget. This can't be undone.",
        confirmTitle: "Archive list", cancelTitle: "Cancel", idPrefix: "menu.archive",
        isBusy: false, onConfirm: {}, onCancel: {}
    )
}
