//
//  ChristmasTrackerApp.swift
//  ChristmasTracker
//
//  Created by Brian Alberta on 2/3/26.
//

import SwiftUI
import TrackerAPI
@preconcurrency import UIKit

// MARK: - LockCoordinator

/// Manages per-scene LockWindowAdapter instances and responds to lock state changes.
/// MainActor by default (SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor).
private final class LockCoordinator: InactivityLockPresenting {
    private let lockController: InactivityLockController
    private let biometricAuthenticator: any BiometricAuthenticating
    private var adapters: [ObjectIdentifier: LockWindowAdapter] = [:]
    private var touchRecognizers: [ObjectIdentifier: InactivityTouchRecognizer] = [:]

    init(lockController: InactivityLockController,
         biometricAuthenticator: any BiometricAuthenticating) {
        self.lockController = lockController
        self.biometricAuthenticator = biometricAuthenticator
    }

    /// Attaches a passive touch recognizer to the main window of the given scene so
    /// that any user interaction resets the inactivity timer.
    func attachTouchRecognizer(to windowScene: UIWindowScene) {
        let key = ObjectIdentifier(windowScene)
        guard touchRecognizers[key] == nil else { return }
        guard let window = windowScene.windows.first(where: { $0.windowLevel == .normal }) else { return }
        let recognizer = InactivityTouchRecognizer(target: nil, action: nil)
        recognizer.activityHandler = { [weak lockController] in
            lockController?.recordActivity()
        }
        window.addGestureRecognizer(recognizer)
        touchRecognizers[key] = recognizer
    }

    func handleLockStateChange(_ state: InactivityLockController.LockState) {
        guard let windowScene = UIApplication.shared
            .connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .first(where: {
                $0.activationState == .foregroundActive
                    || $0.activationState == .foregroundInactive
            })
        else { return }

        let key = ObjectIdentifier(windowScene)
        switch state {
        case .locked:
            if adapters[key] == nil {
                let adapter = LockWindowAdapter(scene: windowScene)
                adapters[key] = adapter
                adapter.showLock(
                    controller: lockController,
                    biometricAuthenticator: biometricAuthenticator
                )
            }
        case .unlocked:
            if let adapter = adapters.removeValue(forKey: key) {
                adapter.hideLock()
            }
        }
    }

    // MARK: - InactivityLockPresenting

    func presentLock() {
        handleLockStateChange(.locked)
    }

    func dismissLock() {
        handleLockStateChange(.unlocked)
    }
}

// MARK: - AppDependencies

/// Dependency container for the composition root.
struct AppDependencies: Sendable {
    let authRepository: any AuthenticationRepository
    let listRepository: ListRepository
    let memberRepository: any MemberRepository
    let childRepository: any ChildRepository
    let itemRepository: ItemRepository
    let purchaseRecorder: any PurchaseRecording
    let purchaseManager: any PurchaseManaging
    let statsLoader: any StatsLoading
    let budgetManager: any BudgetManaging
    let purchaseHistoryLoader: any PurchaseHistoryLoading
    let appVersionRepository: any AppVersionChecking
    // Stored as the APIProtocol existential to avoid a linker dependency on
    // OpenAPIRuntime.UniversalClient (@_spi) in the app binary; the generated
    // Client struct is only constructed in TrackerAPI-linked callers.
    // nonisolated(unsafe): Sendable value written once at construction; safe to
    // read from any isolation context since AppDependencies is Sendable.
    nonisolated(unsafe) let trackerClient: (any APIProtocol)?

