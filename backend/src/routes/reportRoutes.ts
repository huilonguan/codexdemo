import { Router } from "express";
import { z } from "zod";
import { pool } from "../db/pool";
import { requireAuth, type AuthRequest } from "../middleware/auth";
import { asyncHandler, ok } from "../utils/http";

const router = Router();

const reportSchema = z.object({
  targetType: z.enum(["ACTIVITY", "USER", "MESSAGE"]),
  targetId: z.number().int().positive(),
  reasonCode: z.enum(["违法", "诈骗", "骚扰", "其他"]),
  description: z.string().max(500).optional()
});

router.post(
  "/reports",
  requireAuth,
  asyncHandler(async (req: AuthRequest, res) => {
    const body = reportSchema.parse(req.body);
    const result = await pool.query(
      `INSERT INTO reports(reporter_id, target_type, target_id, reason_code, description)
       VALUES ($1, $2, $3, $4, $5)
       RETURNING id, target_type, target_id, reason_code, status, created_at`,
      [req.userId, body.targetType, body.targetId, body.reasonCode, body.description ?? null]
    );

    res.status(201);
    ok(res, result.rows[0], "举报已提交");
  })
);

export default router;
