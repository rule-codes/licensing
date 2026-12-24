#if Shop
    public import IETF_RFC_8032
    public import Licensing

    extension Licensing.Shop {
        public struct Signers: Sendable {
            public let live: IETF.RFC.`8032`.Ed25519.PrivateKey
            public let test: IETF.RFC.`8032`.Ed25519.PrivateKey?

            public init(live: IETF.RFC.`8032`.Ed25519.PrivateKey, test: IETF.RFC.`8032`.Ed25519.PrivateKey? = nil) {
                self.live = live
                self.test = test
            }
        }
    }

    extension Licensing.Shop.Signers {
        subscript(mode: Licensing.Mode) -> IETF.RFC.`8032`.Ed25519.PrivateKey? {
            switch mode {
            case .live: live
            case .test: test
            }
        }
    }
#endif