    /// Build mock dependencies (used in .mock mode and when generatedClient is unavailable).
    static func makeMock(
        versionState: MockVersionState? = nil,
        fixture: MockFixture = .standard,
        dateProvider: any DateProviding = LiveDateProvider()
    ) -> AppDependencies {
        // The lists and the budget store share one current year from the app clock, so the
        // dashboard's current-year rule holds on any date (and under -uiTestNow).
        let calendar: Calendar = dateProvider.calendar
        let currentYear = calendar.component(.year, from: dateProvider.now)
        // One list mock is shared, so members and children act on the lists the app shows.
        let lists = fixture.makeListRepository(currentYear: currentYear)
        // The recorder and the manager share one store, seeded with the mock user's own purchases
        // so their summary rows can be opened. A recorded purchase moves the mock item (LST1-8); budgets stay put.
        let purchaseStore = MockPurchaseStore(
            seed: MockPurchaseStore.seedPurchases(from: MockItemSeed.items, for: MockItemRepository.defaultUser)
        )
        // The stats and budget mocks share one store seeded with the current year, so a budget
        // created through one shows in the other. The mock never moves purchase or item data.
        let budgetStore = MockBudgetStore(currentYear: currentYear, seed: fixture.budgetSeed)
        // LST1-8: a recorded mock purchase moves the mock item (counts, status, the caller's own count).
        let items = fixture.makeItemRepository(
            capabilities: { MockListRepository.capabilities(forListId: $0) ?? MockItemRepository.ownerCapabilities }
        )
        return AppDependencies(
            authRepository: MockAuthenticationRepository(),
            listRepository: lists,
            memberRepository: MockMemberRepository(listRepository: lists),
            childRepository: MockChildRepository(listRepository: lists),
            itemRepository: items,
            purchaseRecorder: MockPurchaseRecorder(
                access: { MockPurchaseAccess.fromMockSeed(itemId: $0) },
                store: purchaseStore,
                onRecorded: { await items.applyPurchase($0) },
                scriptedFailures: fixture.scriptedPurchaseFailures
            ),
            purchaseManager: MockPurchaseManager(store: purchaseStore, currentUserId: { MockItemRepository.defaultUser.id }),
            statsLoader: MockStatsRepository(store: budgetStore),
            budgetManager: MockBudgetRepository(store: budgetStore),
            purchaseHistoryLoader: MockPurchaseHistoryRepository(),
            appVersionRepository: versionState.map { MockAppVersionRepository(state: $0) }
                ?? MockAppVersionRepository(),
            trackerClient: nil
        )
    }

    /// Build real dependencies using the already-constructed generated client for auth.
    static func makeReal(generatedClient: any APIProtocol) -> AppDependencies {
        AppDependencies(
            authRepository: GeneratedClientAuthenticationRepository(client: generatedClient),
            listRepository: GeneratedClientListRepository(client: generatedClient),
            memberRepository: GeneratedClientMemberRepository(client: generatedClient),
            childRepository: GeneratedClientChildRepository(client: generatedClient),
            itemRepository: GeneratedClientItemRepository(client: generatedClient),
            purchaseRecorder: GeneratedClientPurchaseRepository(client: generatedClient),
            purchaseManager: GeneratedClientPurchaseManagementRepository(client: generatedClient),
            statsLoader: GeneratedClientStatsRepository(client: generatedClient),
            budgetManager: GeneratedClientBudgetRepository(client: generatedClient),
            purchaseHistoryLoader: GeneratedClientPurchaseHistoryRepository(client: generatedClient),
            appVersionRepository: GeneratedClientAppVersionRepository(
                client: generatedClient,
                info: makeClientInfo(from: Bundle.main.infoDictionary)
            ),
            trackerClient: generatedClient
        )
    }

    /// Build inert dependencies for the failed bootstrap: every repository call throws
    /// ConfigurationError.clientUnavailable and returns nothing. No mock is constructed.
    static func makeInert() -> AppDependencies {
        AppDependencies(
            authRepository: InertAuthenticationRepository(),
            listRepository: InertListRepository(),
            memberRepository: InertMemberRepository(),
            childRepository: InertChildRepository(),
            itemRepository: InertItemRepository(),
            purchaseRecorder: InertPurchaseRecorder(),
            purchaseManager: InertPurchaseManager(),
            statsLoader: InertStatsLoader(),
            budgetManager: InertBudgetManager(),
            purchaseHistoryLoader: InertPurchaseHistoryLoader(),
            appVersionRepository: InertAppVersionRepository(),
            trackerClient: nil
        )
    }

