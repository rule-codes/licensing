public import Cardinal
public import Licensing

extension Licensing.Sale {
    public enum Outcome: Swift.Sendable, Swift.Equatable {
        case granted(Licensing.Grant)
        case known(Licensing.Grant)
        case received(Swift.Bool)
        case refunded(Swift.Bool)
        case ended(Cardinal)
        case ignored
    }
}

extension Licensing.Sale.Outcome: Swift.Hashable {}
