// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "licensing",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "Licensing", targets: ["Licensing"]),
        .library(name: "Licensing Keychain", targets: ["Licensing Keychain"]),
        .library(name: "Licensing SQL", targets: ["Licensing SQL"]),
        .library(name: "Licensing Schema", targets: ["Licensing Schema"]),
        .library(name: "Licensing Store", targets: ["Licensing Store"]),
        .library(name: "Licensing Checkout", targets: ["Licensing Checkout"]),
        .library(name: "Licensing Sale", targets: ["Licensing Sale"]),
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-crypto.git", from: "5.0.0"),
        .package(url: "https://github.com/rule-codes/keychain", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-6531", branch: "main"),
        .package(url: "https://github.com/rule-codes/iso-8601", branch: "main"),
        .package(url: "https://github.com/rule-codes/email", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-3986", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-4648", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-8259", branch: "main"),
        .package(url: "https://github.com/rule-codes/time", branch: "main"),
        .package(url: "https://github.com/rule-codes/byte", branch: "main"),
        .package(url: "https://github.com/rule-codes/cardinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/ascii", branch: "main"),
        .package(url: "https://github.com/rule-codes/interface", branch: "main"),
        .package(url: "https://github.com/rule-codes/file-system", branch: "main"),
        .package(url: "https://github.com/rule-codes/path", branch: "main"),
        .package(url: "https://github.com/rule-codes/sql", branch: "main"),
        .package(url: "https://github.com/rule-codes/iso-9075", branch: "main"),
        .package(url: "https://github.com/rule-codes/sqlite", branch: "main"),
        .package(url: "https://github.com/rule-codes/http-client", branch: "main", traits: ["Interface"]),
        .package(url: "https://github.com/rule-codes/http-router", branch: "main"),
        .package(url: "https://github.com/rule-codes/json", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-9110", branch: "main"),
        .package(url: "https://github.com/rule-codes/stripe", branch: "main", traits: ["HTTPClient"]),
    ],
    targets: [
        .target(
            name: "Licensing",
            dependencies: [
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "ASCII", package: "ascii"),
                .product(name: "Byte", package: "byte"),
                .product(name: "Crypto", package: "swift-crypto"),
                .product(name: "Interface", package: "interface"),
                .product(name: "JSON", package: "json"),
                .product(name: "Email", package: "email"),
                .product(name: "ISO 8601", package: "iso-8601"),
                .product(name: "IETF RFC 3986", package: "ietf-rfc-3986"),
                .product(name: "IETF RFC 4648", package: "ietf-rfc-4648"),
                .product(name: "IETF RFC 6531", package: "ietf-rfc-6531"),
                .product(name: "IETF RFC 8259", package: "ietf-rfc-8259"),
                .product(name: "Time", package: "time"),
            ]
        ),
        .target(
            name: "Licensing Keychain",
            dependencies: [
                .target(name: "Licensing"),
                .product(name: "Keychain Security", package: "keychain"),
                .product(name: "File System", package: "file-system"),
                .product(name: "Path Foundation Integration", package: "path"),
                .product(name: "Time", package: "time"),
                .product(name: "Time Foundation Integration", package: "time"),
            ]
        ),
        // A licence for a legal entity: its row, the schema, and the store over any ISO 9075 database.
        .target(
            name: "Licensing SQL",
            dependencies: [
                .target(name: "Licensing"),
                .product(name: "SQL", package: "sql"),
                .product(name: "SQL Macros", package: "sql"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Time", package: "time"),
            ]
        ),
        .target(
            name: "Licensing Schema",
            dependencies: [
                .product(name: "ISO 9075 Call-Level Interface", package: "iso-9075"),
                .product(name: "SQL", package: "sql"),
                .product(name: "SQL Macros", package: "sql"),
                .product(name: "SQL Migrations", package: "sql"),
            ],
            exclude: ["Migrations.lock"]
        ),
        .target(
            name: "Licensing Store",
            dependencies: [
                .target(name: "Licensing"),
                .target(name: "Licensing SQL"),
                .product(name: "ISO 9075 Call-Level Interface", package: "iso-9075"),
                .product(name: "SQL", package: "sql"),
                .product(name: "SQL Macros", package: "sql"),
            ]
        ),
        // The payment provider's contract over Stripe Checkout, through http-client.
        .target(
            name: "Licensing Checkout",
            dependencies: [
                .target(name: "Licensing"),
                .product(name: "HTTP", package: "http-router"),
                .product(name: "HTTP Client", package: "http-client"),
                .product(name: "HTTP Client Interface", package: "http-client"),
                .product(name: "JSON", package: "json"),
                .product(name: "IETF RFC 3986", package: "ietf-rfc-3986"),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110"),
                .product(name: "Stripe", package: "stripe"),
                .product(name: "Stripe HTTP Client", package: "stripe"),
                .product(name: "Time", package: "time"),
            ]
        ),
        // The sale of a licence to a legal entity, over the store and the payment provider.
        .target(
            name: "Licensing Sale",
            dependencies: [
                .target(name: "Licensing"),
                .product(name: "Time", package: "time"),
            ]
        ),
        .testTarget(
            name: "Licensing Schema Tests",
            dependencies: [
                .target(name: "Licensing Schema"),
                .product(name: "SQL", package: "sql"),
                .product(name: "SQL Migrations", package: "sql"),
                .product(name: "SQL Test Support", package: "sql"),
                .product(name: "SQLite", package: "sqlite"),
                .product(name: "ISO 9075 Information Schema", package: "iso-9075"),
            ],
            exclude: ["__Snapshots__"]
        ),
        .testTarget(
            name: "Licensing Sale Tests",
            dependencies: [
                .target(name: "Licensing"),
                .target(name: "Licensing Schema"),
                .target(name: "Licensing Store"),
                .target(name: "Licensing Sale"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Time", package: "time"),
                .product(name: "SQLite", package: "sqlite"),
                .product(name: "SQL Migrations", package: "sql"),
            ]
        ),
        .testTarget(
            name: "Licensing Checkout Tests",
            dependencies: [
                .product(name: "Stripe Test Support", package: "stripe"),
                .product(name: "Time", package: "time"),
                .product(name: "Interface", package: "interface"),
                .product(name: "Interface Test Support", package: "interface"),
                .product(name: "HTTP Router", package: "http-router"),
                .target(name: "Licensing"),
                .target(name: "Licensing Schema"),
                .target(name: "Licensing Store"),
                .target(name: "Licensing Checkout"),
                .target(name: "Licensing Sale"),
                .product(name: "Stripe", package: "stripe"),
                .product(name: "Byte", package: "byte"),
                .product(name: "HTTP", package: "http-router"),
                .product(name: "HTTP Client", package: "http-client"),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110"),
                .product(name: "SQLite", package: "sqlite"),
                .product(name: "SQL Migrations", package: "sql"),
            ]
        ),
        .testTarget(
            name: "Licensing Tests",
            dependencies: [
                .target(name: "Licensing"),
                .product(name: "ASCII", package: "ascii"),
                .product(name: "Byte", package: "byte"),
                .product(name: "Crypto", package: "swift-crypto"),
                .product(name: "ISO 8601", package: "iso-8601"),
                .product(name: "IETF RFC 3986", package: "ietf-rfc-3986"),
                .product(name: "IETF RFC 4648", package: "ietf-rfc-4648"),
                .product(name: "IETF RFC 8259", package: "ietf-rfc-8259"),
                .product(name: "Time", package: "time"),
                .product(name: "Email", package: "email"),
                .product(name: "IETF RFC 6531", package: "ietf-rfc-6531"),
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro].contains(target.type) {
    target.swiftSettings =
        (target.swiftSettings ?? []) + [
            .strictMemorySafety(),
            .enableUpcomingFeature("ExistentialAny"),
            .enableUpcomingFeature("InternalImportsByDefault"),
            .enableUpcomingFeature("MemberImportVisibility"),
            .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            .enableUpcomingFeature("InferIsolatedConformances"),
            .enableExperimentalFeature("Lifetimes"),
            .treatAllWarnings(as: .error),
        ]
}
