import { Router } from "express";
import { z } from "zod";
import { pool } from "../db/pool";
import { requireAuth, type AuthRequest } from "../middleware/auth";
import { filterSensitive } from "../services/sensitiveFilter";
import { ApiError, asyncHandler, ok } from "../utils/http";

const router = Router();

router.get(
  "/activities/:id/messages",
  requireAuth,
  asyncHandler(async (req: AuthRequest, res) => {
    const activityId = z.coerce.number().int().positive().parse(req.params.id);
    const beforeId = req.query.beforeId ? z.coerce.number().int().positive().parse(req.query.beforeId) : null;
    const limit = z.coerce.number().int().min(1).max(100).parse(req.query.limit ?? 30);

    const member = await pool.query(
      `SELECT 1 FROM activity_participants
       WHERE activity_id = $1 AND user_id = $2 AND status = 'APPROVED'`,
      [activityId, req.userId]
    );
    if (member.rowCount === 0) {
      throw new ApiError(403, "未加入活动，无法查看群聊");
    }

    const result = await pool.query(
      `SELECT m.id, m.activity_id, m.sender_id, u.nickname AS sender_nickname, u.avatar_url AS sender_avatar_url,
              m.msg_type, m.content_filtered, m.created_at
       FROM messages m
       JOIN users u ON u.id = m.sender_id
       WHERE m.activity_id = $1
         AND ($2::bigint IS NULL OR m.id < $2)
       ORDER BY m.id DESC
       LIMIT $3`,
      [activityId, beforeId, limit]
    );

    ok(res, result.rows.reverse());
  })
);

router.post(
  "/activities/:id/messages",
  requireAuth,
  asyncHandler(async (req: AuthRequest, res) => {
    const activityId = z.coerce.number().int().positive().parse(req.params.id);
    const content = z.string().trim().min(1).max(500).parse(req.body.content);

    const member = await pool.query(
      `SELECT 1 FROM activity_participants
       WHERE activity_id = $1 AND user_id = $2 AND status = 'APPROVED'`,
      [activityId, req.userId]
    );
    if (member.rowCount === 0) {
      throw new ApiError(403, "未加入活动，不能发言");
    }

    const filtered = filterSensitive(content);
    const result = await pool.query(
      `INSERT INTO messages(activity_id, sender_id, msg_type, content, content_filtered)
       VALUES ($1, $2, 1, $3, $4)
       RETURNING id, activity_id, sender_id, msg_type, content_filtered, created_at`,
      [activityId, req.userId, content, filtered.masked]
    );

    res.status(201);
    ok(res, result.rows[0], "发送成功");
  })
);

export default router;
