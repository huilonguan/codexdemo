import fs from "node:fs";
import path from "node:path";
import { pool } from "../db/pool";

async function run(): Promise<void> {
  const rootDir = path.resolve(__dirname, "../..");
  const schemaPath = path.join(rootDir, "db", "schema.sql");
  const seedPath = path.join(rootDir, "db", "seed.sql");
  const schemaSql = fs.readFileSync(schemaPath, "utf-8");
  const seedSql = fs.readFileSync(seedPath, "utf-8");

  const client = await pool.connect();
  try {
    await client.query("BEGIN");
    await client.query(schemaSql);
    await client.query(seedSql);
    await client.query("COMMIT");
    // eslint-disable-next-line no-console
    console.log("[db:init] schema + seed done");
  } catch (error) {
    await client.query("ROLLBACK");
    throw error;
  } finally {
    client.release();
    await pool.end();
  }
}

run().catch((error) => {
  // eslint-disable-next-line no-console
  console.error("[db:init] failed:", error);
  process.exit(1);
});
