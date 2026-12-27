import Cardinal

public enum Licensing {}

extension Licensing {
    static func sum(_ amounts: some Swift.Sequence<Cardinal>) throws(Cardinal.Error) -> Cardinal {
        var sum = Cardinal.zero
        for amount in amounts { sum = try sum.add.exact(amount) }
        return sum
    }

    static func portion(
        of amount: Cardinal,
        _ part: Cardinal,
        over whole: Cardinal
    ) throws(Cardinal.Error) -> (share: Cardinal, rest: Cardinal) {
        guard whole > .zero else { throw .overflow }
        let product = Swift.UInt128(amount.rawValue) &* Swift.UInt128(part.rawValue)
        let (share, rest) = product.quotientAndRemainder(dividingBy: Swift.UInt128(whole.rawValue))
        guard let share = Swift.UInt(exactly: share) else { throw .overflow }
        return (Cardinal(share), Cardinal(Swift.UInt(truncatingIfNeeded: rest)))
    }
}
