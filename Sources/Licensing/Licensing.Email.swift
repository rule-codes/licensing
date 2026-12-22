public import Email
import IETF_RFC_6531

extension Licensing {
    public struct Email: Hashable, Sendable {
        public let written: String

        public init(_ written: String) {
            self.written = written
        }

        public init(_ address: Email::Email.Address) {
            self.written = address.address
        }
    }
}

extension Licensing.Email: LosslessStringConvertible {
    public var description: String { written }
}

extension Licensing.Email {
    public var address: Email::Email.Address? { Email::Email.Address(self) }
}

extension Email::Email.Address {
    init?(_ email: Licensing.Email) {
        do throws(IETF.RFC.`6531`.Mailbox.Error) {
            self = try Email::Email.Address(email.written)
        } catch {
            return nil
        }
    }
}
