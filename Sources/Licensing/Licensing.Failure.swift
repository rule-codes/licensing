public import ISO_8601_1
public import Package

extension Licensing {
    public enum Failure: Swift.Error, Equatable, Hashable, Sendable {
        case malformed
        case forged
        case otherProduct(Package.Product.Name)
        case expired(until: ISO.`8601`.`1`.CalendarDate)
        case revoked
    }
}
