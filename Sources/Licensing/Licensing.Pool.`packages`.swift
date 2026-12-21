import Cardinal
import JSON

extension Licensing.Pool {
    public static func packages(catalogue: Swift.String, authors: [Swift.String: Swift.String]) -> [Package]? {
        let json: JSON
        do throws(JSON.Error) {
            json = try JSON.parse(catalogue)
        } catch {
            return nil
        }
        guard let rows = json["packages"].array else { return nil }
        var packages: [Package] = []
        for row in rows {
            guard let name = Swift.String(row["name"] as JSON?), !name.isEmpty else { return nil }
            let kind = Swift.String(row["class"] as JSON?)
            packages.append(Package(name: name, weight: Package.weight(ofClass: kind), creators: creators(log: authors[name] ?? "")))
        }
        return packages.sorted { $0.name < $1.name }
    }

    public static func creators(log: Swift.String) -> [Swift.String] {
        var names: Swift.Set<Swift.String> = []
        for line in log.split(separator: "\n") {
            let name = Swift.String(line)
            if !name.allSatisfy({ $0 == " " }) { names.insert(name) }
        }
        return names.sorted()
    }
}
