//
//  ListActionsSheet.swift
//  ChristmasTracker
//
//  LST1-7 / spec 02 section 6: the List actions sheet. It offers only the rows the view state gives
//  (`ListDetailActions.menuRows`, from the capability flags), in order: Edit list and Members as normal rows,
//  Archive list and Leave list as plain cranberry text rows (cranberry FILL belongs to the destructive
//  confirmation sheet only). Archive and Leave do not run here: they hand over to their confirmation sheets.
//

import SwiftUI

struct ListActionsSheet: View {
    let rows: [ListMenuRow]
    let isMutating: Bool
    let onEdit: () -> Void
    let onMembers: () -> Void
    let onArchive: () -> Void
    let onLeave: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                Text("List actions")
                    .appText(.headline)
                    .foregroundStyle(Color.textPrimaryColor)
                    .accessibilityAddTraits(.isHeader)
                    .padding(.bottom, AppSpacing.sm)
                ForEach(rows, id: \.self) { row in
                    rowButton(row)
                }
            }
            .padding(.horizontal, AppSpacing.lg)
            .padding(.top, AppSpacing.xl)
            .padding(.bottom, AppSpacing.lg)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .appFitContentSheet()
    }

    @ViewBuilder
    private func rowButton(_ row: ListMenuRow) -> some View {
        switch row {
        case .editList:
            normalRow(title: "Edit list", icon: AppIcons.edit, id: "menu.edit", action: onEdit)
        case .members:
            normalRow(title: "Members", icon: AppIcons.members, id: "menu.members", action: onMembers)
        case .archive:
            destructiveRow(title: "Archive list", icon: AppIcons.archive, id: "menu.archive", action: onArchive)
        case .leave:
            destructiveRow(title: "Leave list", icon: AppIcons.leave, id: "menu.leave", action: onLeave)
        }
    }

    private func normalRow(title: String, icon: String, id: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            rowLabel(title: title, icon: icon, color: Color.textPrimaryColor)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(id)
    }

    /// A plain text row in cranberry: no fill, no border.
    private func destructiveRow(title: String, icon: String, id: String, action: @escaping () -> Void) -> some View {
        Button(role: .destructive, action: action) {
            rowLabel(title: title, icon: icon, color: Color.destructiveColor)
        }
        .buttonStyle(.plain)
        .destructiveTint()
        .disabled(isMutating)
        .accessibilityIdentifier(id)
    }

    private func rowLabel(title: String, icon: String, color: Color) -> some View {
        HStack(spacing: AppSpacing.md) {
            Image(systemName: icon)
                .accessibilityHidden(true)
            Text(title)
            Spacer(minLength: .zero)
        }
        .appText(.rowTitle)
        .foregroundStyle(color)
        .frame(maxWidth: .infinity, minHeight: AppSize.minTarget, alignment: .leading)
        .contentShape(Rectangle())
    }
}

#Preview("Owner actions") {
    ListActionsSheet(
        rows: [.editList, .members, .archive, .leave], isMutating: false,
        onEdit: {}, onMembers: {}, onArchive: {}, onLeave: {}
    )
}
