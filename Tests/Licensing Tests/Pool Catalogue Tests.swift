import Cardinal
import Licensing
import Testing

extension Licensing.Pool {
    @Suite struct `Catalogue` {
        static let coen = Licensing.Creator(rawValue: "1")
        static let catalogue = #"""
            {"packages":[
            {"repository":"rule-codes/always","name":"always","class":"atom"},
            {"repository":"rule-codes/apple","name":"apple","class":"standard"},
            {"repository":"rule-codes/keychain","name":"keychain","class":"composition"}]}
            """#
        static let resolved = #"{"pins":[{"identity":"keychain"},{"identity":"always"},{"identity":"apple"},{"identity":"cardinal"}],"version":3}"#

        @Test func `a pool is made from the classes census holds and the recorded creators of each package, and divides a payment over a dependency list`() throws {
            let packages = try #require(
                Licensing.Pool.packages(
                    catalogue: Self.catalogue,
                    credits: ["always", "always", "apple", "keychain"].map { .init(package: $0, creator: Self.coen) }
                )
            )
            #expect(packages.map(\.weight) == [1, 3, 10])
            #expect(packages.map(\.creators) == [[Self.coen], [Self.coen], [Self.coen]])
            let pool = Licensing.Pool(percent: 50, packages: packages)
            let dependencies = try #require(Licensing.Grant.dependencies(resolved: Self.resolved))
            let parts = try Licensing.Pool.parts(of: 14_000, over: dependencies, in: pool)
            #expect(parts.map(\.package) == ["always", "apple", "cardinal", "keychain"])
            #expect(parts.map(\.amount) == [467, 1_400, 467, 4_666])
            #expect(parts.map(\.creator) == [Self.coen, Self.coen, nil, Self.coen])
            #expect(try parts.map(\.amount).reduce(Cardinal.zero) { try $0.add.exact($1) } == 7_000)
        }

        @Test func `a creator recorded more than once counts once, a package without a record has none, and a text that is no catalogue gives no pool`() throws {
            let grace = Licensing.Creator(rawValue: "2")
            let packages = try #require(
                Licensing.Pool.packages(
                    catalogue: Self.catalogue,
                    credits: [
                        .init(package: "always", creator: grace),
                        .init(package: "always", creator: Self.coen),
                        .init(package: "always", creator: grace),
                        .init(package: "elsewhere", creator: grace),
                    ]
                )
            )
            #expect(packages.map(\.creators) == [[Self.coen, grace], [], []])
            #expect(Licensing.Pool.packages(catalogue: "no", credits: []) == nil)
        }

        @Test(arguments: [#"{}"#, #"{"packages":[{"class":"atom"}]}"#, #"{"packages":[{"name":""}]}"#]) func `a catalogue without rows, or with a package without a name, gives no pool`(_ text: String)
        {
            #expect(Licensing.Pool.packages(catalogue: text, credits: []) == nil)
        }

        @Test(arguments: [#"{"pins":[{}]}"#, #"{"pins":[{"identity":""}]}"#, #"{"pins":[{"identity":"a\nb"}]}"#]) func `a pin without a name of one line gives no dependency list`(_ text: String) {
            #expect(Licensing.Grant.dependencies(resolved: text) == nil)
        }
    }
}
