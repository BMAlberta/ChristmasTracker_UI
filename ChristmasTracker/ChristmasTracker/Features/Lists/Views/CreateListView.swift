//
//  CreateListView.swift
//  ChristmasTracker
//
//  Created by Brian Alberta on 2/13/26.
//
//  FRM1-3 (spec 04 section 3): a full-height sheet on the shared form anatomy. Green header with the close circle,
//  WHO IT'S FOR radio rows, the YEAR card with two circle buttons, DETAILS (name, theme), WHO CAN SEE IT (Private
//  or Public), and the action bar. Nobody else is added on this form.
//

import SwiftUI

/// Creates a list for yourself or for one of your children.
struct CreateListView: View {

    /// Called with the id of the list that already exists (409 `LIST_ALREADY_EXISTS`); the host opens it.
    var onOpenExistingList: ((String) -> Void)?

    @Environment(\.authenticationService) private var authenticationService
    @Environment(\.dateProvider) private var dateProvider

    var body: some View {
        CreateListForm(
            currentUserId: authenticationService.currentUser?.id ?? "",
            year: dateProvider.calendar.component(.year, from: dateProvider.now),
            onOpenExistingList: onOpenExistingList
        )
    }
}

private struct CreateListForm: View {

    let onOpenExistingList: ((String) -> Void)?

