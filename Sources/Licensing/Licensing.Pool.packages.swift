import Cardinal
import JSON

extension Licensing.Pool {
    public static func packages(catalogue: Swift.String, credits: [Credit]) -> [Package]? {
        let json: JSON
        do throws(JSON.Error) {
            json = try JSON.parse(catalogue)
        } catch {
            return nil
        }
        let credited = Swift.Dictionary(grouping: credits, by: { $0.package })
        guard let rows = json["packages"].array else { return nil }
        var packages: [Package] = []
        for row in rows {
            guard let name = Swift.String(row["name"] as JSON?), !name.isEmpty else { return nil }
            let kind = Swift.String(row["class"] as JSON?)
            packages.append(Package(name: name, weight: Package.weight(ofClass: kind), creators: Swift.Set((credited[name] ?? []).map({ $0.creator })).sorted()))
        }
        return packages.sorted { $0.name < $1.name }
    }
}