    /// Resolves the dependencies for the composition root. Real mode without a generated client
    /// never falls back to mock data: the state is `.failed`, one category-only report is made,
    /// and the dependencies are inert. Mock mode is unchanged.
    static func resolve(
        mode: APIMode,
        generatedClient: (any APIProtocol)?,
        reporter: any BootstrapFailureReporting,
        mockVersionState: MockVersionState? = nil,
        fixture: MockFixture = .standard,
        dateProvider: any DateProviding = LiveDateProvider()
    ) -> (state: BootstrapState, dependencies: AppDependencies) {
        let state = resolveBootstrap(mode: mode, clientAvailable: generatedClient != nil)
        switch state {
        case .failed:
            reporter.reportClientUnavailable(category: "client_unavailable")
            return (state, makeInert())
        case .ready:
            if mode == .real, let client = generatedClient {
                return (state, makeReal(generatedClient: client))
            }
            return (state, makeMock(versionState: mockVersionState, fixture: fixture, dateProvider: dateProvider))
        }
    }
}

// MARK: - buildGeneratedClient

/// Builds the optional generated TrackerAPI client for a given mode and base URL.
/// Returns nil in mock mode, when serverURL is nil, or when the factory throws (error is logged).
/// Used by ChristmasTrackerApp.init() and the composition-root tests.
nonisolated func buildGeneratedClient(
    mode: APIMode,
    serverURL: URL?,
    info: AppClientInfo,
    tokenProvider: some AccessTokenProviding,
    sessionRefresher: some SessionRefreshing,
    versionOutdatedHandler: some VersionOutdatedHandling,
    requestIDObserver: (any RequestIDObserving)? = nil,
    sessionEndingHandler: (any SessionEnding)? = nil
) -> (any APIProtocol)? {
    guard mode == .real, let url = serverURL else { return nil }
    do {
        return try TrackerClientFactory.make(
            serverURL: url,
            info: info,
            tokenProvider: tokenProvider,
            sessionRefresher: sessionRefresher,
            versionOutdatedHandler: versionOutdatedHandler,
            requestIDObserver: requestIDObserver,
            sessionEndingHandler: sessionEndingHandler,
            transport: LoggingClientTransport.production()
        )
    } catch {
        // Constant category only: the thrown error can carry the URL.
        LogError("Failed to build TrackerAPI client", category: .business)
        return nil
    }
}

// MARK: - ChristmasTrackerApp

@main
struct ChristmasTrackerApp: App {
    // MARK: - State
    @State private var authService: AuthenticationService
    @State private var listService: ListService
    @State private var itemService: ItemService
    @State private var childService: ChildService
    @State private var purchaseService: PurchaseService
    @State private var statsService: StatsService
    @State private var budgetService: BudgetService
    @State private var purchaseHistoryService: PurchaseHistoryService
    @State private var linkPreviewService: LinkPreviewService
    @State private var spendingCacheInvalidator: SpendingCacheInvalidator
    @State private var showBiometricSetup = false
    @State private var versionGate: VersionGate
    @State private var versionService: VersionService
    private let sessionManager: SessionManager
    private let bootstrapState: BootstrapState
    private let uiTestOptions: UITestLaunchOptions
    /// The app clock: live, or fixed by -uiTestNow (non-production only).
    private let dateProvider: any DateProviding
    private let personHueAssigner: PersistedPersonHueAssigner
    private let viewModeStore: UserDefaultsDashboardViewModeStore
    private let listItemViewModeStore: UserDefaultsListItemViewModeStore
    private let privacyCoverCoordinator: PrivacyCoverCoordinator
    private let lockController: InactivityLockController
    private let lockCoordinator: LockCoordinator
    private let sharedLocalAuth: LocalAuthenticationService
    /// True when version checks run: real mode with a client, or mock mode with a debug state.
    private let versionChecksEnabled: Bool
    @Environment(\.scenePhase) private var scenePhase

    // nonisolated(unsafe): written exactly once during init on MainActor;
    // read in deinit where the app is exclusively owned — no concurrent access.
    nonisolated(unsafe) private var lockObservers: [any NSObjectProtocol] = []

    // nonisolated(unsafe): written exactly once during init on MainActor;
    // accessed only after init completes — no concurrent mutation.
    // Stored as the protocol existential to avoid OpenAPIRuntime.UniversalClient (@_spi)
    // appearing in the app binary's link requirements.
    nonisolated(unsafe) private var generatedClient: (any APIProtocol)?


