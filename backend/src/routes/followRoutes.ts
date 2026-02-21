import { Router } from "express";
import { z } from "zod";
import { pool } from "../db/pool";
import { requireAuth, type AuthRequest } from "../middleware/auth";
import { asyncHandler, ok } from "../utils/http";

const router = Router();

router.post(
  "/follows/type/:activityTypeId",
  requireAuth,
  asyncHandler(async (req: AuthRequest, res) => {
    const activityTypeId = z.coerce.number().int().positive().parse(req.params.activityTypeId);
    await pool.query(
      `INSERT INTO follows(user_id, follow_type, activity_type_id)
       VALUES ($1, 1, $2)
       ON CONFLICT (user_id, activity_type_id) WHERE follow_type = 1
       DO NOTHING`,
      [req.userId, activityTypeId]
    );

    ok(res, { followed: true });
  })
);

router.delete(
  "/follows/type/:activityTypeId",
  requireAuth,
  asyncHandler(async (req: AuthRequest, res) => {
    const activityTypeId = z.coerce.number().int().positive().parse(req.params.activityTypeId);
    await pool.query(
      `DELETE FROM follows
       WHERE user_id = $1 AND follow_type = 1 AND activity_type_id = $2`,
      [req.userId, activityTypeId]
    );

    ok(res, { followed: false });
  })
);

router.get(
  "/follows",
  requireAuth,
  asyncHandler(async (req: AuthRequest, res) => {
    const result = await pool.query(
      `SELECT f.id, f.follow_type, f.activity_type_id, at.name AS activity_type_name, f.city, f.radius_km, f.created_at
       FROM follows f
       LEFT JOIN activity_types at ON at.id = f.activity_type_id
       WHERE f.user_id = $1
       ORDER BY f.created_at DESC`,
      [req.userId]
    );
    ok(res, result.rows);
  })
);

export default router;
