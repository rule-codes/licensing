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
        .library(name: "Licensing Keychain Foundation Integration", targets: ["Licensing Keychain Foundation Integration"]),
        .library(name: "Licensing SQL", targets: ["Licensing SQL"]),
        .library(name: "Licensing Schema", targets: ["Licensing Schema"]),
        .library(name: "Licensing Store", targets: ["Licensing Store"]),
        .library(name: "Licensing Sale", targets: ["Licensing Sale"]),
        .library(name: "Licensing Acknowledgements", targets: ["Licensing Acknowledgements"]),
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/ietf-rfc-8032", branch: "main"),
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
        .package(url: "https://github.com/rule-codes/iso-9075", branch: "main", traits: ["Interface"]),
        .package(url: "https://github.com/rule-codes/sqlite", branch: "main"),
        .package(url: "https://github.com/rule-codes/json", branch: "main"),
        .package(url: "https://github.com/rule-codes/package", branch: "main"),
        .package(url: "https://github.com/rule-codes/package-manager", branch: "main"),
    ],
    targets: [
        .target(
            name: "Licensing",
            dependencies: [
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "ASCII", package: "ascii"),
                .product(name: "Byte", package: "byte"),
                .product(name: "IETF RFC 8032", package: "ietf-rfc-8032"),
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
                .product(name: "Path", package: "path"),
                .product(name: "Time", package: "time"),
            ]
        ),
        // The install date of the running app, from Foundation, for the trial fallback of Licensing Keychain.
        .target(
            name: "Licensing Keychain Foundation Integration",
            dependencies: [
                .target(name: "Licensing"),
                .target(name: "Licensing Keychain"),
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
                .target(name: "Licensing"),
                .product(name: "ISO 9075 Call-Level Interface", package: "iso-9075"),
                .product(name: "SQL", package: "sql"),
                .product(name: "SQL Macros", package: "sql"),
                .product(name: "SQL Migrations", package: "sql"),
            ]
        ),
        .target(
            name: "Licensing Store",
            dependencies: [
                .target(name: "Licensing"),
                .target(name: "Licensing SQL"),
                .product(name: "ISO 9075 Call-Level Interface", package: "iso-9075"),
                .product(name: "SQL", package: "sql"),
                .product(name: "SQL Macros", package: "sql"),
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
        // The open-source software a product ships, from its package graph, with the texts it must carry.
        .target(
            name: "Licensing Acknowledgements",
            dependencies: [
                .target(name: "Licensing"),
                .product(name: "Package", package: "package"),
                .product(name: "Package Manager Model", package: "package-manager"),
            ]
        ),
        .testTarget(
            name: "Licensing Acknowledgements Tests",
            dependencies: [
                .target(name: "Licensing Acknowledgements"),
                .product(name: "Package", package: "package"),
                .product(name: "Package Manager Model", package: "package-manager"),
            ]
        ),
        .testTarget(
            name: "Licensing Schema Tests",
            dependencies: [
                .target(name: "Licensing"),
                .target(name: "Licensing SQL"),
                .target(name: "Licensing Schema"),
                .product(name: "SQL", package: "sql"),
                .product(name: "SQL Migrations", package: "sql"),
                .product(name: "SQL Test Support", package: "sql"),
                .product(name: "SQLite", package: "sqlite"),
                .product(name: "ISO 9075 Information Schema", package: "iso-9075"),
                .product(name: "ISO 9075 Call-Level Interface", package: "iso-9075"),
                .product(name: "Time", package: "time"),
            ]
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
            name: "Licensing Tests",
            dependencies: [
                .target(name: "Licensing"),
                .product(name: "ASCII", package: "ascii"),
                .product(name: "Byte", package: "byte"),
                .product(name: "IETF RFC 8032", package: "ietf-rfc-8032"),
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
