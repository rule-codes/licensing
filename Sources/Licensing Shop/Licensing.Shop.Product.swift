#if Shop
    public import IETF_RFC_3986
    public import Licensing
    public import Package
    import Product_Macro

    extension Licensing.Shop {
        @Memberwise
        public struct Product: Sendable, Hashable {
            public let id: Package.Product.Name
            public let name: String
            public let offers: Set<String>
            @Default(nil) public let download: IETF.RFC.`3986`.URI?
            @Default(nil) public let upgrade: IETF.RFC.`3986`.URI?
            @Default(nil) public let terms: Terms?
        }
    }
#endif
