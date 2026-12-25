import Email
import ISO_8601_1
import Licensing
import Testing
import Version

@Suite struct `Licensing.Names Tests` {
    @Test func `a build is written in the form it is parsed from`() throws {
        for version in ["20260101", "20260101.20260105", "20260101.20260105.2"] as [Version.Opaque] {
            let build = try #require(Licensing.Build(version: version))
            #expect(build.description == version.value)
        }
    }

    @Test func `an email keeps what was written, and only an address has one`() throws {
        let written = Licensing.Email("buyer@example.com")
        #expect(written.description == "buyer@example.com")
        let address = try #require(written.address)
        #expect(Licensing.Email(address) == written)
        #expect(Licensing.Email("nobody").address == nil)
    }

    @Test func `a payee is interpolated as its key`() {
        #expect("\(Licensing.Payee(rawValue: "acct_1"))" == "acct_1")
    }
}
