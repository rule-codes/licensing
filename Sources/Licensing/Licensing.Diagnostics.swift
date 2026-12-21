public import JSON
import JSON_Macros

extension Licensing {
    public enum Diagnostics {
        @Coded(keys: .snake, nulls: .omitted)
        public struct Report: Swift.Sendable, Swift.Equatable, JSON.Coded {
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

    @Coded(keys: .snake, nulls: .omitted)
    public struct Resend: Swift.Sendable, Swift.Equatable, JSON.Coded {
        public let email: Swift.String

        public init(email: Swift.String) {
            self.email = email
        }
    }
}
