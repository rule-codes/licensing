public import JSON
import JSON_Macros

extension Licensing {
    @Coded(keys: .snake, nulls: .omitted)
    public struct Resend: Swift.Sendable, Swift.Equatable, JSON.Coded {
        public let email: Licensing.Email

        public init(email: Licensing.Email) {
            self.email = email
        }
    }
}

extension Licensing.Resend: Swift.Hashable {}
