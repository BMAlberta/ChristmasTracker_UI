//
//  EditListView+Sections.swift
//  ChristmasTracker
//
//  FRM1-4: the sections of the Edit list form (header, FIXED AFTER CREATION, DETAILS, WHO CAN SEE IT, the CO-OWNER
//  card rows) and the field bindings. Split out of EditListView.swift; no behaviour of its own.
//

import SwiftUI

extension EditListView {

    var header: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            FormCloseCircle(identifier: "editList.cancelButton") {
                FormDiscardRule.request(isDirty: form.isDirty, isSaving: isBusy, isAsking: $isAskingDiscard) {
                    dismiss()
                }
            }
            let layout = ListDetailHeaderLayout.stacksAvatar(dynamicTypeSize: dynamicTypeSize)
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: AppSpacing.sm))
                : AnyLayout(HStackLayout(alignment: .center, spacing: AppSpacing.md))
            layout {
                AvatarTile(state: recipientTile, maxSize: AppSize.headerAvatarMax)
                VStack(alignment: .leading, spacing: AppSpacing.xs) {
                    Text("Edit list")
                        .appText(.screenTitle)
                        .foregroundStyle(HeaderGradientSpec.textColor)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                    Text(verbatim: "\(form.recipientName)'s \(String(form.year)) list")
                        .appText(.sentence)
                        .foregroundStyle(HeaderGradientSpec.textColor)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("editList.subtitle")
                }
            }
            Rectangle()
                .fill(HeaderGradientSpec.motifColor)
                .frame(height: AppCardStyle.borderWidth)
                .accessibilityHidden(true)
            HeaderSentenceView(
                headline: "Changes show for everyone", supporting: "You can't change who it's for or the year.",
                displayHeadline: "Changes show for everyone",
                displaySupporting: "You can't change who it's for or the year.",
                iconName: AppIcons.edit, chip: nil, identifier: "editList.sentence"
            )
        }
        .padding(.horizontal, AppSpacing.lg)
        .padding(.top, AppSpacing.sm)
        .padding(.bottom, AppSpacing.xl)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background { HeaderBackground() }
    }
    var recipientTile: AvatarTileState {
        let isSelf = form.recipientId == authenticationService.currentUser?.id
        return AvatarTileState(
            name: form.recipientName, style: isSelf ? .own : .person(hueAssigner.hue(forPersonID: form.recipientId))
        )
    }
    var fixedCard: some View {
        FormCard {
            fixedRow(
                tile: AvatarTile(state: recipientTile), title: form.recipientName, caption: "Who it's for",
                identifier: "editList.fixed.recipient"
            )
            FormRowSeparator()
            fixedRow(
                tile: AvatarTile(
                    state: AvatarTileState(name: form.yearTitle, style: .own), iconName: AppIcons.clock
                ),
                title: form.yearTitle, caption: "Year", identifier: "editList.fixed.year"
            )
        }
    }
    func fixedRow(tile: AvatarTile, title: String, caption: String, identifier: String) -> some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: AppSpacing.sm))
            : AnyLayout(HStackLayout(alignment: .center, spacing: AppSpacing.md))
        return layout {
            tile
            VStack(alignment: .leading, spacing: AppSpacing.xs) {
                Text(title)
                    .appText(.rowTitle)
                    .foregroundStyle(Color.textPrimaryColor)
                Text(caption)
                    .appText(.secondary)
                    .foregroundStyle(Color.textMutedColor)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
            Image(systemName: AppIcons.lock)
                .appText(.secondary)
                .foregroundStyle(Color.textMutedColor)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, AppSpacing.lg)
        .padding(.vertical, AppSpacing.md)
        .frame(maxWidth: .infinity, minHeight: FormMetrics.fieldRowMinHeight, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(caption), \(title). Fixed after creation.")
        .accessibilityIdentifier(identifier)
    }
    var detailsCard: some View {
        let nameError = form.shownError(for: .name, timing: timing)
        let themeError = form.shownError(for: .theme, timing: timing)
        return FormCard {
            FormFieldRow(label: "Name", errorMessage: nameError, isFocused: focus == .name) {
                TextField("Name of the list", text: nameBinding)
                    .focused($focus, equals: .name)
                    .submitLabel(.next)
                    .onSubmit { focus = .theme }
                    .accessibilityLabel("Name")
                    .accessibilityValue(fieldValue(form.name, error: nameError))
                    .accessibilityIdentifier("editList.nameField")
            }
            FormRowSeparator()
            FormFieldRow(label: "Theme (optional)", errorMessage: themeError, isFocused: focus == .theme) {
                TextField("e.g., Star Wars, Princess", text: themeBinding)
                    .focused($focus, equals: .theme)
                    .submitLabel(.done)
                    .onSubmit { focus = nil }
                    .accessibilityLabel("Theme")
                    .accessibilityValue(fieldValue(form.theme, error: themeError))
                    .accessibilityIdentifier("editList.themeField")
            }
        }
    }
    var visibilityCard: some View {
        FormCard {
            ForEach(Array(form.visibilityRows.enumerated()), id: \.element) { index, option in
                if index > 0 { FormRowSeparator() }
                FormRadioRow(
                    title: option.title, subtitle: option.formSummary, isSelected: form.visibility == option,
                    action: { form.visibility = option },
                    leading: {
                        AvatarTile(state: AvatarTileState(name: option.title, style: .own), iconName: option.icon)
                    }
                )
                .accessibilityIdentifier(visibilityIdentifier(option))
            }
        }
        .formRadioGroup(label: "Who can see it")
        .accessibilityIdentifier("editList.visibilityPicker")
    }
    func visibilityIdentifier(_ option: ListVisibility) -> String {
        switch option {
        case .private: "editList.visibility.private"
        case .public: "editList.visibility.public"
        case .inviteOnly: "editList.visibility.inviteOnly"
        case .friendsOnly: "editList.visibility.friendsOnly"
        }
    }
    var coOwnerCardView: some View {
        let card = coOwnerCard
        return FormCard {
            if let name = card.coOwnerName {
                coOwnerRow(name: name, card: card)
            }
            if card.showsAddRow, !form.isCoOwnerEmailOpen {
                addRow
            }
            if form.isCoOwnerEmailOpen {
                if card.coOwnerName != nil { FormRowSeparator() }
                emailRow
                FormRowSeparator()
                cancelRow
            }
        }
    }
    func coOwnerRow(name: String, card: EditListCoOwnerCard) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            HStack(spacing: AppSpacing.md) {
                AvatarTile(state: AvatarTileState(
                    name: name, style: .person(hueAssigner.hue(forPersonID: resolvedDetail.coOwner?.id ?? name))
                ))
                VStack(alignment: .leading, spacing: AppSpacing.xs) {
                    Text(name)
                        .appText(.rowTitle)
                        .foregroundStyle(Color.textPrimaryColor)
                    Text("Co-owner")
                        .appText(.secondary)
                        .foregroundStyle(Color.textMutedColor)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(name), Co-owner")
            .accessibilityIdentifier("editList.coOwner.row")
            if card.showsChange || card.showsRemove {
                HStack(spacing: AppSpacing.sm) {
                    if card.showsChange { changeButton }
                    if card.showsRemove { removeButton(name: name) }
                }
            }
        }
        .padding(.horizontal, AppSpacing.lg)
        .padding(.vertical, AppSpacing.md)
        .frame(maxWidth: .infinity, minHeight: FormMetrics.fieldRowMinHeight, alignment: .leading)
    }
    var changeButton: some View {
        Button { openEmailField() } label: {
            Text("Change")
                .appText(.button)
                .foregroundStyle(Color.primaryColor)
                .padding(.horizontal, AppSpacing.sm)
                .frame(minHeight: AppSize.minTarget)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(isBusy)
        .accessibilityLabel("Change co-owner")
        .accessibilityIdentifier("editList.coOwner.change")
    }
    var addRow: some View {
        Button { openEmailField() } label: {
            HStack(spacing: AppSpacing.md) {
                Image(systemName: AppIcons.plus)
                    .appText(.button)
                    .foregroundStyle(Color.primaryColor)
                    .accessibilityHidden(true)
                Text("Add a co-owner")
                    .appText(.rowTitle)
                    .foregroundStyle(Color.primaryColor)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, AppSpacing.lg)
            .padding(.vertical, AppSpacing.md)
            .frame(maxWidth: .infinity, minHeight: FormMetrics.fieldRowMinHeight, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(isBusy)
        .accessibilityLabel("Add a co-owner")
        .accessibilityIdentifier("editList.coOwner.add")
    }
    var emailRow: some View {
        let error = emailNotFoundMessage ?? form.shownError(for: .coOwnerEmail, timing: timing)
        return FormFieldRow(label: "Co-owner email", errorMessage: error, isFocused: focus == .coOwnerEmail) {
            TextField("name@example.com", text: emailBinding)
                .keyboardType(.emailAddress)
                .textContentType(.emailAddress)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .focused($focus, equals: .coOwnerEmail)
                .submitLabel(.done)
                .onSubmit { focus = nil }
                .accessibilityLabel("Co-owner email")
                .accessibilityValue(fieldValue(form.coOwnerEmail, error: error))
                .accessibilityIdentifier("editList.coOwnerEmailField")
        }
    }
    var cancelRow: some View {
        Button {
            form.cancelCoOwnerEmail()
            emailNotFoundMessage = nil
            focus = nil
        } label: {
            Text("Cancel")
                .appText(.rowTitle)
                .foregroundStyle(Color.primaryColor)
                .padding(.horizontal, AppSpacing.lg)
                .padding(.vertical, AppSpacing.md)
                .frame(maxWidth: .infinity, minHeight: FormMetrics.fieldRowMinHeight, alignment: .leading)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(isSaving)
        .accessibilityIdentifier("editList.coOwner.cancel")
    }
    /// The field's accessibility value is its text, then the error when one shows (spec 04 section 8).
    func fieldValue(_ text: String, error: String?) -> String {
        guard let error else { return text }
        return text.isEmpty ? error : "\(text). \(error)"
    }
    var nameBinding: Binding<String> {
        Binding(
            get: { form.name },
            set: { newValue in
                form.name = String(newValue.prefix(CreateListFormState.nameInputLimit))
                timing.edited(.name)
            }
        )
    }
    var themeBinding: Binding<String> {
        Binding(
            get: { form.theme },
            set: { newValue in
                form.theme = String(newValue.prefix(CreateListFormState.themeInputLimit))
                timing.edited(.theme)
            }
        )
    }
    var emailBinding: Binding<String> {
        Binding(
            get: { form.coOwnerEmail },
            set: { newValue in
                form.coOwnerEmail = newValue
                emailNotFoundMessage = nil
                timing.edited(.coOwnerEmail)
            }
        )
    }
}
