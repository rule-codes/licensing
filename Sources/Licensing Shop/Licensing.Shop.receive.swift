#if Shop
    public import Licensing

    extension Licensing.Shop {
        static func receive(_ delivery: Licensing.Checkout.Delivery, in shop: Self) async throws(Failure) -> Outcome {
            guard let (account, event) = try await read(delivery, in: shop) else { return .refused }
            let purchase: Purchase
            switch event {
            case .returned:
                await shop.memory.stale()
                return .revoked

            case .other: return .ignored
            case .bought(let bought): purchase = bought
            }
            guard let letter = Letter([purchase], .purchase, at: shop.now(), in: shop) else { return .ignored }
            guard await shop.memory.claim(purchase.id, at: shop.now()) else { return .duplicate }
            do throws(Failure) {
                guard try await !mailed(purchase, in: account) else { return .duplicate }
                try await send(letter, from: shop)
            } catch {
                await shop.memory.release(purchase.id)
                throw error
            }
            do throws(Licensing.Checkout.Failure) {
                try await account.purchases.mark(id: purchase.id)
            } catch {
                shop.log("webhook: could not mark a purchase as emailed: \(Failure.provider(error))")
            }
            return .sent
        }

        public func receive(_ delivery: Licensing.Checkout.Delivery) async throws(Failure) -> Outcome {
            try await Self.receive(delivery, in: self)
        }

        private static func read(_ delivery: Licensing.Checkout.Delivery, in shop: Self) async throws(Failure) -> (Account, Event)? {
            for mode in Licensing.Mode.allCases {
                guard let account = shop.accounts[mode] else { continue }
                do throws(Licensing.Checkout.Failure) {
                    let event = try await account.purchases.read(delivery: delivery)
                    return event.mode == mode ? (account, event) : nil
                } catch {
                    guard error == .forged else { throw .provider(error) }
                }
            }
            return nil
        }

        private static func mailed(_ purchase: Purchase, in account: Account) async throws(Failure) -> Bool {
            do throws(Licensing.Checkout.Failure) {
                return try await account.purchases.mailed(id: purchase.id)
            } catch {
                throw .provider(error)
            }
        }
    }
#endif
