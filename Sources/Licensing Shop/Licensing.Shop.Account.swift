#if Shop
    public import Licensing

    extension Licensing.Shop {
        public struct Account: Sendable {
            public let purchases: Purchases
            public let names: @Sendable (String) -> Bool

            public init(purchases: Purchases, names: @escaping @Sendable (String) -> Bool) {
                self.purchases = purchases
                self.names = names
            }
        }
    }
#endif
