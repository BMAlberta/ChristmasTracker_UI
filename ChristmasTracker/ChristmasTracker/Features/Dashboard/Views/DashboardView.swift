//
//  DashboardView.swift
//  ChristmasTracker
//
//  Created by Brian Alberta on 2/3/26.
//
//  DSH1-S4 / spec 01: the dashboard (Lists tab). DashboardView builds its screen model once from the
//  environment services; DashboardScreenView renders the model's state and sends two events: `start()`
//  once when it appears, and `refresh()` (pull to refresh and the banner's Retry). The list view setting
//  (Detailed, Compact, Rows) lives in the model; its switch is in the SHOPPING FOR header, so a user with
//  no such section has no switch. There is no search, filter or swipe action: archiving a list is done
//  from List detail.
//

import SwiftUI

struct DashboardView: View {
    @Environment(\.listService) private var listService
    @Environment(\.statsService) private var statsService
    @Environment(\.authenticationService) private var authentication
    @Environment(\.dateProvider) private var dateProvider
    @Environment(\.personHueAssigner) private var hueAssigner
    @Environment(\.viewModeStore) private var viewModeStore

    // The environment is not readable in init, so the model is built once, in `.task`, never in `body`.
    @State private var model: DashboardScreenModel?
    @State private var selectedListId: String?
    @State private var showCreateSheet = false
    @State private var showArchived = false

    var body: some View {
        NavigationStack {
            Group {
                if let model {
                    DashboardScreenView(
                        model: model,
                        onOpenList: { selectedListId = $0 },
                        onCreate: { showCreateSheet = true },
                        onOpenArchived: { showArchived = true }
                    )
                } else {
                    Color.clear
                        .accessibilityIdentifier("dashboard.root")
                        .task { buildModelOnce() }
                }
            }
            .background(Color.backgroundPrimaryColor)
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(item: $selectedListId) { listId in
                ListDetailView(listId: listId)
            }
            .navigationDestination(isPresented: $showArchived) {
                ArchivedListsView()
            }
            .sheet(isPresented: $showCreateSheet) {
                // FRM1-3: "Open the existing list" closes the form and opens that list.
                CreateListView(onOpenExistingList: { selectedListId = $0 })
            }
        }
    }

    private func buildModelOnce() {
        guard model == nil else { return }
        model = DashboardScreenModel(
            listService: listService,
            statsService: statsService,
            authentication: authentication,
            dateProvider: dateProvider,
            hueAssigner: hueAssigner,
            currencyCode: DashboardDefaults.currencyCode,
            locale: .current,
            viewModeStore: viewModeStore
        )
    }
}

// MARK: - Screen

private struct DashboardScreenView: View {
    let model: DashboardScreenModel
    let onOpenList: (String) -> Void
    let onCreate: () -> Void
    let onOpenArchived: () -> Void

