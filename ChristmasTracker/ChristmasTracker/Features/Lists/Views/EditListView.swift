//
//  EditListView.swift
//  ChristmasTracker
//
//  Created by Brian Alberta on 2/13/26.
//
//  FRM1-4 (spec 04 section 4): a full-height sheet on the shared form anatomy. Green header with the close circle,
//  FIXED AFTER CREATION (recipient and year, read-only), DETAILS (name, theme), WHO CAN SEE IT (Private or Public,
//  plus the stored row of an Invite only or Friends only list until changed), the CO-OWNER card (only when the
//  flags or a co-owner call for it), and the action bar. Only changed fields are sent.
//

import SwiftUI

/// Edits the name, theme, visibility and co-owner of a list. Only changed fields are sent.
struct EditListView: View {

    let list: ListDetail

    @Environment(\.listService) var listService
    @Environment(\.authenticationService) var authenticationService
    @Environment(\.personHueAssigner) var hueAssigner
    @Environment(\.dynamicTypeSize) var dynamicTypeSize
    @Environment(\.dismiss) var dismiss

    @State var form: EditListFormState
    @State var timing = FormErrorTiming<EditListField>()
    @FocusState var focus: EditListField?

    @State var removeDialog = ConfirmationPresentation<EditListDialogTarget>.idle
    @State var isRemoving = false
    @State var isSaving = false
    @State var errorBanner: InlineErrorBannerState?
    @State var failedAction: EditFailedAction?
    /// The shipped message of a 404 `MEMBER_EMAIL_NOT_FOUND`, shown on the email field until the address changes.
    @State var emailNotFoundMessage: String?
    @State var isAskingDiscard = false

    init(list: ListDetail) {
        self.list = list
        _form = State(initialValue: EditListFormState(list: list))
    }

    /// The snapshot, or the fresh detail the service holds after a co-owner removal.
    var resolvedDetail: ListDetail {
        EditListDetailSource.resolve(snapshot: list, live: listService.currentListDetail)
    }

    var coOwnerCard: EditListCoOwnerCard { EditListCoOwnerCard(list: resolvedDetail) }

    var isBusy: Bool { isSaving || isRemoving }

    private var canTapRemove: Bool {
        removeDialog.isIdle && CoOwnerRemoval.canRemove(isMutating: listService.isMutating, isSaving: isBusy)
    }

