import Licensing_Acknowledgements
import Testing

@Suite
struct `Licensing.Acknowledgements.Shipped Tests` {
    typealias Identity = Package.Dependency.Evaluation.Identity

    static func manifest(
        _ name: String,
        products: [String: [String]],
        targets: [String: (kind: Package.Manifest.Target.Kind, dependencies: [Package.Manifest.Target.Dependency])],
        packages: [String] = []
    ) -> Package.Manifest.Evaluation {
        .init(
            name: .init(_unchecked: name),
            toolsVersion: Version.Tools(parsing: "6.4")!,
            dependencies: packages.map { .init(source: .fileSystem(identity: .init(_unchecked: $0), path: "../\($0)")) },
            products: products.sorted { $0.key < $1.key }.map { product in
                .init(name: .init(_unchecked: product.key), kind: .library(.automatic), targets: product.value.map { .init(_unchecked: $0) })
            },
            targets: targets.sorted { $0.key < $1.key }.map { target in
                .init(name: .init(_unchecked: target.key), kind: target.value.kind, dependencies: target.value.dependencies)
            }
        )
    }

    static func product(_ name: String, _ package: String) -> Package.Manifest.Target.Dependency {
        .product(name: .init(_unchecked: name), package: .init(_unchecked: package))
    }

    static let root = manifest(
        "app",
        products: ["App": ["App"]],
        targets: [
            "App": (.regular, [.target(name: .init(_unchecked: "Core")), product("Log", "swift-log"), .byName("Parsing"), product("Unbuilt", "swift-unbuilt")]),
            "Core": (.regular, [product("Macro", "swift-macros")]),
            "App Tests": (.test, [product("Snapshot", "swift-snapshot")]),
        ],
        packages: ["swift-log", "swift-macros", "swift-snapshot", "swift-parsing", "swift-unbuilt"]
    )

    static let dependencies: [String: Package.Manifest.Evaluation] = [
        "swift-log": manifest("swift-log", products: ["Log": ["Log"]], targets: ["Log": (.regular, [product("Atomics", "swift-atomics")])], packages: ["swift-atomics"]),
        "swift-atomics": manifest("swift-atomics", products: ["Atomics": ["Atomics"]], targets: ["Atomics": (.regular, [])]),
        "swift-macros": manifest(
            "swift-macros",
            products: ["Macro": ["Macro"]],
            targets: ["Macro": (.regular, [.target(name: .init(_unchecked: "Plugin"))]), "Plugin": (.macro, [product("Syntax", "swift-syntax")])],
            packages: ["swift-syntax"]
        ),
        "swift-syntax": manifest("swift-syntax", products: ["Syntax": ["Syntax"]], targets: ["Syntax": (.regular, [])]),
        "swift-snapshot": manifest("swift-snapshot", products: ["Snapshot": ["Snapshot"]], targets: ["Snapshot": (.regular, [])]),
        "swift-parsing": manifest("swift-parsing", products: ["Parsing": ["Parsing"]], targets: ["Parsing": (.regular, [])]),
    ]

    @Test
    func `what ships is the linked closure, never what only a macro or a test reaches`() {
        let shipped = Licensing.Acknowledgements.Shipped(products: ["App"], root: Self.root) { Self.dependencies[$0.underlying] }
        #expect(shipped.packages == Set(["swift-log", "swift-atomics", "swift-macros", "swift-parsing"].map { Identity(_unchecked: $0) }))
        #expect(shipped.missing.isEmpty)
    }

    @Test
    func `a product the root package does not declare is named, not skipped`() {
        let shipped = Licensing.Acknowledgements.Shipped(products: ["App", "Sparkle"], root: Self.root) { Self.dependencies[$0.underlying] }
        #expect(shipped.missing == ["Sparkle"])
    }

    @Test
    func `a name that is a target of the package itself is that target, whatever a dependency offers`() {
        let root = Self.manifest(
            "app",
            products: ["App": ["App"]],
            targets: ["App": (.regular, [.byName("Parsing")]), "Parsing": (.regular, [Self.product("Log", "swift-log")])],
            packages: ["swift-log", "swift-parsing"]
        )
        let shipped = Licensing.Acknowledgements.Shipped(products: ["App"], root: root) { Self.dependencies[$0.underlying] }
        #expect(shipped.packages == Set(["swift-log", "swift-atomics"].map { Identity(_unchecked: $0) }))
    }

    @Test
    func `every product taken from one package ships, and its manifest is read once`() {
        let kit = Self.manifest(
            "kit",
            products: ["Red": ["Red"], "Blue": ["Blue"]],
            targets: ["Red": (.regular, []), "Blue": (.regular, [Self.product("Log", "swift-log")])],
            packages: ["swift-log"]
        )
        let root = Self.manifest(
            "app",
            products: ["App": ["App"]],
            targets: ["App": (.regular, [Self.product("Red", "kit"), Self.product("Blue", "kit")])],
            packages: ["kit"]
        )
        var read: [String] = []
        let shipped = withoutActuallyEscaping({ (identity: Identity) -> Package.Manifest.Evaluation? in
            read.append(identity.underlying)
            return identity.underlying == "kit" ? kit : Self.dependencies[identity.underlying]
        }) { Licensing.Acknowledgements.Shipped(products: ["App"], root: root, manifest: $0) }
        #expect(shipped.packages == Set(["kit", "swift-log", "swift-atomics"].map { Identity(_unchecked: $0) }))
        #expect(read == ["kit", "swift-log", "swift-atomics"])
    }
}
