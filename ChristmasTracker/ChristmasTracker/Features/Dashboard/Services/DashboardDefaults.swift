//
//  DashboardDefaults.swift
//  ChristmasTracker
//
//  DSH1-S5: the one place the dashboard names its currency. Known limitation: the app has no currency
//  setting yet (StatsView also uses USD), so every dashboard amount is formatted as US dollars. When a
//  currency comes from the account or the locale, change it here.
//

nonisolated enum DashboardDefaults {
    static let currencyCode = "USD"
}
