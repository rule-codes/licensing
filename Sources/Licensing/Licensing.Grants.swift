public import Cardinal
public import Interface
public import Time

extension Licensing {
    @Interface(inputConformances: ["Swift.Equatable", "Swift.Sendable"])
    public struct Grants: Grants.Interface, Sendable {
        public protocol Interface {
            func record(grant: Licensing.Grant) async throws(Licensing.Unavailable) -> Licensing.Grant
            func grant(payment: Swift.String) async throws(Licensing.Unavailable) -> Licensing.Grant?
            func held(holder: Swift.String) async throws(Licensing.Unavailable) -> [Licensing.Grant]
            func entitled(holder: Swift.String) async throws(Licensing.Unavailable) -> [Licensing.Grant]
            func mailed(payment: Swift.String, moment: Time.Instant) async throws(Licensing.Unavailable)
            func depends(payment: Swift.String, dependencies: [Swift.String], moment: Time.Instant) async throws(Licensing.Unavailable)
            func received(receipt: Licensing.Receipt) async throws(Licensing.Unavailable) -> Swift.Bool
            func receipts(from: Time.Instant, until: Time.Instant) async throws(Licensing.Unavailable) -> [Licensing.Receipt.Counted]
            func extended(payment: Swift.String, until: Time.Instant) async throws(Licensing.Unavailable) -> Licensing.Grant?
            func lapsing(before: Time.Instant) async throws(Licensing.Unavailable) -> [Licensing.Grant]
            func reminded(payment: Swift.String, moment: Time.Instant) async throws(Licensing.Unavailable)
            func refunded(refund: Licensing.Refund) async throws(Licensing.Unavailable) -> Swift.Bool
            func returned(intent: Swift.String, total: Cardinal, moment: Time.Instant, test: Swift.Bool) async throws(Licensing.Unavailable) -> Swift.Bool
            func refunds(from: Time.Instant, until: Time.Instant) async throws(Licensing.Unavailable) -> [Licensing.Refund.Counted]
            func settled(payout: Licensing.Payout) async throws(Licensing.Unavailable) -> Swift.String?
            func settle(payout: Licensing.Payout, reference: Swift.String, moment: Time.Instant) async throws(Licensing.Unavailable)
            func schedule(creator: Licensing.Creator) async throws(Licensing.Unavailable) -> Licensing.Payout.Schedule
            func choose(creator: Licensing.Creator, rhythm: Licensing.Payout.Rhythm, moment: Time.Instant) async throws(Licensing.Unavailable)
            func ended(subscription: Swift.String, moment: Time.Instant) async throws(Licensing.Unavailable) -> Swift.Int
        }
    }
}
