//
//  AddItemView.swift
//  ChristmasTracker
//
//  Created by Brian Alberta on 2/16/26.
//
//  FRM1-5 (spec 04 sections 5, 6): a full-height sheet on the shared form anatomy. Green header with the close
//  circle, the ITEM and DETAILS cards, the PURCHASE card (only when the flags allow it) and the action bar. The
//  header, banner and summary live in `AddItemView+Sections.swift`; the logic of the form is `AddItemFormState`.
//

import SwiftUI

/// The add form. A creation error is held here, in local state, and shown in an inline banner;
/// it disappears on dismiss, a successful retry, closing the sheet, or leaving the screen.
struct AddItemView: View {
    let listId: String
    let context: ItemListContext
    /// The list's title, the header's subtitle.
    var listTitle: String?
    /// Called when the item was added but the Record purchase sheet was cancelled: the list shows a toast.
    var onPurchaseCancelled: (() -> Void)?

    @Environment(\.itemService) var itemService
    @Environment(\.listService) private var listService
    @Environment(\.spendingCacheInvalidator) private var spendingCacheInvalidator
    @Environment(\.dismiss) var dismiss

    /// One locale for the option's total text and for the Record Purchase model that parses it.
    private let formLocale: Locale

    @State var form: AddItemFormState
    @State var timing = FormErrorTiming<ItemFormField>()
    @FocusState var focus: ItemFormField?
    @State var imageFill = ItemImageFillModel(mode: .add)
    @State var isImageLinkOpen = false
    @State private var step = OffListPurchaseStep.idle
    @State private var purchaseSheetItem: ListItem?
    /// The prefill captured before the create was sent; the sheet uses only this.
    @State private var purchaseStartingInput: RecordPurchaseFormInput?
    @State var isCreating = false
    @State var creationError: ItemError?
    @State var isAskingDiscard = false
    /// Set when the Record purchase sheet was cancelled; the list's toast is shown once this form has gone.
    @State private var purchaseWasCancelled = false

    init(
        listId: String,
        context: ItemListContext,
        recipientName: String = "",
        listTitle: String? = nil,
        onPurchaseCancelled: (() -> Void)? = nil
    ) {
        self.listId = listId
        self.context = context
        self.listTitle = listTitle
        self.onPurchaseCancelled = onPurchaseCancelled
        let locale = Locale.current
        formLocale = locale
        _form = State(initialValue: AddItemFormState(
            capabilities: context.capabilities, recipientName: recipientName, locale: locale
        ))
    }

    /// True while a create is running or once the item exists: the form is locked.
    var isLocked: Bool { isCreating || !step.allowsCreate }

