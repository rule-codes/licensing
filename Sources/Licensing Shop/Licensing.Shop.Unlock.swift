#if Shop
    public import IETF_RFC_3986
    public import Licensing

    extension Licensing.Shop {
        public struct Unlock: Hashable, Sendable {
            public let name: String
            public let key: String
            public let link: IETF.RFC.`3986`.URI
        }
    }

    extension Licensing.Shop.Unlock {
        init?(_ license: Licensing.License, mode: Licensing.Mode, in shop: Licensing.Shop) {
            guard let signer = shop.signers[mode] else { return nil }
            let key = Licensing.Key(signing: license, with: signer).description
            let scheme = String(Licensing.Scheme(license.product, mode == .live ? .release : .debug))
            do throws(IETF.RFC.`3986`.Error) {
                let link = try IETF.RFC.`3986`.URI("\(scheme)://activate?key=\(key)")
                self.init(name: shop.catalogue.name(license.product), key: key, link: link)
            } catch {
                return nil
            }
        }
    }
#endif
