import SwiftUI
import SwiftData
import FirebaseRemoteConfig
import Firebase
import FirebaseAuth
import Combine

protocol SDKConfigurator {
    func configure()
}

struct FirebaseConfigurator: SDKConfigurator {
    func configure() {
        FirebaseApp.configure()
    }
}

@Observable
final class AppConfigurationManager {
    
    static let shared = AppConfigurationManager()
    
    private(set) var firebaseConfigurator: SDKConfigurator
    private(set) var remoteConfigManager: RemoteConfigManaging
    private(set) var notificationManager: NotificationManaging
    private(set) var analyticsManager: AnalyticsManager?
    private(set) var userSettings: UserSettings
    private(set) var swiftDataContainer: ModelContainer?
    private(set) var authManager: AuthManaging
    
    /// Current authentication state, forwarded from the auth manager.
    var authState: AuthState {
        authManager.authState
    }
    
    /// Sign out the current user and clear local data. Returns true if sign-out succeeded.

    private let cacheCleaner: CacheCleaning?

    private(set) var isInitialized = false

    init(
        firebaseConfigurator: SDKConfigurator = FirebaseConfigurator(),
        remoteConfigManager: RemoteConfigManaging = RemoteConfigManager(),
        notificationManager: NotificationManaging = NotificationManager.shared,
        userSettings: UserSettings = UserSettings(),
        cacheCleaner: CacheCleaning? = nil,
        authManager: AuthManaging? = nil
    ) {
        self.firebaseConfigurator = firebaseConfigurator
        self.remoteConfigManager = remoteConfigManager
        self.notificationManager = notificationManager
        self.userSettings = userSettings
        self.cacheCleaner = cacheCleaner
        let resolvedAuthManager = authManager ?? AuthManager()
        self.authManager = resolvedAuthManager

        // Centralize sign-out side effects so *every* path out of a signed-in state
        // (interactive, remote invalidation, 401) clears per-user cached data — not just
        // the interactive Settings button. The hooks only fire on a real signed-out
        // transition, never for a launch that resolves to guest.
        if let concreteAuthManager = resolvedAuthManager as? AuthManager {
            concreteAuthManager.onDidSignOut = { [weak self] in
                Task { @MainActor in
                    self?.clearUserSpecificData()
                }
            }
            concreteAuthManager.onForcedSignOut = { message in
                Task { @MainActor in
                    ToastManager.shared.show(message: message, style: .info)
                }
            }
        }
    }
    
    func initializeSDKs() {
        Task { @MainActor in
            await performInitialization()
        }
    }
    
    func updateAnalyticsManagerProviders(_ providers: [AnalyticsTracking]) {
        analyticsManager?.updateProviders(providers)
    }

    @MainActor
    func signOut() async throws {
        try await authManager.signOut()
        analyticsManager?.providers.forEach { $0.setUserID(nil) }
        // Per-user cache cleanup is handled by `AuthManager.onDidSignOut`, which fires on
        // every transition out of a signed-in state — including this interactive sign-out —
        // so it is intentionally not repeated here.
    }
    
    private func clearUserSpecificData() {
        try? RealmStore().clearUserSpecificData()
        if let container = swiftDataContainer {
            try? SwiftDataCatalogStore(container: container).clearUserSpecificData()
        }
    }
    
    /// Helper for checking auth state from views.
    @MainActor
    static func isAuthenticated() -> Bool {
        shared.authManager.isAuthenticated
    }
    
    private func performInitialization() async {
        registerUserDefaults()

        configureFirebase()
        // Restore any existing auth session after Firebase is configured
        await authManager.restoreSession()
        
        await remoteConfigManager.fetchAndActivate()
        
        await configureAnalytics()
        
        configureModelContainer()
        
        clearCache()
        
        setIsInitialized(true)
    }
    
    private func setIsInitialized(_ value: Bool) {
        isInitialized = value
    }
    
    private func configureFirebase() {
        firebaseConfigurator.configure()
    }
    
    private func configureAnalytics() async {
        var providers: [AnalyticsTracking] = [FirebaseAnalyticsProvider()]
#if DEBUG
        let isTestingNotificationsEnabled = remoteConfigManager.isTestingNotificationsEnabled
        let isNotificationsEnabled = await notificationManager.requestAuthorization()
        
        if isTestingNotificationsEnabled && isNotificationsEnabled {
            providers.append(TestingAnalyticsProvider())
        }
#endif
        analyticsManager = AnalyticsManager(providers: providers)
        
        // Wire up the live analytics provider for auth operations.
        if let firstProvider = analyticsManager?.providers.first(where: { type(of: $0) == FirebaseAnalyticsProvider.self }) {
            authManager.updateAnalyticsProvider(firstProvider)
        }
        
        // Set analytics user ID for any existing session after analytics is configured.
        if case .signedIn(let user) = authManager.authState {
            let provider = analyticsManager?.providers.first(where: { type(of: $0) == FirebaseAnalyticsProvider.self })
            provider?.setUserID(user.uid)
        }
    }
    
    private func clearCache() {
        guard let days = userSettings.cacheExpirationPeriod.days else {
            return
        }
        
        let now: Date = Date()
        
        guard let cutoff = Calendar.current.date(byAdding: .day, value: -days, to: now) else {
            return
        }
        
        let cleaner = cacheCleaner ?? CacheCleaner(swiftDataContainer: swiftDataContainer)
        try? cleaner.deleteExpired(olderThan: cutoff)
    }
    
    private func registerUserDefaults() {
        UserDefaults.standard.register(defaults: [
            UserDefaultsKey.cacheExpirationPeriod.rawValue: CacheExpirationPeriod.month.rawValue,
            UserDefaultsKey.cacheStorageEngine.rawValue: CacheStorageEngine.realm.rawValue,
        ])
    }
    
    private func configureModelContainer() {
        let schema = Schema(SchemaV1.models)
        let configuration = ModelConfiguration(schema: schema)

        do {
            swiftDataContainer = try ModelContainer(
                for: schema,
                migrationPlan: MigrationPlan.self,
                configurations: [configuration]
            )
        } catch {
            print(error)
        }
    }
}
