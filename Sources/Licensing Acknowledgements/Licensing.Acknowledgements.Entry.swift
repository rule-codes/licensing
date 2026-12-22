public import ECMA_427

extension Licensing.Acknowledgements {
    public struct Entry: Sendable, Equatable {
        public let identity: Package.Dependency.Evaluation.Identity

        public let purl: ECMA.`427`.PURL?

        public let license: License

        public let licenses: [Swift.String]

        public let notices: [Swift.String]

        public init(
            identity: Package.Dependency.Evaluation.Identity,
            purl: ECMA.`427`.PURL? = nil,
            license: License,
            licenses: [Swift.String],
            notices: [Swift.String] = []
        ) {
            self.identity = identity
            self.purl = purl
            self.license = license
            self.licenses = licenses
            self.notices = notices
        }
    }
}

extension Licensing.Acknowledgements.Entry: Swift.Hashable {}
