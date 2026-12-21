public import Cardinal

extension Licensing.Pool.Package {
    public static func weight(ofClass name: Swift.String?) -> Cardinal {
        switch name {
        case "standard": 3
        case "composition": 10
        default: light
        }
    }
}
