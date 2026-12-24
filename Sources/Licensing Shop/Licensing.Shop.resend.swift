#if Shop
    public import Licensing

    extension Licensing.Shop {
        static func resend(_ email: Licensing.Email, from caller: String, in shop: Self) async throws(Failure) {
            let written = String(email.written.drop(while: \.isWhitespace).reversed().drop(while: \.isWhitespace).reversed())
            let address = written.lowercased()
            guard written.contains("@"), written.count <= 254, await shop.memory.resends(address, from: caller, at: shop.now()) else { return }
            do throws(Failure) {
                let paid = try await bought(Licensing.Email(written), in: shop).filter {
                    $0.refunded != nil && $0.email?.written.lowercased() == address
                }
                guard let letter = Letter(paid, .resend, at: shop.now(), in: shop) else { return }
                try await send(letter, from: shop)
                await shop.memory.resent(address, at: shop.now())
            } catch {
                await shop.memory.failed(address, at: shop.now())
                throw error
            }
        }

        public func resend(_ email: Licensing.Email, from caller: String) async throws(Failure) {
            try await Self.resend(email, from: caller, in: self)
        }

        private static func bought(_ email: Licensing.Email, in shop: Self) async throws(Failure) -> [Purchase] {
            var found: [Purchase] = []
            for mode in Licensing.Mode.allCases {
                guard let account = shop.accounts[mode] else { continue }
                do throws(Licensing.Checkout.Failure) {
                    found += try await account.purchases.bought(email: email).filter { $0.mode == mode }
                } catch {
                    throw .provider(error)
                }
            }
            return found
        }
    }
#endif
