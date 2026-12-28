public import Cardinal
public import Interface
public import Time

extension Licensing {
    @Interface(inputConformances: ["Swift.Equatable", "Swift.Sendable"])
    public struct Subscriptions: Subscriptions.Interface, Sendable {
        public protocol Interface {
            func started(subscription: Licensing.Subscription) async throws(Licensing.Unavailable) -> Licensing.Subscription
            func ended(subscription: Licensing.Subscription) async throws(Licensing.Unavailable) -> Licensing.Subscription
            func opened(id: Swift.String, moment: Time.Instant) async throws(Licensing.Unavailable)
            func closed(id: Swift.String, moment: Time.Instant) async throws(Licensing.Unavailable)
            func held(holder: Swift.String) async throws(Licensing.Unavailable) -> [Licensing.Subscription]
            func running(price: Swift.String, after: Swift.String?, limit: Cardinal) async throws(Licensing.Unavailable) -> Licensing.Subscription.Page
            func kept(report: Licensing.Usage.Report) async throws(Licensing.Unavailable) -> Licensing.Usage.Report
            func sent(holder: Swift.String, day: Licensing.Usage.Day, moment: Time.Instant) async throws(Licensing.Unavailable)
        }
    }
}
