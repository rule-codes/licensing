import Cardinal
import Licensing
import Testing

extension Licensing.Pool {
    @Suite struct `Catalogue` {
        static let catalogue = #"""
            {"packages":[
            {"repository":"rule-codes/always","name":"always","class":"atom"},
            {"repository":"rule-codes/apple","name":"apple","class":"standard"},
            {"repository":"rule-codes/keychain","name":"keychain","class":"composition"}]}
            """#
        static let resolved = #"{"pins":[{"identity":"keychain"},{"identity":"always"},{"identity":"apple"},{"identity":"cardinal"}],"version":3}"#

        @Test func `a pool is made from the classes census holds and the authors of commits on main, and divides a payment over a dependency list`() throws {
            let packages = try #require(
                Licensing.Pool.packages(
                    catalogue: Self.catalogue,
                    authors: ["always": "coenttb\ncoenttb\n", "apple": "coenttb\n", "keychain": "coenttb\n"]
                )
            )
            #expect(packages.map(\.weight) == [1, 3, 10])
            #expect(packages.map(\.creators) == [["coenttb"], ["coenttb"], ["coenttb"]])
            let pool = Licensing.Pool(percent: 50, packages: packages)
            let dependencies = try #require(Licensing.Grant.dependencies(resolved: Self.resolved))
            let parts = Licensing.Pool.parts(of: 14_000, over: dependencies, in: pool)
            #expect(parts.map(\.package) == ["always", "apple", "cardinal", "keychain"])
            #expect(parts.map(\.amount) == [467, 1_400, 467, 4_666])
            #expect(parts.map(\.creator) == ["coenttb", "coenttb", nil, "coenttb"])
            #expect(parts.map(\.amount).reduce(0, +) == 7_000)
        }

        @Test func `a log of authors gives each name once, and a text that is no catalogue gives none`() {
            #expect(Licensing.Pool.creators(log: "grace\nada\n\ngrace\n") == ["ada", "grace"])
            #expect(Licensing.Pool.creators(log: "").isEmpty)
            #expect(Licensing.Pool.packages(catalogue: "no", authors: [:]) == nil)
        }
    }
}
