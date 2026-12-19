import Licensing_Acknowledgements
import Testing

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
    func `the bill of materials lists each shipped package as a CycloneDX component`() {
        let notices = Licensing.Acknowledgements(
            name: "Ex\"ample",
            entries: [
                .init(identity: Self.id("swift-log"), license: .apache2, licenses: ["Apache License\nVersion 2.0"]),
                .init(identity: Self.id("sparkle"), license: .mit, licenses: []),
                .init(identity: Self.id("mystery"), license: .missing, licenses: []),
            ]
        )
        #expect(
            notices.sbom == """
                {
                  "bomFormat": "CycloneDX",
                  "specVersion": "1.6",
                  "version": 1,
                  "metadata": {
                    "component": {"type": "application", "name": "Ex\\"ample"}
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
                      "licenses": [{"license": {"id": "MIT"}}]
                    },
                    {
                      "type": "library",
                      "bom-ref": "swift-log",
                      "name": "swift-log",
                      "licenses": [{"license": {"id": "Apache-2.0"}}]
                    }
                  ]
                }

                """
        )
    }
}
