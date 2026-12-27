public import Cardinal
public import ISO_4217

extension Licensing.Receipt {

    public struct Share: Swift.Sendable, Swift.Equatable {
        public let receipt: Swift.String
        public let currency: ISO.`4217`.Code
        public let part: Licensing.Pool.Part

        public init(receipt: Swift.String, currency: ISO.`4217`.Code, part: Licensing.Pool.Part) {
            self.receipt = receipt
            self.currency = currency
            self.part = part
        }
    }
}

extension Licensing.Receipt.Share {
    public static func outstanding(_ refunds: [Self], after shares: [Self]) throws(Cardinal.Error) -> [Self] {
        var income: [ISO.`4217`.Code: Cardinal] = [:]
        for share in shares {
            income[share.currency] = try (income[share.currency] ?? .zero).add.exact(share.part.amount)
        }
        return refunds.compactMap { refund in
            let held = income[refund.currency] ?? .zero
            income[refund.currency] = held.subtract.saturating(refund.part.amount)
            let left = refund.part.amount.subtract.saturating(held)
            guard left > .zero else { return nil }
            return Self(receipt: refund.receipt, currency: refund.currency, part: .init(package: refund.part.package, creator: refund.part.creator, amount: left))
        }
    }
}

extension Licensing.Receipt.Share: Swift.Hashable {}
