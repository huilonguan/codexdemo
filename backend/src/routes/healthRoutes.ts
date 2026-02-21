import { Router } from "express";
import { pool } from "../db/pool";
import { asyncHandler, ok } from "../utils/http";

const router = Router();

router.get(
  "/health",
  asyncHandler(async (_req, res) => {
    const ping = await pool.query("SELECT NOW() AS now");
    ok(res, { status: "up", dbTime: ping.rows[0].now });
  })
);

export default router;
