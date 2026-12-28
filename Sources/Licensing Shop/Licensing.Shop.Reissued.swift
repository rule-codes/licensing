#if Shop
    public import Cardinal
    public import Licensing

    extension Licensing.Shop {
        public struct Reissued: Hashable, Sendable {
            public let addresses: Cardinal
            public let licenses: Cardinal
            public let unsent: [String]

            public init(addresses: Cardinal, licenses: Cardinal, unsent: [String] = []) {
                self.addresses = addresses
                self.licenses = licenses
                self.unsent = unsent
            }
        }
    }

    extension Licensing.Shop {
        static func reissue(_ mode: Licensing.Mode, letters: Reissued.Letters, in shop: Self) async throws(Failure) -> Reissued? {
            guard let account = shop.accounts[mode] else { return nil }
            let purchases: [Purchase]
            do throws(Licensing.Checkout.Failure) {
                purchases = try await account.purchases.all()
            } catch {
                throw .provider(error)
            }
            var buyers: [String: [Purchase]] = [:]
            for purchase in purchases where purchase.mode == mode && shop.testers.admits(purchase) {
                if let license = license(for: purchase, in: shop) { buyers[license.email.written.lowercased(), default: []].append(purchase) }
            }
            var addresses = Cardinal.zero
            var licenses = Cardinal.zero
            var unsent: [String] = []
            for (_, bought) in buyers.sorted(by: { $0.key < $1.key }) {
                guard let letter = Letter(bought, .reissue, at: shop.now(), in: shop) else { continue }
                addresses = addresses.add.saturating(.one)
                licenses = licenses.add.saturating(Cardinal(UInt(bought.count)))
                guard letters == .sent else { continue }
                do throws(Failure) {
                    try await Self.send(letter, from: shop)
                } catch {
                    unsent.append(letter.to.written)
                }
            }
            return Reissued(addresses: addresses, licenses: licenses, unsent: unsent)
        }

        public func reissue(_ mode: Licensing.Mode, letters: Reissued.Letters) async throws(Failure) -> Reissued? {
            try await Self.reissue(mode, letters: letters, in: self)
        }
    }
#endif
