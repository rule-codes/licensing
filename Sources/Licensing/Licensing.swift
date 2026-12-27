import Cardinal

public enum Licensing {}

extension Licensing {
    static func sum(_ amounts: some Swift.Sequence<Cardinal>) throws(Cardinal.Error) -> Cardinal {
        var sum = Cardinal.zero
        for amount in amounts { sum = try sum.add.exact(amount) }
        return sum
    }
}
