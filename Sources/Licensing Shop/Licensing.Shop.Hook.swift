#if Shop
    public import IETF_RFC_3986
    public import IETF_RFC_9110
    public import Licensing

    extension Licensing.Shop {
        public struct Hook: Hashable, Sendable {
            public let path: IETF.RFC.`3986`.URI.Path
            public let signature: IETF.RFC.`9110`.Field.Name

            public init(path: IETF.RFC.`3986`.URI.Path, signature: IETF.RFC.`9110`.Field.Name) {
                self.path = path
                self.signature = signature
            }
        }
    }
#endif