    var body: some View {
        NavigationStack {
            FormScreen(actionBar: actionBar, header: header) {
                if let errorBanner {
                    InlineErrorBanner(
                        state: errorBanner,
                        onDismiss: { self.errorBanner = nil; failedAction = nil },
                        onRetry: retry,
                        messageIdentifier: "editList.banner",
                        retryIdentifier: "editList.bannerRetry",
                        dismissIdentifier: "editList.bannerDismiss"
                    )
                }
                FormGroupLabel(title: "Fixed after creation", iconName: AppIcons.lock)
                fixedCard
                FormGroupLabel(title: "Details", iconName: AppIcons.edit)
                detailsCard
                FormGroupLabel(title: "Who can see it", iconName: ListVisibility.private.icon)
                visibilityCard
                if coOwnerCard.isShown {
                    FormGroupLabel(title: "Co-owner", iconName: AppIcons.coOwner)
                    coOwnerCardView
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .keyboardDoneToolbar { focus = nil }
            .onChange(of: coOwnerCard.showsRemove) { _, offered in
                if !offered { removeDialog = removeDialog.targetsChanged(existing: []) }
            }
            .onDisappear {
                removeDialog = removeDialog.reset()
                errorBanner = nil
                failedAction = nil
            }
            .onChange(of: listService.goneListId) { _, goneId in
                if ListScreenExit.shouldDismissEdit(goneListId: goneId, editedListId: list.id) { dismiss() }
            }
            .onChange(of: focus) { old, new in
                if let old { timing.blur(old) }
                if let new { timing.focus(new) }
            }
            .formDiscardGuard(isDirty: form.isDirty, isSaving: isBusy, isAsking: $isAskingDiscard) { dismiss() }
        }
    }

    // MARK: Action bar and header

    var actionBar: FormActionBar {
        FormActionBar(
            state: form.actionBar, isBusy: isSaving, identifier: "editList.saveButton",
            onSubmit: { Task { await saveChanges() } }, onRevealErrors: revealErrors
        )
    }



    // MARK: Cards






    // MARK: Co-owner card



    func removeButton(name: String) -> some View {
        Button(role: .destructive) {
            removeDialog = removeDialog.requesting(.removeCoOwner)
        } label: {
            Text("Remove")
                .appText(.button)
                .foregroundStyle(Color.destructiveColor)
                .padding(.horizontal, AppSpacing.sm)
                .frame(minHeight: AppSize.minTarget)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!canTapRemove)
        .accessibilityLabel("Remove co-owner")
        .accessibilityHint("Asks you to confirm before removing the co-owner from this list.")
        .accessibilityIdentifier("editList.removeCoOwnerButton")
        // Attached to this button, not to the scroll view.
        // An alert, not a confirmationDialog: on this OS a dialog anchored to a button is a popover
        // with no Cancel button.
        // The wording is the shipped CoOwnerRemoveConfirmation, unchanged.
        .alert(
            CoOwnerRemoveConfirmation.title(displayName: name),
            isPresented: Binding(
                get: { removeDialog.isConfirming(.removeCoOwner) },
                set: { if !$0 { removeDialog = removeDialog.cancelled() } }
            )
        ) {
            Button(CoOwnerRemoveConfirmation.confirmButtonTitle, role: .destructive) { confirmRemoveCoOwner() }
                .destructiveTint()
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(CoOwnerRemoveConfirmation.message(displayName: name))
        }
    }





    // MARK: Bindings and events





    /// "Add a co-owner" and "Change" both open the email field and put the caret in it.
    func openEmailField() {
        form.openCoOwnerEmail()
        emailNotFoundMessage = nil
        focus = .coOwnerEmail
    }

    /// A tap on the dimmed button: every error at once, focus on the first one.
    private func revealErrors() {
        timing.revealAll()
        focus = timing.firstFieldToFocus(inOrder: EditListField.allCases) { form.error(for: $0) != nil }
    }

    private func retry() {
        Task {
            switch EditRetry.action(after: failedAction) {
            case .removeCoOwner: await removeCoOwner()
            case .save, .none: await saveChanges()
            }
        }
    }

    private func confirmRemoveCoOwner() {
        let result = removeDialog.confirmed(.removeCoOwner)
        removeDialog = result.presentation
        if result.run != nil {
            Task { await removeCoOwner() }
        }
    }

    // MARK: Actions

    private func removeCoOwner() async {
        isRemoving = true
        errorBanner = nil
        failedAction = nil
        defer { isRemoving = false }

        do {
            try await listService.removeCoOwner(listId: list.id)
        } catch {
            guard CoOwnerRemoval.presentation(for: error) != nil else { return }
            let listError = (error as? ListError) ?? .server
            errorBanner = MutationBanner.state(for: listError)?.usingRetryWording()
            failedAction = .removeCoOwner
            if ListScreenExit.shouldDismissEdit(for: listError) { dismiss() }
        }
    }

    private func saveChanges() async {
        guard !isBusy, let input = form.makeInput() else { return }
        isSaving = true
        errorBanner = nil
        failedAction = nil
        emailNotFoundMessage = nil
        focus = nil
        defer { isSaving = false }

        do {
            try await listService.updateList(id: list.id, input)
            dismiss()
        } catch is CancellationError {
            return
        } catch {
            let listError = (error as? ListError) ?? .server
            switch EditListFailure.placement(for: listError) {
            case .coOwnerEmailField(let message):
                emailNotFoundMessage = message
            case .closeSheet:
                dismiss()
            case .banner:
                errorBanner = MutationBanner.state(for: listError)?.usingRetryWording()
                failedAction = .save
            }
            // 422 CANNOT_EDIT_ARCHIVED_LIST stays a banner: the shipped ListScreenExit does not leave on it.
        }
    }
}

#Preview {
    EditListView(list: MockListData.ownerOfChildList)
        .environment(\.listService, ListService(
            repository: MockListRepository(),
            dataStore: ListDataStore()
        ))
}
