#if Shop
    public import Licensing

    extension Licensing.Shop {
        public enum Thanks: Hashable, Sendable {
            case unlock(Unlock)
            case mailed
            case pending
            case refunded
            case unknown
        }
    }

    extension Licensing.Shop {
        static func thanks(_ id: String, from caller: String, in shop: Self) async throws(Failure) -> Thanks {
            guard !id.isEmpty, id.count <= 200, id.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "_") }),
                let mode = Licensing.Mode.allCases.first(where: { shop.accounts[$0]?.names(id) == true }),
                let account = shop.accounts[mode],
                await shop.memory.looks(caller, at: shop.now())
            else { return .unknown }
            let found: Purchase?
            do throws(Licensing.Checkout.Failure) {
                found = try await account.purchases.find(id: id)
            } catch {
                throw .provider(error)
            }
            guard let purchase = found, purchase.mode == mode else { return .unknown }
            guard purchase.refunded != true else { return .refunded }
            guard purchase.paid else { return purchase.payment == .waiting ? .pending : .unknown }
            guard let license = license(for: purchase, in: shop) else { return .unknown }
            guard purchase.refunded != nil, purchase.unlocks(at: shop.now()) else { return .mailed }
            return Unlock(license, mode: mode, in: shop).map(Thanks.unlock) ?? .mailed
        }

        public func thanks(_ id: String, from caller: String) async throws(Failure) -> Thanks {
            try await Self.thanks(id, from: caller, in: self)
        }
    }
#endif
