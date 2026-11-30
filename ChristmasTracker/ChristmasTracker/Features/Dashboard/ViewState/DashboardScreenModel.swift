//
//  DashboardScreenModel.swift
//  ChristmasTracker
//
//  DSH1-S4: the logic of the dashboard screen. The view renders `state` and sends two events: `start()`
//  (once, when the screen appears) and `refresh()` (pull to refresh and the banner's Retry).
//
//  One launch makes exactly one lists fetch and one stats fetch. A failed lists load or a failed stats
//  load is ONE failed load: with nothing shown it is the full error, with saved data it is the stale
//  banner. The banner clears only when a refresh succeeds. After sign-out the model drops late results
//  (the services' session generations are compared before anything is published). Nothing is logged.
//

import Foundation
import Observation

@MainActor
@Observable
final class DashboardScreenModel {

    // MARK: - Strings

    static let updatedJustNow = "Updated just now"

    // MARK: - Dependencies

    private let listService: ListService
    private let statsService: StatsService
    private let authentication: AuthenticationService
    private let dateProvider: any DateProviding
    private let hueAssigner: any PersonHueAssigning
    private let currencyCode: String
    private let locale: Locale
    private let viewModeStore: any DashboardViewModeStoring

    // MARK: - State

    private(set) var state: DashboardScreenState

    /// The list view setting (spec 5): read from the store when the model is built, changed only by
    /// `setViewMode(_:)`. It is a device preference: a load, a refresh and sign-out never touch it.
    private(set) var viewMode: DashboardViewMode

    /// True while a start or refresh runs; a second call while one runs does nothing.
    private var isLoading = false

    /// The session generations of the services when the data on screen was built.
    private var shownSessions: (lists: Int, stats: Int)?

    // MARK: - Initialization

    init(
        listService: ListService,
        statsService: StatsService,
        authentication: AuthenticationService,
        dateProvider: any DateProviding,
        hueAssigner: any PersonHueAssigning,
        currencyCode: String,
        locale: Locale,
        viewModeStore: any DashboardViewModeStoring
    ) {
        self.listService = listService
        self.statsService = statsService
        self.authentication = authentication
        self.dateProvider = dateProvider
        self.hueAssigner = hueAssigner
        self.currencyCode = currencyCode
        self.locale = locale
        self.viewModeStore = viewModeStore
        self.viewMode = viewModeStore.mode
        self.state = .loading(
            DashboardHeaderState(
                greeting: DashboardSentence.greeting(firstName: authentication.currentUser?.firstName),
                pill: CountdownPillState.make(now: dateProvider.now, calendar: dateProvider.calendar),
                sentence: nil,
                cells: nil
            )
        )
    }

    // MARK: - Events

    /// The first appearance. Loads cache-first; does nothing once the screen shows data, and nothing
    /// while a load is already running.
    func start() async {
        switch state {
        case .content, .empty:
            return
        case .loading, .error:
            await load(forced: false)
        }
    }

    /// Pull to refresh and Retry: always fetches.
    func refresh() async {
        await load(forced: true)
    }

    /// The lists or the stats changed in the services without a load of this screen (a list was created,
    /// renamed or archived on another screen): rebuild what is shown from them. No fetch. Does nothing
    /// before the first result, while a load runs, or when the session changed since the last result.
    func servicesDidChange() {
        guard !isLoading, let shown = shownSessions,
              shown.lists == listService.sessionGeneration, shown.stats == statsService.sessionGeneration
        else { return }
        let banner: StaleBannerState?
        let note: String?
        switch state {
        case .content(let screen):
            banner = screen.banner
            note = screen.updatedNote
        case .empty:
            banner = nil
            note = nil
        case .loading, .error:
            return
        }
        let year = currentYear
        show(
            lists: listService.lists, stats: statsService.stats(for: year), year: year,
            banner: banner, updatedNote: note
        )
    }

    /// The list view switch: changes the mode and writes it through the store. No fetch, no content change.
    func setViewMode(_ mode: DashboardViewMode) {
        guard mode != viewMode else { return }
        viewMode = mode
        viewModeStore.set(mode)
    }

    /// The hue of a person, from the injected assigner.
    func hue(forPersonID personID: String) -> PersonHue {
        hueAssigner.hue(forPersonID: personID)
    }

    // MARK: - Loading

