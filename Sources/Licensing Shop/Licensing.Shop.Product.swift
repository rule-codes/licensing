#if Shop
    public import IETF_RFC_3986
    public import Licensing
    public import Package

    extension Licensing.Shop {
        public struct Product: Sendable, Hashable {
            public let id: Package.Product.Name
            public let name: String
            public let offers: Set<String>
            public let download: IETF.RFC.`3986`.URI?
            public let upgrade: IETF.RFC.`3986`.URI?
            public let terms: Terms?

            public init(
                id: Package.Product.Name,
                name: String,
                offers: Set<String>,
                download: IETF.RFC.`3986`.URI? = nil,
                upgrade: IETF.RFC.`3986`.URI? = nil,
                terms: Terms? = nil
            ) {
                self.id = id
                self.name = name
                self.offers = offers
                self.download = download
                self.upgrade = upgrade
                self.terms = terms
            }
        }
    }
#endif
