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
        let whole = Swift.UInt128(Swift.UInt(whole))
        guard whole > 0 else { return (.zero, .zero) }
        let product = Swift.UInt128(Swift.UInt(amount)) &* Swift.UInt128(Swift.UInt(part))
        let (share, rest) = product.quotientAndRemainder(dividingBy: whole)
        guard let share = Swift.UInt(exactly: share) else { throw .overflow }
        return (Cardinal(share), Cardinal(Swift.UInt(truncatingIfNeeded: rest)))
    }
}
