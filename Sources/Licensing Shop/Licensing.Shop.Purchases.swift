#if Shop
    public import Interface
    public import Licensing

    extension Licensing.Shop {
        @Interface(inputConformances: ["Swift.Equatable", "Swift.Sendable"])
        public struct Purchases: Purchases.Interface, Sendable {
            public protocol Interface {
                func read(delivery: Licensing.Checkout.Delivery) async throws(Licensing.Checkout.Failure) -> Licensing.Shop.Event
                func bought(email: Licensing.Email) async throws(Licensing.Checkout.Failure) -> [Licensing.Shop.Purchase]
                func find(id: Swift.String) async throws(Licensing.Checkout.Failure) -> Licensing.Shop.Purchase?
                func mailed(id: Swift.String) async throws(Licensing.Checkout.Failure) -> Swift.Bool
                func mark(id: Swift.String) async throws(Licensing.Checkout.Failure)
                func all() async throws(Licensing.Checkout.Failure) -> [Licensing.Shop.Purchase]
                func refunded() async throws(Licensing.Checkout.Failure) -> [Swift.String]
            }
        }
    }
#endif
