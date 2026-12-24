#if Shop
    public import IETF_RFC_3986
    public import Licensing
    public import Package

    extension Licensing.Shop {
        public struct Catalogue: Sendable, Hashable {
            public let products: [Product]
            public let seller: Seller
            public let base: IETF.RFC.`3986`.URI

            public init(products: [Product], seller: Seller, base: IETF.RFC.`3986`.URI) {
                self.products = products
                self.seller = seller
                self.base = base
            }
        }
    }

    extension Licensing.Shop.Catalogue {
        public subscript(id: Package.Product.Name) -> Licensing.Shop.Product? {
            products.first { $0.id == id }
        }

        func product(offering offer: String) -> Licensing.Shop.Product? {
            products.first { $0.offers.contains(offer) }
        }

        func name(_ id: Package.Product.Name) -> String { self[id]?.name ?? id.underlying }

        var resend: String { "\(base)/resend" }

        func thanks(_ purchase: String) -> String { "\(base)/thanks?session_id=\(purchase)" }

        var root: String { base.path.map { "\($0)" } ?? "" }
    }
#endif
