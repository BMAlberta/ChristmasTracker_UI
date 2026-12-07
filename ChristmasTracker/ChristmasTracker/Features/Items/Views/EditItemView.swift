//
//  EditItemView.swift
//  ChristmasTracker
//
//  Created by Brian Alberta on 2/16/26.
//
//  FRM1-5 (spec 04 sections 5 and 5.3): a full-height sheet on the shared form anatomy. The same ITEM and DETAILS
//  cards as Add, no PURCHASE card. It opens on the stored values; only changed fields are sent, the priority only
//  when its band changes. The logic is `EditItemFormState`.
//

import SwiftUI

/// The edit form. A save error is held here, in local state, and shown in an inline banner. A
/// "not found" means the item is gone, so the sheet closes (the detail screen closes with it).
struct EditItemView: View {
    let item: ListItem

    @Environment(\.itemService) private var itemService
    @Environment(\.dismiss) private var dismiss

    @State private var form: EditItemFormState
    @State private var timing = FormErrorTiming<ItemFormField>()
    @FocusState private var focus: ItemFormField?
    @State private var imageFill: ItemImageFillModel
    @State private var isImageLinkOpen = false
    @State private var isSaving = false
    @State private var saveError: ItemError?
    @State private var isAskingDiscard = false

    init(item: ListItem) {
        self.item = item
        _form = State(initialValue: EditItemFormState(item: item))
        _imageFill = State(initialValue: ItemImageFillModel(
            mode: .edit(savedUrl: item.url),
            initialImageUrl: item.imageUrl ?? ""
        ))
    }

    var body: some View {
        NavigationStack {
            FormScreen(actionBar: actionBar, header: header) {
                banner
                ItemFormFields(
                    name: $form.name,
                    description: $form.description,
                    url: $form.url,
                    imageUrl: $form.imageUrl,
                    priceText: $form.priceText,
                    quantity: $form.quantity,
                    isImageLinkOpen: $isImageLinkOpen,
                    priority: form.priority,
                    priceLabel: form.priceLabel,
                    imageFill: imageFill,
                    idPrefix: "item.edit",
                    shownError: { form.shownError(for: $0, timing: timing) },
                    focus: $focus,
                    onEdited: { timing.edited($0) },
                    onSelectBand: { form.selectPriority($0) }
                )
            }
            .disabled(isSaving)
            .toolbar(.hidden, for: .navigationBar)
            .keyboardDoneToolbar { focus = nil }
            .onChange(of: focus) { old, new in
                if let old { timing.blur(old) }
                if let new { timing.focus(new) }
            }
            .onDisappear {
                imageFill.cancel()
                saveError = nil
            }
            .formDiscardGuard(isDirty: form.isDirty, isSaving: isSaving, isAsking: $isAskingDiscard) { dismiss() }
        }
    }

    // MARK: - Pieces

    private var actionBar: FormActionBar {
        FormActionBar(
            state: form.actionBar, isBusy: isSaving, identifier: "item.edit.saveButton",
            onSubmit: { Task { await saveChanges() } }, onRevealErrors: revealErrors
        )
    }

    private var header: some View {
        ItemFormHeaderView(
            header: form.header, subtitle: nil, idPrefix: "item.edit", iconName: AppIcons.edit,
            onClose: {
                FormDiscardRule.request(isDirty: form.isDirty, isSaving: isSaving, isAsking: $isAskingDiscard) {
                    saveError = nil
                    dismiss()
                }
            }
        )
    }

    @ViewBuilder
    private var banner: some View {
        if let state = saveError.flatMap({ ItemErrorPresentation.banner(for: $0, hasRetryAction: true) }) {
            InlineErrorBanner(
                state: state.usingRetryWording(),
                onDismiss: { saveError = nil },
                onRetry: { Task { await saveChanges() } },
                messageIdentifier: "item.edit.banner",
                retryIdentifier: "item.edit.bannerRetry",
                dismissIdentifier: "item.edit.bannerDismiss"
            )
        }
    }

    /// A tap on the dimmed button: every error at once, focus on the first one.
    private func revealErrors() {
        timing.revealAll()
        if form.error(for: .imageUrl) != nil { isImageLinkOpen = true }
        focus = timing.firstFieldToFocus(inOrder: ItemFormField.allCases) { form.error(for: $0) != nil }
    }

    // MARK: - Save

    private func saveChanges() async {
        guard let input = form.makeInput(), !isSaving else { return }
        imageFill.cancel()
        saveError = nil
        isSaving = true
        defer { isSaving = false }
        do {
            try await itemService.updateItem(id: item.id, input)
            dismiss()
        } catch is CancellationError {
            // The session ended or the task was cancelled: nothing to show.
        } catch {
            let itemError = (error as? ItemError) ?? ItemError.server
            if ItemErrorPresentation.leavesScreen(itemError) {
                dismiss()
            } else {
                saveError = itemError
            }
        }
    }
}

#Preview {
    EditItemView(item: MockItemSeed.items[0])
        .environment(\.itemService, ItemService(
            repository: MockItemRepository(),
            dataStore: ItemDataStore()
        ))
        .environment(\.linkPreviewService, LinkPreviewService(repository: MockLinkPreviewRepository()))
}
