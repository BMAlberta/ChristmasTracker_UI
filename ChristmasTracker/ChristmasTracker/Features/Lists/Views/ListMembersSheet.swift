//
//  ListMembersSheet.swift
//  ChristmasTracker
//
//  LST1-7 / spec 02 section 9: the Members sheet. It renders a ListMembersSheetContent: the title, the list
//  name, a card of rows (avatar in the person's hue, name, role, and a Remove button only where the content
//  gives one), the owner-only note, the primary "Add a member" and a secondary "Close". The screen owns the
//  confirmations and the service calls; this view reports taps. There is no Leave here (it lives in the List
//  actions sheet). The screen's action banner is drawn inside the sheet, which covers the screen's own.
//

import SwiftUI

struct ListMembersSheet: View {
    let content: ListMembersSheetContent
    let hue: (String) -> PersonHue
    let isMutating: Bool
    /// The screen owns this value; the dialogs are shown from it and report through the closures.
    let dialog: ConfirmationPresentation<MembersDialogTarget>
    let actionBanner: InlineErrorBannerState?
    let onRetryAction: () -> Void
    let onDismissBanner: () -> Void
    let onRequest: (MembersDialogTarget) -> Void
    let onCancel: () -> Void
    let onConfirm: (MembersDialogTarget) -> Void
    let onAdd: () -> Void
    let onClose: () -> Void

