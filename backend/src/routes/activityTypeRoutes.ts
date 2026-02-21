import { Router } from "express";
import { pool } from "../db/pool";
import { asyncHandler, ok } from "../utils/http";

const router = Router();

router.get(
  "/activity-types",
  asyncHandler(async (_req, res) => {
    const result = await pool.query(
      `SELECT id, name, category, icon, status, sort_order
       FROM activity_types
       WHERE status = 1
       ORDER BY sort_order ASC, id ASC`
    );
    ok(res, result.rows);
  })
);

export default router;
