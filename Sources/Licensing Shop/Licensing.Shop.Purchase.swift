#if Shop
    public import Licensing
    public import Time
    import Product_Macro

    extension Licensing.Shop {
        @Memberwise
        public struct Purchase: Sendable, Hashable {
            public let id: String
            public let mode: Licensing.Mode
            public let created: Time.Instant
            public let payment: Payment
            public let offer: String?
            public let email: Licensing.Email?
            public let refunded: Bool?
        }
    }

    extension Licensing.Shop.Purchase {
        static let window: Duration = .seconds(86_400)

        public var paid: Bool { payment == .paid && refunded != true }

        func unlocks(at now: Time.Instant) -> Bool { now - created < Self.window }
    }
#endif
