extension Licensing.Acknowledgements {
    public struct Entry: Sendable, Equatable {
        public let identity: Package.Dependency.Evaluation.Identity

        public let license: License

        public let licenses: [Swift.String]

        public let notices: [Swift.String]

        public init(
            identity: Package.Dependency.Evaluation.Identity,
            license: License,
            licenses: [Swift.String],
            notices: [Swift.String] = []
        ) {
            self.identity = identity
            self.license = license
            self.licenses = licenses
            self.notices = notices
        }
    }
}
