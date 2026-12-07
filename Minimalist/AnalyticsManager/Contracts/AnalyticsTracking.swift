protocol AnalyticsTracking {
    func logEvent(_ event: AnalyticsEvent)
}

extension AnalyticsTracking {
    func setUserID(_ userID: String?) {}
}
