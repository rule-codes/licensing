#if Shop
    public import Licensing

    extension Licensing.Shop.Frame {
        public struct Link: Hashable, Sendable {
            public let text: String
            public let address: String

            public init(_ text: String, _ address: String) {
                self.text = text
                self.address = address
            }
        }
    }
#endif