    @Environment(\.listService) private var listService
    @Environment(\.childService) private var childService
    @Environment(\.personHueAssigner) private var hueAssigner
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.dismiss) private var dismiss

    private let currentUserId: String

    @State private var form: CreateListFormState
    @State private var prefill: CreateListNamePrefill
    @State private var timing = FormErrorTiming<CreateListField>()
    @FocusState private var focus: CreateListField?

    @State private var isCreating = false
    @State private var banner: InlineErrorBannerState?
    @State private var bannerError: ListError?
    @State private var isAskingDiscard = false
    @State private var dismissedLoads = DismissedLoads()

    init(currentUserId: String, year: Int, onOpenExistingList: ((String) -> Void)?) {
        self.currentUserId = currentUserId
        self.onOpenExistingList = onOpenExistingList
        let prefill = CreateListNamePrefill(recipientFirstName: nil, year: year)
        _prefill = State(initialValue: prefill)
        _form = State(initialValue: CreateListFormState(recipientId: currentUserId, name: prefill.name, year: year))
    }

    private var recipientOptions: CreateListRecipientOptions {
        CreateListRecipientOptions(currentUserId: currentUserId, children: childService.children, phase: childService.phase)
    }

    private var selectedOption: RecipientOption? {
        let options = recipientOptions
        let id = options.resolvedSelection(current: form.recipientId)
        return options.options.first { $0.id == id }
    }

    /// A failed children load: the picker offers no children then, so there is nothing saved to show.
    private var childrenLoad: ScreenLoadPresentation {
        ChildrenLoadState.make(phase: childService.phase, hasChildren: false, dismissed: dismissedLoads)
    }

    var body: some View {
        NavigationStack {
            FormScreen(actionBar: actionBar, header: header) {
                if let banner {
                    InlineErrorBanner(
                        state: banner,
                        onDismiss: { self.banner = nil; bannerError = nil },
                        onRetry: { Task { await submit() } },
                        onOpenExistingList: openExistingList,
                        messageIdentifier: "createList.banner",
                        retryIdentifier: "createList.bannerRetry"
                    )
                }
                FormGroupLabel(title: "Who it's for", iconName: AppIcons.viewer)
                recipientCard
                FormGroupLabel(title: "Year", iconName: AppIcons.clock)
                yearCard
                FormGroupLabel(title: "Details", iconName: AppIcons.edit)
                detailsCard
                FormGroupLabel(title: "Who can see it", iconName: ListVisibility.private.icon)
                visibilityCard
            }
            .toolbar(.hidden, for: .navigationBar)
            .keyboardDoneToolbar { focus = nil }
            .task { await childService.loadChildren() }
            .onDisappear {
                banner = nil
                dismissedLoads.reset()
                childService.clearLoadFailure()
            }
            .onChange(of: recipientOptions) { _, options in
                let resolved = options.resolvedSelection(current: form.recipientId)
                if resolved != form.recipientId { select(options.options.first { $0.id == resolved }) }
            }
            .onChange(of: focus) { old, new in
                if let old { timing.blur(old) }
                if let new { timing.focus(new) }
            }
            .formDiscardGuard(isDirty: form.isDirty, isSaving: isCreating, isAsking: $isAskingDiscard) { dismiss() }
        }
    }

    // MARK: Header

    private var actionBar: FormActionBar {
        FormActionBar(
            state: form.actionBar, isBusy: isCreating, identifier: "createList.createButton",
            onSubmit: { Task { await submit() } }, onRevealErrors: revealErrors
        )
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            FormCloseCircle(identifier: "createList.cancelButton") {
                FormDiscardRule.request(isDirty: form.isDirty, isSaving: isCreating, isAsking: $isAskingDiscard) {
                    dismiss()
                }
            }
            let layout = ListDetailHeaderLayout.stacksAvatar(dynamicTypeSize: dynamicTypeSize)
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: AppSpacing.sm))
                : AnyLayout(HStackLayout(alignment: .center, spacing: AppSpacing.md))
            layout {
                if let option = selectedOption {
                    AvatarTile(
                        state: tile(for: option), maxSize: AppSize.headerAvatarMax,
                        iconName: option.isSelf ? AppIcons.gift : nil
                    )
                }
                Text("New list")
                    .appText(.screenTitle)
                    .foregroundStyle(HeaderGradientSpec.textColor)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
            }
            Rectangle()
                .fill(HeaderGradientSpec.motifColor)
                .frame(height: AppCardStyle.borderWidth)
                .accessibilityHidden(true)
            HeaderSentenceView(
                headline: "Who's it for?", supporting: "One list per person each year.",
                displayHeadline: "Who's it for?", displaySupporting: "One list per person each year.",
                iconName: AppIcons.viewRows, chip: nil, identifier: "createList.sentence"
            )
        }
        .padding(.horizontal, AppSpacing.lg)
        .padding(.top, AppSpacing.sm)
        .padding(.bottom, AppSpacing.xl)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background { HeaderBackground() }
    }

    private func tile(for option: RecipientOption) -> AvatarTileState {
        AvatarTileState(
            name: option.title, style: option.isSelf ? .own : .person(hueAssigner.hue(forPersonID: option.id))
        )
    }

    // MARK: Cards

    private var recipientCard: some View {
        let options = recipientOptions
        let selectedId = options.resolvedSelection(current: form.recipientId)
        return FormCard {
            ForEach(Array(options.options.enumerated()), id: \.element.id) { index, option in
                if index > 0 { FormRowSeparator() }
                FormRadioRow(
                    title: option.title, subtitle: option.subtitle, isSelected: option.id == selectedId,
                    action: { select(option) },
                    leading: { AvatarTile(state: tile(for: option), iconName: option.isSelf ? AppIcons.gift : nil) }
                )
                .accessibilityIdentifier(AccessibilityID.make("createList.recipient", id: option.id))
            }
            if options.showsLoading {
                ProgressView()
                    .frame(maxWidth: .infinity, minHeight: FormMetrics.fieldRowMinHeight)
                    .accessibilityLabel("Loading your children")
            }
            if let childrenFailure = childrenLoad.fullError {
                FullErrorStateView(
                    state: FullErrorState(what: "your children", banner: childrenFailure),
                    onRetry: {
                        dismissedLoads.reset()
                        Task { await childService.loadChildren() }
                    }
                )
            }
            if options.showsEmptyHint {
                FormRowSeparator()
                Text("Children you add in your profile can be chosen here.")
                    .appText(.secondary)
                    .foregroundStyle(Color.textMutedColor)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(AppSpacing.lg)
            }
        }
        .formRadioGroup(label: "Who it's for")
    }

    private var yearCard: some View {
        let year = form.year
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: AppSpacing.md))
            : AnyLayout(HStackLayout(spacing: AppSpacing.md))
        return FormCard {
            layout {
                VStack(alignment: .leading, spacing: AppSpacing.xs) {
                    Text(CreateListYear.title(for: year))
                        .appText(.rowTitle)
                        .foregroundStyle(Color.textPrimaryColor)
                    Text("One list per person each year")
                        .appText(.secondary)
                        .foregroundStyle(Color.textMutedColor)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                HStack(spacing: AppSpacing.md) {
                    CircleIconButton(
                        iconName: AppIcons.minus, label: "Previous year, currently \(year)"
                    ) { stepYear(to: CreateListYear.previous(from: year)) }
                        .disabled(!CreateListYear.canStepPrevious(from: year))
                        .accessibilityIdentifier("createList.year.previous")
                    CircleIconButton(
                        iconName: AppIcons.plus, label: "Next year, currently \(year)"
                    ) { stepYear(to: CreateListYear.next(from: year)) }
                        .disabled(!CreateListYear.canStepNext(from: year))
                        .accessibilityIdentifier("createList.year.next")
                }
            }
            .padding(AppSpacing.lg)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var detailsCard: some View {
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
                    .accessibilityIdentifier("createList.nameField")
            }
            FormRowSeparator()
            FormFieldRow(label: "Theme (optional)", errorMessage: themeError, isFocused: focus == .theme) {
                TextField("e.g., Star Wars, Princess", text: themeBinding)
                    .focused($focus, equals: .theme)
                    .submitLabel(.done)
                    .onSubmit { focus = nil }
                    .accessibilityLabel("Theme")
                    .accessibilityValue(fieldValue(form.theme, error: themeError))
                    .accessibilityIdentifier("createList.themeField")
            }
        }
    }

    private var visibilityCard: some View {
        FormCard {
            ForEach(Array(ListFormValidation.selectableVisibilities.enumerated()), id: \.element) { index, option in
                if index > 0 { FormRowSeparator() }
                FormRadioRow(
                    title: option.title, subtitle: option.formSummary, isSelected: form.visibility == option,
                    action: { form.visibility = option },
                    leading: { AvatarTile(state: AvatarTileState(name: option.title, style: .own), iconName: option.icon) }
                )
                .accessibilityIdentifier(visibilityIdentifier(option))
            }
        }
        .formRadioGroup(label: "Who can see it")
        .accessibilityIdentifier("createList.visibilityPicker")
    }

    private func visibilityIdentifier(_ option: ListVisibility) -> String {
        option == .public ? "createList.visibility.public" : "createList.visibility.private"
    }

    /// The field's accessibility value is its text, then the error when one shows (spec 04 section 8).
    private func fieldValue(_ text: String, error: String?) -> String {
        guard let error else { return text }
        return text.isEmpty ? error : "\(text). \(error)"
    }

    // MARK: Bindings and events

    private var nameBinding: Binding<String> {
        Binding(
            get: { form.name },
            set: { newValue in
                let clipped = String(newValue.prefix(CreateListFormState.nameInputLimit))
                form.name = clipped
                prefill.edited(to: clipped)
                timing.edited(.name)
            }
        )
    }

    private var themeBinding: Binding<String> {
        Binding(
            get: { form.theme },
            set: { newValue in
                form.theme = String(newValue.prefix(CreateListFormState.themeInputLimit))
                timing.edited(.theme)
            }
        )
    }

    private func select(_ option: RecipientOption?) {
        guard let option else { return }
        form.recipientId = option.id
        prefill.recipientChanged(firstName: option.firstName)
        form.name = prefill.name
    }

    private func stepYear(to year: Int) {
        form.year = year
        prefill.yearChanged(year)
        form.name = prefill.name
    }

    /// A tap on the dimmed button: every error at once, focus on the first one.
    private func revealErrors() {
        timing.revealAll()
        focus = timing.firstFieldToFocus(inOrder: CreateListField.allCases) { form.error(for: $0) != nil }
    }

    private func openExistingList() {
        guard let error = bannerError, let id = CreateListBanner.existingListId(in: error) else { return }
        onOpenExistingList?(id)
        dismiss()
    }

    // MARK: Create

    private func submit() async {
        guard !isCreating, !currentUserId.isEmpty, form.firstFieldWithError == nil else { return }
        isCreating = true
        banner = nil
        bannerError = nil
        focus = nil
        defer { isCreating = false }

        do {
            try await listService.createList(form.makeInput())
            dismiss()
        } catch is CancellationError {
            return
        } catch {
            let listError = (error as? ListError) ?? .server
            bannerError = listError
            banner = CreateListBanner.state(
                for: listError, recipientName: selectedOption?.firstName ?? "You", year: form.year
            )
            if CreateListBanner.refreshesChildren(after: listError) {
                await childService.loadChildren()
            }
        }
    }
}

#Preview {
    CreateListView()
        .environment(\.listService, ListService(
            repository: MockListRepository(),
            dataStore: ListDataStore()
        ))
}