    @Environment(\.listService) private var listService
    @Environment(\.statsService) private var statsService
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Group {
            if case .error(let presentation) = model.state {
                // The full error scrolls on its own and sits at the optical centre; no nested scroll.
                errorBody(presentation)
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        stateContent
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("dashboard.root")
        .refreshable { await model.refresh() }
        .task { await model.start() }
        .onChange(of: listService.lists) { model.servicesDidChange() }
        .onChange(of: statsService.statsByYear) { model.servicesDidChange() }
    }

    // MARK: States

    @ViewBuilder
    private var stateContent: some View {
        switch model.state {
        case .loading(let header):
            DashboardHeaderView(header: header, onCreate: onCreate)
            DashboardCardSkeletons()
        case .content(let screen):
            DashboardHeaderView(header: screen.header, onCreate: onCreate)
            contentBody(screen)
        case .empty(let header):
            DashboardHeaderView(header: header, onCreate: onCreate)
            emptyBody
        case .error(let presentation):
            errorBody(presentation)
        }
    }

    private func contentBody(_ screen: DashboardScreenContent) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            if let banner = screen.banner {
                InlineErrorBanner(
                    state: DashboardLoadState.staleState(banner),
                    onRetry: { Task { await model.refresh() } },
                    messageIdentifier: "dashboard.bannerStale",
                    retryIdentifier: "dashboard.bannerRetry"
                )
            }
            if let note = screen.updatedNote {
                Text(note)
                    .appText(.secondary)
                    .foregroundStyle(Color.textMutedColor)
                    .accessibilityIdentifier("dashboard.updatedNote")
            }
            ForEach(screen.content.sections) { section in
                sectionView(section)
            }
            if screen.content.archivedCount > 0 {
                archivedLink(count: screen.content.archivedCount)
                    .padding(.top, AppSpacing.sectionTop)
            }
        }
        .padding(.horizontal, AppSpacing.lg)
        .padding(.top, AppSpacing.lg)
        .padding(.bottom, AppSpacing.xl)
    }

    private func sectionView(_ section: DashboardSection) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            sectionHeader(section.kind)
            if model.viewMode == .rows {
                DashboardGroupedRows(items: section.entries) { entry in
                    entryView(entry, in: section.kind)
                }
            } else {
                ForEach(section.entries) { entry in
                    entryView(entry, in: section.kind)
                }
            }
        }
    }

    private func entryView(_ entry: DashboardEntry, in kind: DashboardSectionKind) -> some View {
        DashboardCardView(
            entry: entry,
            hue: kind == .own ? nil : model.hue(forPersonID: entry.personID),
            currencyCode: DashboardDefaults.currencyCode,
            locale: .current,
            onOpen: { onOpenList(entry.id) },
            density: model.viewMode
        )
    }

    /// The section label; the SHOPPING FOR header also carries the list view switch (spec 5).
    private func sectionHeader(_ kind: DashboardSectionKind) -> some View {
        let label = Text(kind.title)
            .appText(.sectionLabel)
            .foregroundStyle(Color.textMutedColor)
            .accessibilityAddTraits(.isHeader)
            .accessibilityIdentifier(kind.accessibilityIdentifier)
            .frame(maxWidth: .infinity, alignment: .leading)
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: AppSpacing.sm))
            : AnyLayout(HStackLayout(alignment: .center, spacing: AppSpacing.md))
        return layout {
            label
            if kind == .shopping {
                DashboardViewSwitch(selection: model.viewMode, onSelect: { model.setViewMode($0) })
            }
        }
        .padding(.top, AppSpacing.sectionTop)
    }

    private func archivedLink(count: Int) -> some View {
        Button(action: onOpenArchived) {
            HStack(spacing: AppSpacing.md) {
                Text("Archived lists (\(count))")
                    .appText(.rowTitle)
                    .foregroundStyle(Color.textPrimaryColor)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: AppIcons.chevron)
                    .appText(.pillTag)
                    .foregroundStyle(Color.textMutedColor)
            }
            .frame(minHeight: AppSize.minRowHeight)
            .appCard()
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Archived lists (\(count))")
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("dashboard.archived")
    }

    private var emptyBody: some View {
        Button("Create a list", action: onCreate)
            .buttonStyle(PrimaryButtonStyle())
            .frame(maxWidth: .infinity)
            .padding(AppSpacing.lg)
            .padding(.top, AppSpacing.lg)
            .accessibilityIdentifier("dashboard.emptyCreate")
    }

    private func errorBody(_ presentation: DashboardErrorPresentation) -> some View {
        FullErrorStateView(
            state: DashboardLoadState.fullErrorState(message: presentation.message),
            onRetry: { Task { await model.refresh() } },
            messageIdentifier: "dashboard.error"
        )
    }
}

// MARK: - Loading cards

/// Two skeleton cards in the shape of a Detailed card. Decorative: the header's skeleton says "loading".
private struct DashboardCardSkeletons: View {
    var body: some View {
        VStack(spacing: AppSpacing.md) {
            ForEach(0..<2, id: \.self) { _ in
                VStack(alignment: .leading, spacing: AppSpacing.md) {
                    HStack(spacing: AppSpacing.md) {
                        SkeletonView(width: AppSize.avatar, height: AppSize.avatar, cornerRadius: AppRadius.avatar)
                        VStack(alignment: .leading, spacing: AppSpacing.xs) {
                            SkeletonView(height: AppSpacing.lg, cornerRadius: AppRadius.pill)
                            SkeletonView(height: AppSpacing.md, cornerRadius: AppRadius.pill)
                        }
                    }
                    SkeletonView(height: AppSpacing.xxxl, cornerRadius: AppRadius.cell)
                    SkeletonView(height: AppSpacing.sm, cornerRadius: AppRadius.pill)
                }
                .appCard()
            }
        }
        .padding(.horizontal, AppSpacing.lg)
        .padding(.top, AppSpacing.xl)
        .accessibilityHidden(true)
    }
}

// MARK: - Section words

private extension DashboardSectionKind {
    var title: String {
        switch self {
        case .shopping: return "Shopping for"
        case .done: return "Nothing left to buy"
        case .own: return "Your list"
        case .following: return "Following"
        }
    }

    var accessibilityIdentifier: String {
        switch self {
        case .shopping: return "dashboard.sectionShopping"
        case .done: return "dashboard.sectionDone"
        case .own: return "dashboard.sectionOwn"
        case .following: return "dashboard.sectionFollowing"
        }
    }
}

#Preview("With Lists") {
    DashboardView()
        .environment(\.listService, ListService(
            repository: MockListRepository(),
            dataStore: ListDataStore()
        ))
}

#Preview("Empty") {
    DashboardView()
        .environment(\.listService, ListService(
            repository: MockListRepository(withMockData: false),
            dataStore: ListDataStore()
        ))
}