    var body: some View {
        NavigationStack {
            FormScreen(actionBar: actionBar, header: header) {
                creationBanner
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
                    idPrefix: "item.add",
                    shownError: { form.shownError(for: $0, timing: timing) },
                    focus: $focus,
                    onEdited: { timing.edited($0) },
                    onSelectBand: { form.selectPriority($0) }
                )
                if form.isPurchaseToggleShown {
                    OffListPurchaseToggleSection(isOn: $form.wantsPurchase, isDisabled: isLocked)
                    purchaseSummaryLine
                }
            }
            .disabled(isLocked)
            .toolbar(.hidden, for: .navigationBar)
            .keyboardDoneToolbar { focus = nil }
            .onChange(of: focus) { old, new in
                if let old { timing.blur(old) }
                if let new { timing.focus(new) }
            }
            .onDisappear {
                imageFill.cancel()
                creationError = nil
                if purchaseWasCancelled { onPurchaseCancelled?() }
            }
            .formDiscardGuard(isDirty: form.isDirty, isSaving: isLocked, isAsking: $isAskingDiscard) { dismiss() }
            .sheet(item: $purchaseSheetItem, onDismiss: sheetDismissed) { item in
                purchaseSheet(for: item)
            }
        }
    }

    // MARK: - Create

    func createItem() async {
        guard let input = form.makeInput(), !isCreating, step.beginCreate() else { return }
        // Snapshot the purchase request now: after the await only this copy is used, so the
        // Record Purchase form always matches what was sent to the server.
        let startingInput = form.purchaseStartingInput
        imageFill.cancel()
        creationError = nil
        isCreating = true
        defer { isCreating = false }
        do {
            let item = try await itemService.createItem(listId: listId, input)
            created(item, startingInput: startingInput)
        } catch is CancellationError {
            // The session ended or the task was cancelled: nothing to show.
            step.createFailed()
        } catch {
            step.createFailed()
            let itemError = (error as? ItemError) ?? ItemError.server
            if ItemErrorPresentation.leavesScreen(itemError) {
                dismiss()
            } else {
                creationError = itemError
            }
        }
    }

    /// A tap on the dimmed button: every error at once, focus on the first one.
    func revealErrors() {
        timing.revealAll()
        if form.error(for: .imageUrl) != nil { isImageLinkOpen = true }
        focus = timing.firstFieldToFocus(inOrder: ItemFormField.allCases) { form.error(for: $0) != nil }
    }

    /// With a purchase requested and a starting input, the Record Purchase form opens for the new
    /// item; otherwise the form closes as it always did.
    private func created(_ item: ListItem, startingInput: RecordPurchaseFormInput?) {
        let opensPurchase = startingInput != nil
        step.createSucceeded(item, opensPurchase: opensPurchase)
        if opensPurchase {
            purchaseStartingInput = startingInput
            purchaseSheetItem = item
        } else {
            dismiss()
        }
    }

    // MARK: - Purchase sheet

    private func purchaseSheet(for item: ListItem) -> some View {
        RecordPurchaseEnvironmentReader { service in
            RecordPurchaseContent(
                model: RecordPurchaseModel(
                    item: item,
                    context: context,
                    service: service,
                    locale: formLocale,
                    startingInput: purchaseStartingInput
                ),
                onFinish: { finish in finishPurchase(finish, item: item) }
            )
        }
        .interactiveDismissDisabled()
    }

    /// Every finish closes the sheet and the form. A recorded purchase or a check of the item
    /// refreshes the screens afterwards; the runner is built before the form goes away. A cancelled sheet leaves the
    /// item on the list, unpurchased, and the list says so in a toast once the form is gone (spec 04 section 6).
    private func finishPurchase(_ finish: RecordPurchaseFinish, item: ListItem) {
        step.purchaseFinished()
        purchaseSheetItem = nil
        let runner = PurchaseRefreshRunner(
            itemService: itemService,
            listService: listService,
            spendingCaches: spendingCacheInvalidator
        )
        dismiss()
        switch finish {
        case .recorded, .checkItem:
            let itemId = item.id
            let itemListId = item.listId
            Task { await runner.runAfterPurchase(itemId: itemId, listId: itemListId) }
        case .itemGone:
            break
        case .cancelled:
            purchaseWasCancelled = true
        }
    }

    /// A sheet that closes without a finish (not expected, the sheet is not swipe-dismissible)
    /// still ends the form: the item stays created and unpurchased.
    private func sheetDismissed() {
        guard step.pendingItem != nil else { return }
        step.purchaseFinished()
        dismiss()
    }
}

#Preview("Owner") {
    AddItemView(listId: "mock-list-child", context: ItemListContext(capabilities: MockListData.ownerCapabilities))
        .environment(\.itemService, ItemService(
            repository: MockItemRepository(),
            dataStore: ItemDataStore()
        ))
        .environment(\.linkPreviewService, LinkPreviewService(repository: MockLinkPreviewRepository()))
}

#Preview("Member (surprise item)") {
    AddItemView(
        listId: "mock-list-member", context: ItemListContext(capabilities: MockListData.memberCapabilities),
        recipientName: "Jordan Sample", listTitle: "Pat's Holiday List"
    )
        .environment(\.itemService, ItemService(
            repository: MockItemRepository(),
            dataStore: ItemDataStore()
        ))
        .environment(\.linkPreviewService, LinkPreviewService(repository: MockLinkPreviewRepository()))
}
