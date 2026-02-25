import { Router } from "express";
import { pool } from "../db/pool";
import { asyncHandler, ok } from "../utils/http";

const router = Router();

router.get(
  "/health",
  asyncHandler(async (_req, res) => {
    try {
      const ping = await pool.query("SELECT NOW() AS now");
      ok(res, { status: "up", db: "connected", dbTime: ping.rows[0].now });
    } catch {
      ok(res, { status: "degraded", db: "disconnected" });
    }
  })
);

export default router;
