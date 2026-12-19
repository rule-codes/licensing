extension Licensing.Acknowledgements {
    public var sbom: Swift.String {
        var components: [Swift.String] = []
        components.reserveCapacity(entries.count)
        for entry in entries {
            let identity = Self.quoted(entry.identity.underlying)
            var component = "    {\n      \"type\": \"library\",\n      \"bom-ref\": \"\(identity.dropFirst().dropLast())\",\n      \"name\": \(identity)"
            switch entry.license {
            case .apache2, .mit:
                let id = Self.quoted(entry.license.spdx ?? "")
                component += ",\n      \"licenses\": [{\"license\": {\"id\": \(id)}}]"

            case .bsd, .unrecognized:
                component += ",\n      \"licenses\": [{\"license\": {\"name\": \(Self.quoted(entry.license.name))}}]"

            case .missing, .pending:
                break
            }
            component += "\n    }"
            components.append(component)
        }
        let list = components.isEmpty ? "[]" : "[\n" + components.joined(separator: ",\n") + "\n  ]"
        return """
            {
              "bomFormat": "CycloneDX",
              "specVersion": "1.6",
              "version": 1,
              "metadata": {
                "component": {"type": "application", "name": \(Self.quoted(name))}
              },
              "components": \(list)
            }

            """
    }

    static func quoted(_ text: Swift.String) -> Swift.String {
        var result = "\""
        for scalar in text.unicodeScalars {
            switch scalar {
            case "\"": result += "\\\""
            case "\\": result += "\\\\"
            case "\n": result += "\\n"
            case "\r": result += "\\r"
            case "\t": result += "\\t"

            default:
                if scalar.value < 0x20 {
                    let hex = Swift.String(scalar.value, radix: 16)
                    result += "\\u" + Swift.String(repeating: "0", count: 4 - hex.count) + hex
                } else {
                    result.unicodeScalars.append(scalar)
                }
            }
        }
        return result + "\""
    }
}
