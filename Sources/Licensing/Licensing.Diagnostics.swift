public import JSON
import JSON_Macros

extension Licensing {
    @Coded(keys: .snake, nulls: .omitted)
    public struct Diagnostics: Swift.Sendable, Swift.Equatable, JSON.Coded {
        public let build: Swift.String
        public let system: Swift.String
        public let summary: Swift.String
        public let log: Swift.String?

        public init(build: Swift.String, system: Swift.String, summary: Swift.String, log: Swift.String? = nil) {
            self.build = build
            self.system = system
            self.summary = summary
            self.log = log
        }
    }
}

extension Licensing.Diagnostics: Swift.Hashable {}