    // MARK: - Initialization
    init() {
        // Register the bundled Nunito fonts (process scope, idempotent) before any view is built
        AppFonts.registerAll()
        // Start crash/performance reporting before anything else
        SentryBootstrap.startIfConfigured()
        // Wipe 4.4 legacy credentials/data on first launch — must run before store reads
        FirstLaunchWipe().performIfNeeded()

        // UI test launch options (non-production only: `.none` in production). The reset runs before any
        // dependency is built. Task.immediate runs the synchronous part (Keychain, UserDefaults) inline
        // before init continues; only the in-memory cache clear awaits.
        let uiTest = UITestLaunchOptions.current()
        uiTestOptions = uiTest
        // Fail fast on typos. `.none` in production is always valid, so this never triggers there.
        if !uiTest.isValid {
            preconditionFailure("Invalid UI test launch arguments: \(uiTest.rejectedArguments.joined(separator: ", "))")
        }
        if uiTest.animationsDisabled { UIView.setAnimationsEnabled(false) }
        let clock = uiTest.dateProvider(live: LiveDateProvider())
        dateProvider = clock
        personHueAssigner = PersistedPersonHueAssigner()
        viewModeStore = UserDefaultsDashboardViewModeStore()
        listItemViewModeStore = UserDefaultsListItemViewModeStore()
        if uiTest.resetState {
            let resetter = LiveLaunchStateResetter()
            Task.immediate { await uiTest.resetIfRequested(using: resetter) }
        }
        // ui-test-speed-b S2b: the saved dashboard view mode, set after the reset (which clears it) and before
        // any view reads it. nil in production (`.none`).
        if let density = uiTest.dashboardDensity { viewModeStore.set(density) }
        // POLISH6-3 (F13): the fixed person hues of UI-test and screenshot launches, after the reset cleared them.
        uiTest.seedPersonHuesIfRequested(into: .standard)

        // Build versionGate before anything else so it can be passed into the client factory.
        let updateSequence = UpdateSequence()
        let vg = VersionGate(sequence: updateSequence)
        _versionGate = State(initialValue: vg)

        // Start the privacy cover before any app data or session state is built.
        // The coordinator has no dependencies; it must be alive before the first scene event.
        let coordinator = PrivacyCoverCoordinator { object in
            guard let scene = object as? UIWindowScene else { return nil }
            return PrivacyCoverWindowAdapter(scene: scene)
        }
        coordinator.start()
        privacyCoverCoordinator = coordinator

        // Build the lock controller before wiring.
        let localAuth = LocalAuthenticationService()
        sharedLocalAuth = localAuth
        let lockPolicy = LockPolicy()
        let lc = InactivityLockController(policy: lockPolicy)
        lockController = lc
        let lkCoord = LockCoordinator(
            lockController: lc,
            biometricAuthenticator: localAuth
        )
        lc.lockPresenter = lkCoord
        lockCoordinator = lkCoord

        // Build the generated client FIRST so GeneratedClientAuthenticationRepository can be
        // constructed before AuthenticationService. makeClientSeams() (Core/API/ClientSeams.swift)
        // builds the seams around an AuthServiceBox that the seam closures hold strongly; the box
        // holds the service weakly and is populated after auth is created.
        let seams = makeClientSeams()
        let requestIDSeam = RequestIDSeam(isSentryEnabled: AppConfiguration.sentryDSN != nil)
        let resolvedBaseURL: URL? = AppConfiguration.apiMode == .real
            ? uiTest.effectiveBaseURL(configured: AppConfiguration.apiBaseURL)
            : nil
        let builtClient = buildGeneratedClient(
            mode: AppConfiguration.apiMode,
            serverURL: resolvedBaseURL,
            info: makeClientInfo(from: Bundle.main.infoDictionary),
            tokenProvider: seams.tokenProvider,
            sessionRefresher: seams.sessionRefresher,
            versionOutdatedHandler: vg,
            requestIDObserver: requestIDSeam,
            sessionEndingHandler: seams.sessionEnding
        )
        generatedClient = builtClient

        // Build AppDependencies. Real mode without a client NEVER falls back to mock data: the
        // state is .failed and the dependencies are inert (the body shows only the error screen).
        // Debug start for the update screens: -mockVersionState <ok|recommended|required|requiredNoLink>.
        // parse returns nil in production, so a release build never reads this.
        let mockVersionState: MockVersionState? = AppConfiguration.apiMode == .mock
            ? MockVersionState.parse(
                UserDefaults.standard.string(forKey: "mockVersionState"),
                environment: AppConfiguration.appEnvironment)
            : nil
        let resolved = AppDependencies.resolve(
            mode: AppConfiguration.apiMode,
            generatedClient: builtClient,
            reporter: SentryBootstrapFailureReporter(),
            mockVersionState: mockVersionState,
            fixture: uiTest.fixture,
            dateProvider: clock
        )
        let dependencies = resolved.dependencies
        bootstrapState = resolved.state

        // List Service
        let listDataStore = ListDataStore()
        let ls = ListService(
            repository: dependencies.listRepository,
            memberRepository: dependencies.memberRepository,
            dataStore: listDataStore
        )
        listService = ls

        let cs = ChildService(repository: dependencies.childRepository)
        childService = cs

        let itemDataStore = ItemDataStore()
        let is_ = ItemService(
            repository: dependencies.itemRepository,
            dataStore: itemDataStore
        )
        itemService = is_

        let ps = PurchaseService(
            repository: dependencies.purchaseRecorder,
            management: dependencies.purchaseManager
        )
        purchaseService = ps

        let stats = StatsService(repository: dependencies.statsLoader)
        statsService = stats
        let budgets = BudgetService(repository: dependencies.budgetManager)
        budgetService = budgets
        spendingCacheInvalidator = SpendingCacheInvalidator(statsService: stats, budgetService: budgets)

        let history = PurchaseHistoryService(repository: dependencies.purchaseHistoryLoader)
        purchaseHistoryService = history

        // Create session manager with production clearables (12 total; statsService, budgetService,
        // purchaseHistoryService and the dashboard's person hue store are appended last)
        let clearables = makeProductionClearables(
            listDataStore: listDataStore,
            itemDataStore: itemDataStore,
            listService: ls,
            itemService: is_,
            networkCache: NetworkCache.shared,
            lockController: lc,
            childService: cs,
            purchaseService: ps,
            statsService: stats,
            budgetService: budgets,
            purchaseHistoryService: history,
            personHueAssigner: personHueAssigner
        )
        let sm = SessionManager(initialClearables: clearables)
        sessionManager = sm
        Task { await sm.register(ImageCacheClearable(cache: URLCacheClearer())) }
        let linkPreview = makeLinkPreviewService(
            mode: AppConfiguration.apiMode, state: resolved.state, client: builtClient
        )
        linkPreviewService = linkPreview
        Task { await sm.register(linkPreview) }

        // Create services
        // Pass UserDefaultsEnrollmentHistory explicitly for persistence across app launches.
        // AuthenticationService's default enrollmentHistory is EphemeralEnrollmentHistory
        // (non-persistent) so that tests creating instances without an explicit history
        // get per-instance isolation and do not contaminate each other via UserDefaults.
        let auth = AuthenticationService(
            repository: dependencies.authRepository,
            sessionManager: sm,
            enrollmentHistory: UserDefaultsEnrollmentHistory()
        )
        seams.box.value = auth  // seam closures can now reach auth
        authService = auth

        let vs = VersionService(repository: dependencies.appVersionRepository, sequence: updateSequence)
        _versionService = State(initialValue: vs)

        // Start the version-check launch task: real mode with a client, or mock mode with a debug state.
        let checksEnabled = (AppConfiguration.apiMode == .real && builtClient != nil)
            || (AppConfiguration.apiMode == .mock && mockVersionState != nil)
        versionChecksEnabled = checksEnabled
        if checksEnabled {
            let realVS = vs
            Task { @MainActor [weak realVS] in
                await realVS?.check()
                if let policy = realVS?.lastPolicy {
                    LogInfo(
                        "Version check: state=\(policy.state) minBuild=\(policy.minimumBuild) latestBuild=\(policy.latestBuild)",
                        category: .business
                    )
                }
            }
        }

        // Wire the lock controller's authService reference.
        lc.authService = auth

        // Register scene lifecycle observers for the lock controller.
        // Using synchronous observers (queue: nil) so they run on the main thread inline
        // with the UIKit notification — same pattern as PrivacyCoverCoordinator.start().
        var observers: [any NSObjectProtocol] = []

        let willResign = NotificationCenter.default.addObserver(
            forName: UIScene.willDeactivateNotification,
            object: nil,
            queue: nil
        ) { [weak lc] _ in
            MainActor.assumeIsolated {
                lc?.sceneWillResignActive()
            }
        }
        observers.append(willResign)

        let lkCoordinator = lockCoordinator
        let didActivate = NotificationCenter.default.addObserver(
            forName: UIScene.didActivateNotification,
            object: nil,
            queue: nil
        ) { [weak lc, weak auth] notification in
            let windowScene = notification.object as? UIWindowScene
            MainActor.assumeIsolated {
                lc?.sceneDidBecomeActive()
                if let windowScene {
                    lkCoordinator.attachTouchRecognizer(to: windowScene)
                }
                auth?.refreshBiometricAvailability()
            }
        }
        observers.append(didActivate)

        lockObservers = observers

        LogInfo("App initialized", category: .business)
    }

