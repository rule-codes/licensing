public import Interface

extension Licensing {
    @Interface(inputConformances: ["Swift.Equatable", "Swift.Sendable"])
    public struct Meter: Meter.Interface, Sendable {
        public protocol Interface {
            func open(offer: Licensing.Subscription.Offer) async throws(Licensing.Checkout.Failure) -> Swift.String
            func report(reading: Licensing.Meter.Reading) async throws(Licensing.Checkout.Failure)
            func manage(customer: Swift.String, back: Swift.String) async throws(Licensing.Checkout.Failure) -> Swift.String
            func read(delivery: Licensing.Checkout.Delivery) async throws(Licensing.Checkout.Failure) -> Licensing.Meter.Event
        }
    }
}
