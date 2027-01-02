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
        .library(name: "Licensing API", targets: ["Licensing API"]),
        .library(name: "Licensing Shop", targets: ["Licensing Shop"]),
        .library(name: "Licensing Test Support", targets: ["Licensing Test Support"]),
    ],
    traits: [
        .trait(name: "API", description: "Licensing API: the route and the reply of each call of Licensing.Client, over http-router"),
        .trait(name: "Shop", description: "Licensing Shop: a licence by email for each purchase, with its pages and commands, over mail and http-server"),
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/ietf-rfc-8032", branch: "main"),
        .package(url: "https://github.com/rule-codes/keychain", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-6531", branch: "main"),
        .package(url: "https://github.com/rule-codes/iso-4217", branch: "main"),
        .package(url: "https://github.com/rule-codes/iso-8601-1", branch: "main"),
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
        .package(url: "https://github.com/rule-codes/sql", branch: "main", traits: ["Interface"]),
        .package(url: "https://github.com/rule-codes/iso-9075-2", branch: "main"),
        .package(url: "https://github.com/rule-codes/iso-9075-3", branch: "main", traits: ["Interface"]),
        .package(url: "https://github.com/rule-codes/iso-9075-11", branch: "main"),
        .package(url: "https://github.com/rule-codes/sqlite", branch: "main", traits: ["SQL"]),
        .package(url: "https://github.com/rule-codes/json", branch: "main", traits: ["Macros"]),
        .package(url: "https://github.com/rule-codes/http", branch: "main"),
        .package(url: "https://github.com/rule-codes/coder", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-9110", branch: "main"),
        .package(
            url: "https://github.com/rule-codes/http-router",
            branch: "main",
            traits: [
                .defaults,
                .trait(name: "Interface", condition: .when(traits: ["API"])),
                .trait(name: "Either", condition: .when(traits: ["API"])),
                .trait(name: "JSON", condition: .when(traits: ["API"])),
            ]
        ),
        .package(
            url: "https://github.com/rule-codes/http-client",
            branch: "main",
            traits: [.defaults, .trait(name: "Interface", condition: .when(traits: ["API"]))]
        ),
        .package(url: "https://github.com/rule-codes/product", branch: "main", traits: ["Macro"]),
        .package(url: "https://github.com/rule-codes/package", branch: "main"),
        .package(url: "https://github.com/rule-codes/package-manager", branch: "main"),
        .package(url: "https://github.com/rule-codes/ecma-424", branch: "main"),
        .package(url: "https://github.com/rule-codes/ecma-427", branch: "main"),
        .package(url: "https://github.com/rule-codes/version", branch: "main"),
        .package(url: "https://github.com/rule-codes/mail", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-5322", branch: "main"),
        .package(url: "https://github.com/rule-codes/http-server", branch: "main"),
        .package(url: "https://github.com/rule-codes/css", branch: "main"),
        .package(url: "https://github.com/rule-codes/whatwg-url", branch: "main"),
        .package(url: "https://github.com/rule-codes/html", branch: "main", traits: [.defaults, .trait(name: "CSS", condition: .when(traits: ["Shop"]))]),
        .package(url: "https://github.com/rule-codes/email-html", branch: "main", traits: [.defaults, .trait(name: "EmailHTMLRendering", condition: .when(traits: ["Shop"]))]),
        .package(url: "https://github.com/rule-codes/standard-library-extensions", branch: "main"),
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
                .product(name: "JSON Macros", package: "json"),
                .product(name: "Email", package: "email"),
                .product(name: "ISO 8601-1", package: "iso-8601-1"),
                .product(name: "IETF RFC 3986", package: "ietf-rfc-3986"),
                .product(name: "IETF RFC 4648", package: "ietf-rfc-4648"),
                .product(name: "IETF RFC 6531", package: "ietf-rfc-6531"),
                .product(name: "IETF RFC 8259", package: "ietf-rfc-8259"),
                .product(name: "Time", package: "time"),
                .product(name: "ISO 4217", package: "iso-4217"),
                .product(name: "Package", package: "package"),
                .product(name: "Coder", package: "coder"),
                .product(name: "Version", package: "version"),
                .product(name: "Product Macro", package: "product"),
            ]
        ),
        .target(
            name: "Licensing Keychain",
            dependencies: [
                .target(name: "Licensing"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Keychain Security", package: "keychain"),
                .product(name: "File System", package: "file-system"),
                .product(name: "Path", package: "path"),
                .product(name: "Time", package: "time"),
                .product(name: "Package", package: "package"),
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
                .product(name: "ISO 4217", package: "iso-4217"),
                .product(name: "ISO 9075-2", package: "iso-9075-2"),
            ]
        ),
        .target(
            name: "Licensing Schema",
            dependencies: [
                .target(name: "Licensing"),
                .product(name: "ISO 9075-3", package: "iso-9075-3"),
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
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "ISO 8601-1", package: "iso-8601-1"),
                .product(name: "ISO 9075-3", package: "iso-9075-3"),
                .product(name: "SQL", package: "sql"),
                .product(name: "SQL Interface", package: "sql"),
                .product(name: "Time", package: "time"),
            ]
        ),
        // The sale of a licence to a legal entity, over the store and the payment provider.
        .target(
            name: "Licensing Sale",
            dependencies: [
                .target(name: "Licensing"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "ISO 8601-1", package: "iso-8601-1"),
                .product(name: "Time", package: "time"),
                .product(name: "Product Macro", package: "product"),
            ]
        ),
        // The open-source software a product ships, from its package graph, with the texts it must carry.
        .target(
            name: "Licensing Acknowledgements",
            dependencies: [
                .target(name: "Licensing"),
                .product(name: "Byte", package: "byte"),
                .product(name: "ECMA 424", package: "ecma-424"),
                .product(name: "ECMA 427", package: "ecma-427"),
                .product(name: "IETF RFC 8259", package: "ietf-rfc-8259"),
                .product(name: "Package Manager Model", package: "package-manager"),
                .product(name: "Version", package: "version"),
                .product(name: "Product Macro", package: "product"),
            ]
        ),
        // Each call of Licensing.Client as a route over HTTP, and the reply that comes back.
        .target(
            name: "Licensing API",
            dependencies: [
                .target(name: "Licensing"),
                .product(name: "HTTP", package: "http", condition: .when(traits: ["API"])),
                .product(name: "HTTP Router", package: "http-router", condition: .when(traits: ["API"])),
                .product(name: "HTTP Router Interface", package: "http-router", condition: .when(traits: ["API"])),
                .product(name: "HTTP Router JSON", package: "http-router", condition: .when(traits: ["API"])),
                .product(name: "Coder", package: "coder", condition: .when(traits: ["API"])),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110", condition: .when(traits: ["API"])),
                .product(name: "Package", package: "package", condition: .when(traits: ["API"])),
            ]
        ),
        // A shop that keeps no table: a paid purchase to a licence by email, with the pages and commands around it.
        .target(
            name: "Licensing Shop",
            dependencies: [
                .target(name: "Licensing"),
                .product(name: "Byte", package: "byte", condition: .when(traits: ["Shop"])),
                .product(name: "Cardinal", package: "cardinal", condition: .when(traits: ["Shop"])),
                .product(name: "CSS", package: "css", condition: .when(traits: ["Shop"])),
                .product(name: "Email", package: "email", condition: .when(traits: ["Shop"])),
                .product(name: "Email HTML Rendering", package: "email-html", condition: .when(traits: ["Shop"])),
                .product(name: "HTML", package: "html", condition: .when(traits: ["Shop"])),
                .product(name: "HTTP", package: "http", condition: .when(traits: ["Shop"])),
                .product(name: "HTTP Server", package: "http-server", condition: .when(traits: ["Shop"])),
                .product(name: "IETF RFC 3986", package: "ietf-rfc-3986", condition: .when(traits: ["Shop"])),
                .product(name: "IETF RFC 5322", package: "ietf-rfc-5322", condition: .when(traits: ["Shop"])),
                .product(name: "IETF RFC 8032", package: "ietf-rfc-8032", condition: .when(traits: ["Shop"])),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110", condition: .when(traits: ["Shop"])),
                .product(name: "Interface", package: "interface", condition: .when(traits: ["Shop"])),
                .product(name: "ISO 8601-1", package: "iso-8601-1", condition: .when(traits: ["Shop"])),
                .product(name: "Mail", package: "mail", condition: .when(traits: ["Shop"])),
                .product(name: "Package", package: "package", condition: .when(traits: ["Shop"])),
                .product(name: "Time", package: "time", condition: .when(traits: ["Shop"])),
                .product(name: "WHATWG URL Form Encoding", package: "whatwg-url", condition: .when(traits: ["Shop"])),
                .product(name: "Product Macro", package: "product", condition: .when(traits: ["Shop"])),
            ]
        ),
        .target(
            name: "Licensing Test Support",
            dependencies: [
                .target(name: "Licensing"),
                .target(name: "Licensing Shop"),
                .product(name: "Package", package: "package"),
            ]
        ),
        .testTarget(
            name: "Licensing Shop Tests",
            dependencies: [
                .target(name: "Licensing"),
                .target(name: "Licensing Test Support"),
                .target(name: "Licensing Shop"),
                .product(name: "Byte", package: "byte", condition: .when(traits: ["Shop"])),
                .product(name: "Cardinal", package: "cardinal", condition: .when(traits: ["Shop"])),
                .product(name: "Email", package: "email", condition: .when(traits: ["Shop"])),
                .product(name: "HTML", package: "html", condition: .when(traits: ["Shop"])),
                .product(name: "HTTP", package: "http", condition: .when(traits: ["Shop"])),
                .product(name: "IETF RFC 3986", package: "ietf-rfc-3986", condition: .when(traits: ["Shop"])),
                .product(name: "IETF RFC 8032", package: "ietf-rfc-8032", condition: .when(traits: ["Shop"])),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110", condition: .when(traits: ["Shop"])),
                .product(name: "ISO 8601-1", package: "iso-8601-1", condition: .when(traits: ["Shop"])),
                .product(name: "Mail", package: "mail", condition: .when(traits: ["Shop"])),
                .product(name: "Package", package: "package", condition: .when(traits: ["Shop"])),
                .product(name: "Time", package: "time", condition: .when(traits: ["Shop"])),
                .product(name: "Version", package: "version", condition: .when(traits: ["Shop"])),
            ]
        ),
        .testTarget(
            name: "Licensing API Tests",
            dependencies: [
                .target(name: "Licensing"),
                .target(name: "Licensing Test Support"),
                .target(name: "Licensing API"),
                .product(name: "HTTP", package: "http", condition: .when(traits: ["API"])),
                .product(name: "HTTP Client", package: "http-client", condition: .when(traits: ["API"])),
                .product(name: "HTTP Client Interface", package: "http-client", condition: .when(traits: ["API"])),
                .product(name: "HTTP Router", package: "http-router", condition: .when(traits: ["API"])),
                .product(name: "HTTP Router Interface", package: "http-router", condition: .when(traits: ["API"])),
                .product(name: "Byte", package: "byte", condition: .when(traits: ["API"])),
                .product(name: "IETF RFC 3986", package: "ietf-rfc-3986", condition: .when(traits: ["API"])),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110", condition: .when(traits: ["API"])),
                .product(name: "Standard Library Extensions Test Support", package: "standard-library-extensions", condition: .when(traits: ["API"])),
            ]
        ),
        .testTarget(
            name: "Licensing Acknowledgements Tests",
            dependencies: [
                .target(name: "Licensing Acknowledgements"),
                .product(name: "ECMA 424", package: "ecma-424"),
                .product(name: "ECMA 427", package: "ecma-427"),
                .product(name: "Version", package: "version"),
            ]
        ),
        .testTarget(
            name: "Licensing Schema Tests",
            dependencies: [
                .target(name: "Licensing"),
                .target(name: "Licensing SQL"),
                .target(name: "Licensing Schema"),
                .product(name: "ISO 4217", package: "iso-4217"),
                .product(name: "SQL", package: "sql"),
                .product(name: "SQL Migrations", package: "sql"),
                .product(name: "SQL Test Support", package: "sql"),
                .product(name: "SQLite", package: "sqlite"),
                .product(name: "SQLite SQL", package: "sqlite"),
                .product(name: "ISO 9075-11", package: "iso-9075-11"),
                .product(name: "ISO 9075-3", package: "iso-9075-3"),
                .product(name: "Time", package: "time"),
                .product(name: "Standard Library Extensions Test Support", package: "standard-library-extensions"),
            ]
        ),
        .testTarget(
            name: "Licensing Sale Tests",
            dependencies: [
                .target(name: "Licensing"),
                .target(name: "Licensing Test Support"),
                .target(name: "Licensing SQL"),
                .target(name: "Licensing Schema"),
                .target(name: "Licensing Store"),
                .target(name: "Licensing Sale"),
                .product(name: "ISO 4217", package: "iso-4217"),
                .product(name: "ISO 9075-2", package: "iso-9075-2"),
                .product(name: "ISO 9075-3", package: "iso-9075-3"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Time", package: "time"),
                .product(name: "SQLite", package: "sqlite"),
                .product(name: "SQLite SQL", package: "sqlite"),
                .product(name: "Standard Library Extensions Test Support", package: "standard-library-extensions"),
            ]
        ),
        .testTarget(
            name: "Licensing Tests",
            dependencies: [
                .target(name: "Licensing"),
                .target(name: "Licensing Test Support"),
                .product(name: "ISO 4217", package: "iso-4217"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "ASCII", package: "ascii"),
                .product(name: "Byte", package: "byte"),
                .product(name: "IETF RFC 8032", package: "ietf-rfc-8032"),
                .product(name: "ISO 8601-1", package: "iso-8601-1"),
                .product(name: "IETF RFC 3986", package: "ietf-rfc-3986"),
                .product(name: "IETF RFC 4648", package: "ietf-rfc-4648"),
                .product(name: "IETF RFC 8259", package: "ietf-rfc-8259"),
                .product(name: "Time", package: "time"),
                .product(name: "Email", package: "email"),
                .product(name: "IETF RFC 6531", package: "ietf-rfc-6531"),
                .product(name: "Package", package: "package"),
                .product(name: "Version", package: "version"),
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
