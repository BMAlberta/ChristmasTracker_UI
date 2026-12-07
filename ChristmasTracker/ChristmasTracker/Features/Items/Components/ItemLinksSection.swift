//
//  ItemLinksSection.swift
//  ChristmasTracker
//
//  IMG1-P3, FRM1-5 (spec 04 section 7.3): the link rows of the item form card, shared by Add and Edit: the LINK
//  field, the one image status row (Looking, Found, None), "Find a picture" on Edit, and the disclosure "Use a
//  different image link" that reveals the image link field. It is the ONE place that triggers the link-preview
//  lookup: when focus leaves the link field and when it is submitted (never per keystroke). The image field reports
//  every text change to the model so a typed value is never overwritten. Errors arrive already timed by the form.
//  No URL is logged.
//

import SwiftUI

struct ItemLinksSection: View {
    @Binding var url: String
    @Binding var imageUrl: String
    @Binding var isImageLinkOpen: Bool
    let imageFill: ItemImageFillModel
    /// "item.add" or "item.edit".
    let idPrefix: String
    let urlError: String?
    let imageUrlError: String?
    let focus: FocusState<ItemFormField?>.Binding
    let onEdited: (ItemFormField) -> Void

    @Environment(\.linkPreviewService) private var linkPreviewService

    private var linkTextBinding: Binding<String> {
        Binding(get: { url }, set: { url = $0; onEdited(.url) })
    }

    private var imageTextBinding: Binding<String> {
        Binding(
            get: { imageUrl },
            set: { newValue in
                imageUrl = newValue
                imageFill.imageTextChanged(to: newValue)
                onEdited(.imageUrl)
            }
        )
    }

    private var trimmedImageUrl: String {
        imageUrl.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        FormFieldRow(label: "Link (optional)", errorMessage: urlError, isFocused: focus.wrappedValue == .url) {
            TextField("URL (optional)", text: linkTextBinding)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .keyboardType(.URL)
                .submitLabel(.done)
                .focused(focus, equals: .url)
                .onSubmit {
                    startLookup()
                    focus.wrappedValue = nil
                }
                .accessibilityLabel("Link")
                .accessibilityValue(ItemFormFieldValue.make(url, error: urlError))
                .accessibilityIdentifier(idPrefix + ".urlField")
        }
        .onChange(of: focus.wrappedValue) { old, new in
            if old == .url && new != .url { startLookup() }
        }
        FormRowSeparator()
        ItemImageStatusRow(
            state: imageFill.state.statusRow(url: url, imageUrl: imageUrl),
            thumbnailLink: trimmedImageUrl.isEmpty ? nil : trimmedImageUrl
        )
        // Edit only (the state returns false on Add); see ItemAddImageButton.
        if imageFill.state.addImageVisible(url: url, imageUrl: imageUrl) {
            ItemAddImageButton(url: $url, imageUrl: $imageUrl, imageFill: imageFill)
        }
        FormRowSeparator()
        imageLinkToggle
        if isImageLinkOpen {
            FormRowSeparator()
            FormFieldRow(
                label: "Image link (optional)", errorMessage: imageUrlError, isFocused: focus.wrappedValue == .imageUrl
            ) {
                TextField("Image URL (optional)", text: imageTextBinding)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .keyboardType(.URL)
                    .submitLabel(.done)
                    .focused(focus, equals: .imageUrl)
                    .onSubmit { focus.wrappedValue = nil }
                    .accessibilityLabel("Image link")
                    .accessibilityValue(ItemFormFieldValue.make(imageUrl, error: imageUrlError))
                    .accessibilityIdentifier(idPrefix + ".imageUrlField")
            }
        }
    }

    private var imageLinkToggle: some View {
        Button {
            isImageLinkOpen.toggle()
        } label: {
            Text(isImageLinkOpen ? "Hide image link" : "Use a different image link")
                .appText(.button)
                .foregroundStyle(Color.primaryColor)
                .frame(maxWidth: .infinity, minHeight: AppSize.minTarget, alignment: .leading)
                .padding(.horizontal, AppSpacing.lg)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("item.imageLinkToggle")
    }

    private func startLookup() {
        let applyBinding = $imageUrl
        let urlBinding = $url
        imageFill.urlEditingFinished(
            url: url,
            imageUrl: imageUrl,
            service: linkPreviewService,
            current: { (url: urlBinding.wrappedValue, imageUrl: applyBinding.wrappedValue) },
            apply: { applyBinding.wrappedValue = $0 }
        )
    }
}
