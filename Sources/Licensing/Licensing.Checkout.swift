public import Interface

extension Licensing {
    @Interface(inputConformances: ["Swift.Equatable", "Swift.Sendable"])
    public struct Checkout: Checkout.Interface, Sendable {
        public protocol Interface {
            func open(purchase: Licensing.Purchase) async throws(Licensing.Checkout.Failure) -> Swift.String
            func manage(customer: Swift.String, back: Swift.String) async throws(Licensing.Checkout.Failure) -> Swift.String
            func read(delivery: Licensing.Checkout.Delivery) async throws(Licensing.Checkout.Failure) -> Licensing.Checkout.Event
            func settlement(reference: Licensing.Checkout.Settled.Reference) async throws(Licensing.Checkout.Failure) -> Licensing.Checkout.Settled
        }
    }
}
