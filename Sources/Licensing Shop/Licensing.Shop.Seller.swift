#if Shop
    public import Email
    public import Licensing

    extension Licensing.Shop {
        public struct Seller: Sendable, Hashable {
            public let name: String
            public let imprint: String
            public let sender: Email::Email.Address
            public let support: Email::Email.Address

            public init(name: String, imprint: String, sender: Email::Email.Address, support: Email::Email.Address) {
                self.name = name
                self.imprint = imprint
                self.sender = sender
                self.support = support
            }
        }
    }
#endif
