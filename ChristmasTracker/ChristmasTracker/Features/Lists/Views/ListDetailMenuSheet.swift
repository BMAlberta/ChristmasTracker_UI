//
//  ListDetailMenuSheet.swift
//  ChristmasTracker
//
//  LST1-6c: the temporary list actions menu (LST1-7 replaces it). It offers only the rows the view state
//  gives (`ListDetailActions.menuRows`, from the capability flags): Edit list, Members, Archive list and
//  Leave list. Archive and Leave keep their existing confirmations, each attached to its own trigger.
//

import SwiftUI

struct ListDetailMenuSheet: View {
    let rows: [ListMenuRow]
    let isMutating: Bool
    let onEdit: () -> Void
    let onMembers: () -> Void
    let onArchive: () -> Void
    let onLeave: () -> Void
    let onClose: () -> Void

    @State private var showArchiveConfirmation = false
    @State private var showLeaveConfirmation = false

    var body: some View {
        NavigationStack {
            VStack(spacing: AppSpacing.md) {
                ForEach(rows, id: \.self) { row in
                    rowButton(row)
                }
                Spacer(minLength: .zero)
            }
            .padding(EdgeInsets.appScreenPadding)
            .background(Color.backgroundPrimaryColor)
            .navigationTitle("List actions")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done", action: onClose)
                }
            }
        }
        .presentationDetents([.medium])
    }

    @ViewBuilder
    private func rowButton(_ row: ListMenuRow) -> some View {
        switch row {
        case .editList:
            Button(action: onEdit) {
                Label("Edit list", systemImage: AppIcons.edit)
                    .font(.appHeadline)
                    .frame(maxWidth: .infinity, minHeight: AppSize.minTarget)
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("menu.edit")
        case .members:
            Button(action: onMembers) {
                Label("Members", systemImage: AppIcons.members)
                    .font(.appHeadline)
                    .frame(maxWidth: .infinity, minHeight: AppSize.minTarget)
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("menu.members")
        case .archive:
            archiveButton
        case .leave:
            leaveButton
        }
    }

    /// The confirmation dialog is attached to this trigger, not to the screen.
    private var archiveButton: some View {
        Button(role: .destructive) {
            showArchiveConfirmation = true
        } label: {
            Label(ListArchiveConfirmation.actionTitle, systemImage: AppIcons.archive)
                .font(.appHeadline)
                .frame(maxWidth: .infinity, minHeight: AppSize.minTarget)
        }
        .buttonStyle(.bordered)
        .destructiveTint()
        .disabled(isMutating)
        .accessibilityHint("Moves this list to Archived after you confirm")
        .accessibilityIdentifier("menu.archive")
        .confirmationDialog(
            ListArchiveConfirmation.title,
            isPresented: $showArchiveConfirmation,
            titleVisibility: .visible
        ) {
            Button(ListArchiveConfirmation.confirmButtonTitle, role: .destructive, action: onArchive)
                .destructiveTint()
            Button("Cancel", role: .cancel) { }
        } message: {
            Text(ListArchiveConfirmation.message)
        }
    }

    /// The confirmation dialog is attached to this trigger, not to the screen.
    private var leaveButton: some View {
        Button(role: .destructive) {
            showLeaveConfirmation = true
        } label: {
            Label("Leave list", systemImage: AppIcons.leave)
                .font(.appHeadline)
                .frame(maxWidth: .infinity, minHeight: AppSize.minTarget)
        }
        .buttonStyle(.bordered)
        .destructiveTint()
        .disabled(isMutating)
        .accessibilityHint("Removes this list from your lists after you confirm")
        .accessibilityIdentifier("menu.leave")
        .confirmationDialog(
            LeaveListConfirmation.title,
            isPresented: $showLeaveConfirmation,
            titleVisibility: .visible
        ) {
            Button(LeaveListConfirmation.confirmButtonTitle, role: .destructive, action: onLeave)
                .destructiveTint()
            Button("Cancel", role: .cancel) { }
        } message: {
            Text(LeaveListConfirmation.message)
        }
    }
}

#Preview("Owner menu") {
    ListDetailMenuSheet(
        rows: [.editList, .members, .archive, .leave], isMutating: false,
        onEdit: {}, onMembers: {}, onArchive: {}, onLeave: {}, onClose: {}
    )
}