    /// Competing member controls are off while a mutation runs or a dialog is open.
    private var controlsDisabled: Bool {
        isMutating || !dialog.isIdle
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppSpacing.lg) {
                titleBlock
                if let actionBanner {
                    InlineErrorBanner(state: actionBanner, onDismiss: onDismissBanner, onRetry: onRetryAction)
                        .accessibilityIdentifier("members.actionBanner")
                }
                rowsCard
                if let note = content.ownerOnlyNote {
                    Text(note)
                        .appText(.secondary)
                        .foregroundStyle(Color.textMutedColor)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("members.ownerNote")
                }
                buttons
            }
            .padding(.horizontal, AppSpacing.lg)
            .padding(.top, AppSpacing.xl)
            .padding(.bottom, AppSpacing.lg)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .appFitContentSheet()
    }

    private var titleBlock: some View {
        VStack(alignment: .leading, spacing: AppSpacing.xs) {
            Text(content.title)
                .appText(.headline)
                .foregroundStyle(Color.textPrimaryColor)
                .accessibilityAddTraits(.isHeader)
            Text(content.subtitle)
                .appText(.secondary)
                .foregroundStyle(Color.textMutedColor)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var rowsCard: some View {
        VStack(spacing: AppSpacing.sm) {
            ForEach(content.rows) { row in
                MemberSheetRow(
                    row: row,
                    hue: hue(row.id),
                    controlsDisabled: controlsDisabled,
                    isConfirming: dialog.isConfirming(Self.target(of: row)),
                    onRequest: { onRequest(Self.target(of: row)) },
                    onCancel: onCancel,
                    onConfirm: { onConfirm(Self.target(of: row)) }
                )
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .appCard()
    }

    private var buttons: some View {
        VStack(spacing: AppSpacing.sm) {
            if content.showsAddMember {
                Button(action: onAdd) {
                    Label("Add a member", systemImage: AppIcons.addPerson)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(controlsDisabled)
                .accessibilityHint("Invites a person to this list by email")
                .accessibilityIdentifier("members.add")
            }
            Button(action: onClose) {
                Text("Close")
                    .frame(maxWidth: .infinity, minHeight: AppSize.minTarget)
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("members.close")
        }
    }

    /// The dialog target of a row's Remove: the co-owner removal or one member's removal.
    private static func target(of row: ListMembersSheetContent.Row) -> MembersDialogTarget {
        row.remove?.kind == .coOwner ? .removeCoOwner : .removeMember(userId: row.id)
    }
}

// MARK: - Row

private struct MemberSheetRow: View {
    let row: ListMembersSheetContent.Row
    let hue: PersonHue
    let controlsDisabled: Bool
    let isConfirming: Bool
    let onRequest: () -> Void
    let onCancel: () -> Void
    let onConfirm: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var layout: MembersRowLayout {
        MembersRowLayout(isAccessibilitySize: dynamicTypeSize.isAccessibilitySize)
    }

    var body: some View {
        Group {
            if layout.isStacked {
                // F1: the person on top at full width, Remove as a full-width text button below.
                VStack(alignment: .leading, spacing: AppSpacing.sm) {
                    person
                    if let remove = row.remove { removeButton(remove) }
                }
            } else {
                HStack(spacing: AppSpacing.md) {
                    person
                    if let remove = row.remove { removeButton(remove) }
                }
            }
        }
        .frame(minHeight: AppSize.minTarget)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityID.make("members.row", id: row.id))
    }

    /// The avatar, the name and the role. Names and roles wrap between words only.
    private var person: some View {
        // F11: at accessibility sizes the avatar top-aligns with the name block, so a name that wraps over several lines does not centre it.
        HStack(alignment: layout.isStacked ? .top : .center, spacing: AppSpacing.md) {
            AvatarTile(state: AvatarTileState(name: row.name, style: .person(hue)), size: AppSize.avatarSmall)
                // The tile stops growing at the largest regular size so the name keeps the width.
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                .accessibilityHidden(true)
                .overlay { Color.clear.accessibilityIdentifier("members.avatar") }
            VStack(alignment: .leading, spacing: AppSpacing.xs) {
                Text(row.name)
                    .appText(.rowTitle)
                    .foregroundStyle(Color.textPrimaryColor)
                Text(row.roleLabel)
                    .appText(.secondary)
                    .foregroundStyle(Color.textMutedColor)
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            // The element spans the column it is laid out in, not only the width of its words.
            .contentShape(.accessibility, Rectangle())
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(row.name), \(row.roleLabel)")
            .accessibilityIdentifier("members.name")
        }
    }

    @ViewBuilder
    private func removeLabel(_ remove: ListMembersSheetContent.Remove) -> some View {
        if layout.removeShowsTitle {
            Text(remove.accessibilityLabel)
                .appText(.button)
                .foregroundStyle(Color.destructiveColor)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, minHeight: AppSize.minTarget)
        } else {
            Label("Remove", systemImage: AppIcons.removePerson)
                .labelStyle(.iconOnly)
                .foregroundStyle(Color.destructiveColor)
                .frame(minWidth: AppSize.minTarget, minHeight: AppSize.minTarget)
        }
    }

    private func removeButton(_ remove: ListMembersSheetContent.Remove) -> some View {
        let confirmation = confirmationTexts(remove)
        return Button(role: .destructive, action: onRequest) {
            removeLabel(remove)
        }
        .buttonStyle(.plain)
        .destructiveTint()
        .disabled(controlsDisabled)
        .accessibilityLabel(remove.accessibilityLabel)
        .accessibilityHint("Asks you to confirm before removing this person")
        .accessibilityIdentifier("members.remove")
        // Attached to this row's own Remove button, not to the screen.
        .confirmationDialog(
            confirmation.title,
            isPresented: Binding(
                get: { isConfirming },
                set: { if !$0 { onCancel() } }
            ),
            titleVisibility: .visible
        ) {
            Button(confirmation.confirmButtonTitle, role: .destructive, action: onConfirm)
                .destructiveTint()
            Button("Cancel", role: .cancel) { }
        } message: {
            Text(confirmation.message)
        }
    }

    /// The existing confirmation texts: one for a member, one for the co-owner.
    private func confirmationTexts(_ remove: ListMembersSheetContent.Remove) -> (title: String, message: String, confirmButtonTitle: String) {
        switch remove.kind {
        case .coOwner:
            return (
                CoOwnerRemoveConfirmation.title(displayName: row.name),
                CoOwnerRemoveConfirmation.message(displayName: row.name),
                CoOwnerRemoveConfirmation.confirmButtonTitle
            )
        case .member:
            return (
                MemberRemoveConfirmation.title(displayName: row.name),
                MemberRemoveConfirmation.message(displayName: row.name),
                MemberRemoveConfirmation.confirmButtonTitle
            )
        }
    }
}
