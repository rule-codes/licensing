import Foundation
import ISO_9075_Information_Schema
import Licensing_Schema
import SQL
import SQL_Migrations
import SQL_Test_Support
import SQLite
import Testing

@Suite struct `Licensing_Schema Tests` {
    static let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

    @Test func `the lock names every migration in the order it runs, and none has changed since`() async throws {
        let locked = try String(contentsOf: Self.root.appendingPathComponent("Sources/Licensing Schema/Migrations.lock"), encoding: .utf8)
        let migrator: SQL.Migrator<SQL.Recording> = Licensing_Schema.migrator()
        let violations = try await Laws.violations(of: migrator, locked: locked)
        let lock = try await Laws.lock(of: migrator)
        #expect(violations.isEmpty, "Migrations.lock should read:\n\(lock)")
    }

    @Test func `a fresh SQLite database holds the recorded schema`() async throws {
        let database = try SQLite.Database()
        try await Licensing_Schema.migrate(database)
        let schema = try await database.schema()
        let snapshot = Self.root.appendingPathComponent("Tests/Licensing Schema Tests/__Snapshots__/schema.txt")
        let recorded = try String(contentsOf: snapshot, encoding: .utf8)
        let violations = Laws.violations(of: schema, snapshot: recorded, ignoring: ["_sql_migrations"])
        if !violations.isEmpty {
            try ISO.`9075`.Schema(tables: schema.tables.filter { $0.name != "_sql_migrations" }).description.write(to: snapshot, atomically: true, encoding: .utf8)
        }
        #expect(violations.isEmpty, "the schema changed: __Snapshots__/schema.txt is re-recorded; commit it")
    }
}
