//
//  RecordPurchaseQuickPreviews.swift
//  ChristmasTracker
//
//  LST1-8: previews of the quick record-purchase sheet: the form, an over-purchase note, the budget check
//  (recipient and total warning, the mock asks above 50), the expired confirmation and an error. Mock data only.
//

import SwiftUI

@MainActor
private enum RecordPurchaseQuickPreviewSupport {
    nonisolated static let recipient = ListItemPerson(id: "preview-recipient", displayName: "Tommy")

    static let item = ListItem(
        id: "preview-item",
        listId: "preview-list",
        name: "Building Blocks",
        description: "A set of blocks for previews",
        expectedUnitPrice: 39.99,
        quantityRequested: 3,
        priority: 2,
        status: .partial,
        offList: false,
        createdBy: recipient,
        createdAt: Date(timeIntervalSince1970: 1_700_000_000),
        canEdit: false,
        canDelete: false,
        quantityPurchased: 1,
        quantityRemaining: 2
    )

    static let context = ItemListContext(capabilities: MockListData.memberCapabilities)

    /// `denied` makes the mock answer 403, for the error preview.
    static func model(denied: Bool = false) -> RecordPurchaseModel {
        let access: MockPurchaseAccess = denied ? .forbidden : .allowed(recipient: recipient)
        return RecordPurchaseModel(
            item: item,
            context: context,
            service: PurchaseService(repository: MockPurchaseRecorder(access: { _ in access })),
            asksBeforeOverPurchase: false
        )
    }

    static func sheet(_ model: RecordPurchaseModel) -> RecordPurchaseQuickContent {
        RecordPurchaseQuickContent(
            model: model, item: item, context: context, recipientName: recipient.displayName, onFinish: { _ in }
        )
    }
}

/// Fills the form and taps Record once, so the preview shows the state that follows.
private struct DrivenQuickPreview: View {
    @State private var model: RecordPurchaseModel
    private let cost: String

    init(model: RecordPurchaseModel, cost: String) {
        _model = State(initialValue: model)
        self.cost = cost
    }

    var body: some View {
        RecordPurchaseQuickPreviewSupport.sheet(model)
            .task {
                model.input.totalCostText = cost
                await model.recordTapped()
            }
    }
}

#Preview("Form") {
    RecordPurchaseQuickPreviewSupport.sheet(RecordPurchaseQuickPreviewSupport.model())
}

#Preview("Over-purchase note") {
    let model = RecordPurchaseQuickPreviewSupport.model()
    model.input.quantity = 3
    model.input.totalCostText = "39.99"
    return RecordPurchaseQuickPreviewSupport.sheet(model)
}

#Preview("Check your budget") {
    DrivenQuickPreview(model: RecordPurchaseQuickPreviewSupport.model(), cost: "90.00")
}

#Preview("Error") {
    DrivenQuickPreview(model: RecordPurchaseQuickPreviewSupport.model(denied: true), cost: "19.99")
}

#Preview("Form, largest text, dark") {
    RecordPurchaseQuickPreviewSupport.sheet(RecordPurchaseQuickPreviewSupport.model())
        .dynamicTypeSize(.accessibility5)
        .preferredColorScheme(.dark)
}
