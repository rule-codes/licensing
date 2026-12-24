#if Shop
    public import Licensing
    public import Package

    extension Licensing.Shop.Gift {
        public enum Refusal: Swift.Error, Hashable, Sendable {
            case product(Package.Product.Name)
            case address(String)
            case unsigned
            case unsent(Licensing.Shop.Failure)
        }
    }

    extension Licensing.Shop.Gift.Refusal: CustomStringConvertible {
        public var description: String {
            switch self {
            case .product(let product): "no product \(product.underlying) is sold"
            case .address(""): "no address"
            case .address(let address): "\(address) is not an email address"
            case .unsigned: "the license could not be signed"
            case .unsent(let failure): "not sent: \(failure)"
            }
        }
    }
#endif