    var body: some Scene {
        WindowGroup {
            // A failed bootstrap shows ONLY the configuration error: no login, no tabs.
            Group {
                if let configurationError = ConfigurationErrorState.state(for: bootstrapState) {
                    ConfigurationErrorView(state: configurationError)
                } else if uiTestOptions.showsComponentGallery {
                    // LST1-5d: UI-test only; `.none` (false) in production.
                    ListDetailComponentGallery()
                } else if let scenario = uiTestOptions.listDetailBodyScenario {
                    // LST1-6b: UI-test only; nil in production.
                    ListDetailBodyScenarioHost(scenario: scenario)
                } else {
                    appContent
                }
            }
            .uiTestVisualOptions(uiTestOptions)
        }
    }

    private var appContent: some View {
        let installed = makeClientInfo(from: Bundle.main.infoDictionary)
        return ContentView()
                // The one app tint: login, tabs and sheets inherit it.
                .tint(Color.primaryColor)
                .environment(\.authenticationService, authService)
                .environment(\.listService, listService)
                .environment(\.itemService, itemService)
                .environment(\.childService, childService)
                .environment(\.purchaseService, purchaseService)
                .environment(\.statsService, statsService)
                .environment(\.budgetService, budgetService)
                .environment(\.purchaseHistoryService, purchaseHistoryService)
                .environment(\.linkPreviewService, linkPreviewService)
                .environment(\.spendingCacheInvalidator, spendingCacheInvalidator)
                .environment(\.dateProvider, dateProvider)
                .environment(\.personHueAssigner, personHueAssigner)
                .environment(\.viewModeStore, viewModeStore)
                .environment(\.listItemViewModeStore, listItemViewModeStore)
                .updatePrompt(
                    service: versionService,
                    gate: versionGate,
                    installedVersion: installed.version,
                    installedBuild: installed.build
                )
                .onChange(of: scenePhase) { _, phase in
                    guard phase == .active, versionChecksEnabled else { return }
                    Task { await versionService.checkIfDue() }
                }
                .onChange(of: authService.isAuthenticated) { _, isAuthenticated in
                    if isAuthenticated {
                        lockController.authService = authService
                        lockController.biometricEligibility = { [weak authService] in
                            authService?.enrolledUserMatchesSession ?? false
                        }
                        lockController.start()
                    } else {
                        lockController.stop()
                    }
                }
                .onChange(of: authService.biometricOfferAction) { _, action in
                    if case .showEnablementScreen = action {
                        showBiometricSetup = true
                    }
                }
                .sheet(isPresented: Binding(
                    get: { showBiometricSetup },
                    set: { newValue in
                        showBiometricSetup = newValue
                        if !newValue {
                            authService.clearBiometricOfferAction()
                        }
                    }
                )) {
                    BiometricSetupView(
                        model: BiometricEnablementModel(
                            authenticator: sharedLocalAuth,
                            enrollAction: { [weak authService] in
                                try await authService?.enrollCurrentSession()
                            }
                        ),
                        onComplete: { _ in
                            showBiometricSetup = false
                            // clearBiometricOfferAction() now handled by the binding setter
                        }
                    )
                    .environment(\.authenticationService, authService)
                }
    }
}
