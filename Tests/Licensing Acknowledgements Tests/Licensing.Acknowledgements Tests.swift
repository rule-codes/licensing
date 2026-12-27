import ECMA_424
import ECMA_427
import Licensing_Acknowledgements
import Testing
import Version

@Suite
struct `Licensing.Acknowledgements Tests` {
    typealias Identity = Package.Dependency.Evaluation.Identity

    static func id(_ text: String) -> Identity { .init(_unchecked: text) }

    @Test
    func `a license file says which license it grants`() {
        typealias License = Licensing.Acknowledgements.License
        #expect(License(text: "                                 Apache License\n                           Version 2.0, January 2004") == .apache2)
        #expect(License(text: "MIT License\n\nPermission is hereby granted, free of charge, to any person") == .mit)
        #expect(License(text: "Redistribution and use in source and binary forms, with or without") == .bsd)
        #expect(License(text: "All rights redirect.") == .unrecognized)
    }

    @Test
    func `each license text appears once under the packages it covers, then each package's NOTICE texts`() {
        let notices = Licensing.Acknowledgements(
            name: "Example",
            entries: [
                .init(identity: Self.id("tca26"), license: .pending("why"), licenses: []),
                .init(identity: Self.id("swift-nio"), license: .apache2, licenses: ["Apache License\nVersion 2.0"], notices: ["NOTICE: swift-nio"]),
                .init(identity: Self.id("sparkle"), license: .mit, licenses: ["Copyright Sparkle\nPermission is hereby granted, free of charge"]),
                .init(identity: Self.id("swift-log"), license: .apache2, licenses: ["Apache License\n  Version 2.0"], notices: ["NOTICE: swift-log"]),
                .init(identity: Self.id("mystery"), license: .missing, licenses: []),
            ]
        )
        #expect(
            notices.text == """
                Example includes the following open-source software.

                == mystery — license unknown

                == sparkle — MIT License

                Copyright Sparkle
                Permission is hereby granted, free of charge

                == swift-log — Apache License 2.0
                == swift-nio — Apache License 2.0

                Apache License
                  Version 2.0

                == tca26 — license not yet published

                NOTICE files

                == swift-log

                NOTICE: swift-log

                == swift-nio

                NOTICE: swift-nio

                """
        )
        #expect(notices.failures == ["mystery has no license file"])
        #expect(notices.page.contains("<pre class=\"acknowledgements\">\nExample includes"))
    }

    @Test
    func `the page escapes what HTML would read as markup`() {
        let notices = Licensing.Acknowledgements(
            name: "Example",
            entries: [.init(identity: Self.id("a"), license: .mit, licenses: ["<b> & </b>"])]
        )
        #expect(notices.page.contains("&lt;b&gt; &amp; &lt;/b&gt;"))
    }

    @Test
    func `the escaped text alone is what the page holds between its tags`() {
        let notices = Licensing.Acknowledgements(
            name: "Example",
            entries: [.init(identity: Self.id("a"), license: .mit, licenses: ["<b>"])]
        )
        #expect(notices.html.contains("&lt;b&gt;"))
        #expect(!notices.html.hasPrefix("---"))
        #expect(notices.page.contains("<pre class=\"acknowledgements\">\n\(notices.html)</pre>"))
    }

    @Test
    func `the bill of materials lists each shipped package as a CycloneDX component, with its version and licence`() throws {
        let notices = Licensing.Acknowledgements(
            name: "Ex\"ample",
            entries: [
                .init(
                    identity: Self.id("swift-log"),
                    purl: ECMA.`427`.PURL(checkout: "https://github.com/apple/swift-log.git", version: Version.Opaque("1.6.0")),
                    license: .apache2,
                    licenses: ["Apache License\nVersion 2.0"]
                ),
                .init(identity: Self.id("sparkle"), license: .bsd, licenses: []),
                .init(identity: Self.id("mystery"), license: .missing, licenses: []),
            ]
        )
        #expect(
            try notices.sbom() == """
                {
                  "bomFormat": "CycloneDX",
                  "specVersion": "1.7",
                  "version": 1,
                  "metadata": {
                    "component": {
                      "type": "application",
                      "name": "Ex\\"ample"
                    }
                  },
                  "components": [
                    {
                      "type": "library",
                      "bom-ref": "mystery",
                      "name": "mystery"
                    },
                    {
                      "type": "library",
                      "bom-ref": "sparkle",
                      "name": "sparkle",
                      "licenses": [
                        {
                          "license": {
                            "name": "BSD License"
                          }
                        }
                      ]
                    },
                    {
                      "type": "library",
                      "bom-ref": "swift-log",
                      "name": "swift-log",
                      "version": "1.6.0",
                      "licenses": [
                        {
                          "license": {
                            "id": "Apache-2.0"
                          }
                        }
                      ],
                      "purl": "pkg:swift/github.com/apple/swift-log@1.6.0"
                    }
                  ]
                }

                """
        )
        #expect(try ECMA.`424`.BOM(json: notices.bom().json) == notices.bom())
    }

    @Test
    func `only a checkout from an https address has a package URL`() {
        #expect(ECMA.`427`.PURL(checkout: "https://github.com/rule-codes/path", version: nil)?.description == "pkg:swift/github.com/rule-codes/path")
        #expect(ECMA.`427`.PURL(checkout: "../path", version: nil) == nil)
        #expect(ECMA.`427`.PURL(checkout: "https://example.com", version: nil) == nil)
    }

    @Test
    func `a licence that nobody recognizes is named as a failure and written by name, an MIT licence by its identifier`() throws {
        let notices = Licensing.Acknowledgements(
            name: "Example",
            entries: [
                .init(identity: Self.id("odd"), license: .unrecognized, licenses: ["All rights redirect."]),
                .init(identity: Self.id("sparkle"), license: .mit, licenses: []),
            ]
        )
        #expect(notices.failures == ["odd's license is not recognized"])
        #expect(notices.text.contains("== odd — license not recognized\n"))
        #expect(try notices.bom().components.map(\.licenses) == [[.license(.init(.name("license not recognized")))], [.license(.init(.spdx("MIT")))]])
    }

    @Test
    func `a checkout without a name has no package URL`() {
        #expect(ECMA.`427`.PURL(checkout: "https://github.com/.git", version: nil) == nil)
    }
}
