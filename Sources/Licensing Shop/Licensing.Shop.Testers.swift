#if Shop
    public import Licensing

    extension Licensing.Shop {
        public struct Testers: Sendable, Hashable {
            let recipients: Set<String>

            public init(_ recipients: Set<String>) {
                self.recipients = Set(recipients.map { $0.lowercased() })
            }
        }
    }

    extension Licensing.Shop.Testers {
        public func admits(_ purchase: Licensing.Shop.Purchase) -> Bool {
            guard purchase.mode == .test else { return true }
            let address = (purchase.email?.written ?? "").lowercased()
            let parts = address.split(separator: "@", omittingEmptySubsequences: false)
            guard parts.count == 2, !parts[0].isEmpty, !parts[1].isEmpty else { return false }
            return recipients.contains(address) || recipients.contains("@\(parts[1])")
        }
    }
#endif
