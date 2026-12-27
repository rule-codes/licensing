#if Shop
    import ISO_8601_1
    public import Licensing
    public import Mail
    public import Time
    import Product_Macro

    extension Licensing {
        @Memberwise
        public struct Shop: Sendable {
            public let catalogue: Catalogue
            public let signers: Signers
            public let accounts: [Licensing.Mode: Account]
            public let testers: Testers
            public let mail: Mail.Sender
            public let log: @Sendable (String) -> Void
            public let now: @Sendable () -> Time.Instant
            let memory: Memory = Memory()
        }
    }

    extension Licensing.Shop {
        static func license(for purchase: Purchase, in shop: Self) -> Licensing.License? {
            guard purchase.paid, shop.signers[purchase.mode] != nil, let offer = purchase.offer,
                let product = shop.catalogue.product(offering: offer), let email = purchase.email, !email.written.isEmpty
            else { return nil }
            if email.address == nil {
                shop.log("a paid purchase's email address does not parse: license issued to it as written")
            }
            do throws(ISO.`8601`.`1`.CalendarDate.Error) {
                return try Licensing.License(product: product.id, email: email, purchase: purchase.id, at: purchase.created)
            } catch {
                shop.log("a paid purchase was made at a time without a four-digit year: no license issued")
                return nil
            }
        }

        public func license(for purchase: Purchase) -> Licensing.License? {
            Self.license(for: purchase, in: self)
        }

        static func send(_ letter: Letter, from shop: Self) async throws(Failure) {
            do throws(Mail.Undelivered) {
                try await shop.mail.send(try Email(letter, from: shop.catalogue.seller, at: shop.now()))
            } catch {
                throw .mail(error)
            }
        }
    }
#endif
