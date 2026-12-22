public import ECMA_427
public import Version

extension ECMA.`427`.PURL {
    public init?(checkout location: Swift.String, version: Version.Opaque?) {
        guard location.hasPrefix("https://") else { return nil }
        var parts = location.dropFirst("https://".count).split(separator: "/").map(Swift.String.init)
        guard parts.count > 1, let last = parts.popLast() else { return nil }
        let name = last.hasSuffix(".git") ? Swift.String(last.dropLast(".git".count)) : last
        do throws(ECMA.`427`.Error) {
            try self.init(type: "swift", namespace: parts, name: name, version: version)
        } catch {
            return nil
        }
    }
}
