#if Shop
    public import Licensing
    public import Time

    extension Licensing.Shop {
        public struct Purchase: Sendable, Hashable {
            public let id: String
            public let mode: Licensing.Mode
            public let created: Time.Instant
            public let payment: Payment
            public let offer: String?
            public let email: Licensing.Email?
            public let refunded: Bool?

            public init(
                id: String,
                mode: Licensing.Mode,
                created: Time.Instant,
                payment: Payment,
                offer: String?,
                email: Licensing.Email?,
                refunded: Bool?
            ) {
                self.id = id
                self.mode = mode
                self.created = created
                self.payment = payment
                self.offer = offer
                self.email = email
                self.refunded = refunded
            }
        }
    }

    extension Licensing.Shop.Purchase {
        static let window: Duration = .seconds(86_400)

        public var paid: Bool { payment == .paid && refunded != true }

        func unlocks(at now: Time.Instant) -> Bool { now - created < Self.window }
    }
#endif
