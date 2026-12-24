#if Shop
    public import Licensing

    extension Licensing.Shop {
        static func revocations(in shop: Self) async throws(Failure) -> String {
            let now = shop.now()
            if let fresh = await shop.memory.fresh(at: now) { return fresh.signed(with: shop.signers.live) }
            var purchases: Set<String> = []
            for mode in Licensing.Mode.allCases {
                guard let account = shop.accounts[mode] else { continue }
                do throws(Licensing.Checkout.Failure) {
                    purchases.formUnion(try await account.purchases.refunded())
                } catch {
                    throw .provider(error)
                }
            }
            let list = Licensing.Revocations(issued: now, purchases: purchases)
            await shop.memory.keep(list, at: now)
            return list.signed(with: shop.signers.live)
        }

        public func revocations() async throws(Failure) -> String {
            try await Self.revocations(in: self)
        }
    }
#endif
