public import Licensing

extension Licensing.Sale {
    public enum Failure: Swift.Error, Swift.Equatable {
        case forged
        case malformed
        case unavailable
    }
}