    private func load(forced: Bool) async {
        guard !isLoading else { return }
        isLoading = true
        defer { isLoading = false }

        let listsSession = listService.sessionGeneration
        let statsSession = statsService.sessionGeneration
        let year = currentYear

        let saved = savedContent
        if let saved {
            state = .content(saved.withUpdatedNote(nil))
        } else if case .error = state {
            // A retry of a failed first load shows the skeleton again.
            state = .loading(makeHeader(lists: [], stats: nil, loading: true))
        }
        statsService.clearLoadFailure()

        async let listsFailure = fetchLists(forced: forced)
        async let statsDone: Void = fetchStats(year: year, forced: forced)
        let listsError = await listsFailure
        await statsDone

        // Signed out while the fetches ran, or the screen's task was cancelled (the cancelled fetches say
        // nothing about the lists): show nothing new.
        guard !Task.isCancelled,
              listsSession == listService.sessionGeneration, statsSession == statsService.sessionGeneration
        else { return }

        if let listsError {
            fail(message: listsError.userMessage, saved: saved)
        } else if let statsError = statsService.failure(forYear: year) {
            fail(message: statsError.userMessage, saved: saved)
        } else {
            show(
                lists: listService.lists, stats: statsService.stats(for: year), year: year,
                updatedNote: saved?.banner != nil ? Self.updatedJustNow : nil
            )
        }
    }

    private func fetchLists(forced: Bool) async -> ListError? {
        if forced { return await listService.refreshLists(reason: .pull) }
        return await listService.loadLists(reason: .appear)
    }

    private func fetchStats(year: Int, forced: Bool) async {
        if forced {
            await statsService.refresh(year: year, reason: .pull)
        } else {
            await statsService.load(year: year, reason: .appear)
        }
    }

    // MARK: - Results

    /// The data on screen, when there is some to keep.
    private var savedContent: DashboardScreenContent? {
        if case .content(let screen) = state { return screen }
        return nil
    }

    private func fail(message: String, saved: DashboardScreenContent?) {
        if let saved {
            state = .content(saved.withBanner(
                StaleBannerState(text: LoadFailurePolicy.staleDataText, actionTitle: InlineErrorBannerAction.retry.title)
            ))
        } else {
            state = .error(DashboardErrorPresentation(message: message))
        }
    }

    private func show(
        lists: [GiftList], stats: StatsYear?, year: Int, banner: StaleBannerState? = nil, updatedNote: String? = nil
    ) {
        shownSessions = (listService.sessionGeneration, statsService.sessionGeneration)
        let header = makeHeader(lists: lists, stats: stats)
        if lists.isEmpty {
            state = .empty(header)
            return
        }
        let content = DashboardContent.make(
            lists: lists, stats: stats, statsYear: year, currencyCode: currencyCode, locale: locale
        )
        assignHues(for: content)
        state = .content(DashboardScreenContent(
            header: header, content: content, banner: banner, updatedNote: updatedNote
        ))
    }

    /// The current year of the injected clock: the year of the stats and of the current-year rule.
    private var currentYear: Int {
        dateProvider.calendar.component(.year, from: dateProvider.now)
    }

    /// The header of the loaded states, or (`loading`) the header of the skeleton: no sentence, no cells.
    private func makeHeader(lists: [GiftList], stats: StatsYear?, loading: Bool = false) -> DashboardHeaderState {
        DashboardHeaderState(
            greeting: DashboardSentence.greeting(firstName: authentication.currentUser?.firstName),
            pill: CountdownPillState.make(now: dateProvider.now, calendar: dateProvider.calendar),
            sentence: loading ? nil : DashboardSentence.make(
                lists: lists, stats: stats, currencyCode: currencyCode, locale: locale
            ),
            cells: loading ? nil : DashboardStatCells.make(stats: stats, currencyCode: currencyCode, locale: locale)
        )
    }

    /// Persons are met in section order (shopping, done, following); your own list has no person hue.
    private func assignHues(for content: DashboardContent) {
        for section in content.sections where section.kind != .own {
            for entry in section.entries {
                _ = hueAssigner.hue(forPersonID: entry.personID)
            }
        }
    }
}

private extension DashboardScreenContent {
    func withUpdatedNote(_ note: String?) -> DashboardScreenContent {
        DashboardScreenContent(header: header, content: content, banner: banner, updatedNote: note)
    }

    func withBanner(_ banner: StaleBannerState) -> DashboardScreenContent {
        DashboardScreenContent(header: header, content: content, banner: banner, updatedNote: nil)
    }
}
