#if Shop
    public import Licensing
    public import Mail
    public import Time

    extension Licensing {
        public struct Shop: Sendable {
            public let catalogue: Catalogue
            public let signers: Signers
            public let accounts: [Licensing.Mode: Account]
            public let testers: Testers
            public let mail: Mail.Sender
            public let log: @Sendable (String) -> Void
            public let now: @Sendable () -> Time.Instant
            let memory = Memory()

            public init(
                catalogue: Catalogue,
                signers: Signers,
                accounts: [Licensing.Mode: Account],
                testers: Testers,
                mail: Mail.Sender,
                log: @escaping @Sendable (String) -> Void,
                now: @escaping @Sendable () -> Time.Instant
            ) {
                self.catalogue = catalogue
                self.signers = signers
                self.accounts = accounts
                self.testers = testers
                self.mail = mail
                self.log = log
                self.now = now
            }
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
            return Licensing.License(product: product.id, email: email, purchase: purchase.id, at: purchase.created)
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
