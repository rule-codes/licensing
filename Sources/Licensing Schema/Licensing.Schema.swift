public import ISO_9075_3
public import SQL
import SQL_Macros
public import SQL_Migrations

extension Licensing {

    public enum Schema {}
}

extension Licensing.Schema {
    public static func migrator<Database: ISO.`9075`.`3`.Database>() -> SQL.Migrator<Database> {
        var migrator = SQL.Migrator<Database>()
        migrator.register("Grants") { (connection: borrowing Database.Connection) throws(ISO.`9075`.`3`.Error) in
            _ = try connection.execute(
                #sql(
                    """
                    CREATE TABLE "grants" (
                        "payment" TEXT NOT NULL PRIMARY KEY,
                        "number" TEXT NOT NULL,
                        "licensee" TEXT NOT NULL,
                        "email" TEXT NOT NULL,
                        "plan" TEXT NOT NULL,
                        "term" TEXT NOT NULL,
                        "amount" BIGINT NOT NULL,
                        "currency" TEXT NOT NULL,
                        "since" BIGINT NOT NULL,
                        "subscription" TEXT,
                        "test" BOOLEAN NOT NULL,
                        "scope" TEXT,
                        "until" BIGINT,
                        "dependencies" TEXT NOT NULL DEFAULT '',
                        "mailed" BIGINT,
                        "ended" BIGINT
                    )
                    """,
                    as: Void.self
                ).query
            )
            _ = try connection.execute(
                #sql(
                    """
                    CREATE INDEX "grantsBySubscription" ON "grants" ("subscription")
                    """,
                    as: Void.self
                ).query
            )
            _ = try connection.execute(
                #sql(
                    """
                    CREATE INDEX "grantsByEmail" ON "grants" ("email")
                    """,
                    as: Void.self
                ).query
            )
        }
        migrator.register("Receipts") { (connection: borrowing Database.Connection) throws(ISO.`9075`.`3`.Error) in
            _ = try connection.execute(
                #sql(
                    """
                    CREATE TABLE "receipts" (
                        "id" TEXT NOT NULL PRIMARY KEY,
                        "payment" TEXT,
                        "subscription" TEXT,
                        "amount" BIGINT NOT NULL,
                        "tax" BIGINT NOT NULL,
                        "currency" TEXT NOT NULL,
                        "moment" BIGINT NOT NULL,
                        "test" BOOLEAN NOT NULL
                    )
                    """,
                    as: Void.self
                ).query
            )
        }
        migrator.register("Grant holders") { (connection: borrowing Database.Connection) throws(ISO.`9075`.`3`.Error) in
            _ = try connection.execute(#sql(#"ALTER TABLE "grants" ADD COLUMN "holder" TEXT"#, as: Void.self).query)
            _ = try connection.execute(#sql(#"ALTER TABLE "grants" ADD COLUMN "customer" TEXT"#, as: Void.self).query)
            _ = try connection.execute(#sql(#"CREATE INDEX "grantsByHolder" ON "grants" ("holder")"#, as: Void.self).query)
        }
        migrator.register("Grant reminders") { (connection: borrowing Database.Connection) throws(ISO.`9075`.`3`.Error) in
            _ = try connection.execute(#sql(#"ALTER TABLE "grants" ADD COLUMN "reminded" BIGINT"#, as: Void.self).query)
        }
        migrator.register("Subscriptions") { (connection: borrowing Database.Connection) throws(ISO.`9075`.`3`.Error) in
            _ = try connection.execute(
                #sql(
                    """
                    CREATE TABLE "subscriptions" (
                        "id" TEXT NOT NULL PRIMARY KEY,
                        "holder" TEXT NOT NULL,
                        "customer" TEXT NOT NULL,
                        "price" TEXT NOT NULL,
                        "since" BIGINT NOT NULL,
                        "test" BOOLEAN NOT NULL,
                        "until" BIGINT,
                        "opened" BIGINT,
                        "closed" BIGINT
                    )
                    """,
                    as: Void.self
                ).query
            )
            _ = try connection.execute(#sql(#"CREATE INDEX "subscriptionsByHolder" ON "subscriptions" ("holder")"#, as: Void.self).query)
            _ = try connection.execute(
                #sql(
                    """
                    CREATE TABLE "usage" (
                        "holder" TEXT NOT NULL,
                        "day" BIGINT NOT NULL,
                        "units" BIGINT NOT NULL,
                        "subscription" TEXT NOT NULL,
                        "customer" TEXT NOT NULL,
                        "sent" BIGINT,
                        PRIMARY KEY ("holder", "day")
                    )
                    """,
                    as: Void.self
                ).query
            )
        }
        migrator.register("Receipt fees") { (connection: borrowing Database.Connection) throws(ISO.`9075`.`3`.Error) in
            _ = try connection.execute(#sql(#"ALTER TABLE "receipts" ADD COLUMN "fee" BIGINT NOT NULL DEFAULT 0"#, as: Void.self).query)
        }
        migrator.register("Payouts and refunds") { (connection: borrowing Database.Connection) throws(ISO.`9075`.`3`.Error) in
            _ = try connection.execute(
                #sql(
                    """
                    CREATE TABLE "payouts" (
                        "creator" TEXT NOT NULL,
                        "starts" BIGINT NOT NULL,
                        "ends" BIGINT NOT NULL,
                        "currency" TEXT NOT NULL,
                        "test" BOOLEAN NOT NULL,
                        "amount" BIGINT NOT NULL,
                        "reference" TEXT NOT NULL,
                        "paid" BIGINT NOT NULL,
                        PRIMARY KEY ("creator", "starts", "ends", "currency", "test")
                    )
                    """,
                    as: Void.self
                ).query
            )
            _ = try connection.execute(
                #sql(
                    """
                    CREATE TABLE "refunds" (
                        "id" TEXT NOT NULL PRIMARY KEY,
                        "receipt" TEXT NOT NULL,
                        "amount" BIGINT NOT NULL,
                        "tax" BIGINT NOT NULL,
                        "currency" TEXT NOT NULL,
                        "moment" BIGINT NOT NULL,
                        "test" BOOLEAN NOT NULL
                    )
                    """,
                    as: Void.self
                ).query
            )
        }
        migrator.register("Receipt intents") { (connection: borrowing Database.Connection) throws(ISO.`9075`.`3`.Error) in
            _ = try connection.execute(#sql(#"ALTER TABLE "receipts" ADD COLUMN "intent" TEXT"#, as: Void.self).query)
            _ = try connection.execute(#sql(#"CREATE INDEX "receiptsByIntent" ON "receipts" ("intent")"#, as: Void.self).query)
        }
        migrator.register("Receipt dependencies") { (connection: borrowing Database.Connection) throws(ISO.`9075`.`3`.Error) in
            _ = try connection.execute(#sql(#"ALTER TABLE "receipts" ADD COLUMN "dependencies" TEXT"#, as: Void.self).query)
            _ = try connection.execute(#sql(#"ALTER TABLE "receipts" ADD COLUMN "divided" BIGINT"#, as: Void.self).query)
            _ = try connection.execute(
                #sql(
                    """
                    UPDATE "receipts" SET "dependencies" = (
                        SELECT "grants"."dependencies" FROM "grants"
                        WHERE ("grants"."payment" = "receipts"."payment" OR "grants"."subscription" = "receipts"."subscription")
                            AND "grants"."dependencies" <> ''
                        ORDER BY "grants"."payment" LIMIT 1
                    )
                    """,
                    as: Void.self
                ).query
            )
            _ = try connection.execute(#sql(#"UPDATE "receipts" SET "divided" = "moment" WHERE "dependencies" IS NOT NULL"#, as: Void.self).query)
        }
        migrator.register("Payment rhythms") { (connection: borrowing Database.Connection) throws(ISO.`9075`.`3`.Error) in
            _ = try connection.execute(
                #sql(
                    """
                    CREATE TABLE "rhythms" (
                        "creator" TEXT NOT NULL,
                        "since" BIGINT NOT NULL,
                        "rhythm" TEXT NOT NULL,
                        PRIMARY KEY ("creator", "since")
                    )
                    """,
                    as: Void.self
                ).query
            )
        }
        migrator.register("Grant registrants") { (connection: borrowing Database.Connection) throws(ISO.`9075`.`3`.Error) in
            _ = try connection.execute(#sql(#"ALTER TABLE "grants" ADD COLUMN "registrant" TEXT"#, as: Void.self).query)
        }
        migrator.register("Running subscriptions") { (connection: borrowing Database.Connection) throws(ISO.`9075`.`3`.Error) in
            _ = try connection.execute(
                #sql(#"CREATE INDEX "subscriptionsRunning" ON "subscriptions" ("price", "id") WHERE "until" IS NULL"#, as: Void.self).query
            )
        }
        return migrator
    }

    public static func migrate<Database: ISO.`9075`.`3`.Database>(_ database: Database) async throws(SQL.Migrator<Database>.Error) {
        try await migrator().migrate(database)
    }
}
