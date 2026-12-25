public import ECMA_427
import Product_Macro

extension Licensing.Acknowledgements {
    @Memberwise
    public struct Entry: Sendable, Equatable {
        public let identity: Package.Dependency.Evaluation.Identity

        @Default(nil) public let purl: ECMA.`427`.PURL?

        public let license: License

        public let licenses: [Swift.String]

        @Default([]) public let notices: [Swift.String]
    }
}

extension Licensing.Acknowledgements.Entry: Swift.Hashable {}
