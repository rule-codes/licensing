#if Shop
    import ISO_8601_1
    public import Licensing
    public import Package

    extension Licensing.Shop {
        public struct Gift: Hashable, Sendable {
            public let product: Package.Product.Name
            public let purchase: String
            public let letter: Letter
        }
    }

    extension Licensing.Shop.Gift {
        static func number() -> String {
            "given_"
                + (0..<2).map { _ in
                    let digits = String(UInt64.random(in: .min ... .max), radix: 16)
                    return String(repeating: "0", count: 16 - digits.count) + digits
                }
                .joined()
        }

        init(_ product: Package.Product.Name, to email: Licensing.Email, purchase: String, in shop: Licensing.Shop) throws(Refusal) {
            guard shop.catalogue[product]?.offers.isEmpty == false else { throw .product(product) }
            let written = String(email.written.drop(while: \.isWhitespace).reversed().drop(while: \.isWhitespace).reversed())
            guard let address = Licensing.Email(written).address else { throw .address(email.written) }
            let license: Licensing.License
            do throws(ISO.`8601`.`1`.CalendarDate.Error) {
                license = try Licensing.License(product: product, email: Licensing.Email(address), purchase: purchase, at: shop.now())
            } catch {
                throw .unsigned
            }
            guard let letter = Licensing.Shop.Letter([.init(license: license, mode: .live, thanks: nil)], .gift, in: shop) else { throw .unsigned }
            self.init(product: product, purchase: purchase, letter: letter)
        }
    }

    extension Licensing.Shop.Gift: CustomStringConvertible {
        public var description: String {
            "gave a \(product.underlying) license, purchase \(purchase), to \(letter.to.written), copied to the support address"
        }
    }

    extension Licensing.Shop {
        public func give(_ product: Package.Product.Name, to email: Licensing.Email) async throws(Gift.Refusal) -> Gift {
            let gift = try Gift(product, to: email, purchase: Gift.number(), in: self)
            do throws(Failure) {
                try await Self.send(gift.letter, from: self)
            } catch {
                throw .unsent(error)
            }
            return gift
        }
    }
#endif
