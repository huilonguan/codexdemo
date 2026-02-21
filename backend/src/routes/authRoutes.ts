import { Router } from "express";
import { z } from "zod";
import { pool } from "../db/pool";
import { requireAuth, type AuthRequest } from "../middleware/auth";
import { asyncHandler, ApiError, ok } from "../utils/http";
import { signUserToken } from "../utils/jwt";

const router = Router();

const phoneSchema = z
  .string()
  .trim()
  .regex(/^1\d{10}$/, "手机号格式错误");

router.post(
  "/auth/send-code",
  asyncHandler(async (req, res) => {
    const phone = phoneSchema.parse(req.body.phone);
    const code = `${Math.floor(100000 + Math.random() * 900000)}`;
    const expiresAt = new Date(Date.now() + 5 * 60 * 1000);

    await pool.query(
      `INSERT INTO sms_login_codes(phone, code, purpose, expires_at)
       VALUES ($1, $2, 'login', $3)`,
      [phone, code, expiresAt.toISOString()]
    );

    ok(res, { expireInSec: 300, debugCode: code });
  })
);

router.post(
  "/auth/login",
  asyncHandler(async (req, res) => {
    const phone = phoneSchema.parse(req.body.phone);
    const code = z.string().length(6).parse(req.body.code);

    const client = await pool.connect();
    try {
      await client.query("BEGIN");
      const codeResult = await client.query(
        `SELECT id
         FROM sms_login_codes
         WHERE phone = $1
           AND code = $2
           AND purpose = 'login'
           AND used_at IS NULL
           AND expires_at > NOW()
         ORDER BY created_at DESC
         LIMIT 1
         FOR UPDATE`,
        [phone, code]
      );

      if (codeResult.rowCount === 0) {
        throw new ApiError(400, "验证码错误或已过期");
      }

      await client.query(
        `UPDATE sms_login_codes SET used_at = NOW() WHERE id = $1`,
        [codeResult.rows[0].id]
      );

      const userResult = await client.query(
        `INSERT INTO users(phone, nickname)
         VALUES ($1, $2)
         ON CONFLICT (phone) DO UPDATE SET phone = EXCLUDED.phone
         RETURNING id, phone, nickname, avatar_url, gender, age_group, city`,
        [phone, `用户${phone.slice(-4)}`]
      );

      await client.query("COMMIT");

      const user = userResult.rows[0];
      const token = signUserToken({ userId: user.id, phone: user.phone });

      ok(res, { token, user });
    } catch (error) {
      await client.query("ROLLBACK");
      throw error;
    } finally {
      client.release();
    }
  })
);

router.get(
  "/users/me",
  requireAuth,
  asyncHandler(async (req: AuthRequest, res) => {
    const result = await pool.query(
      `SELECT id, phone, nickname, avatar_url, gender, age_group, city, real_name_status, created_at
       FROM users WHERE id = $1`,
      [req.userId]
    );

    if (result.rowCount === 0) {
      throw new ApiError(404, "用户不存在");
    }
    ok(res, result.rows[0]);
  })
);

const updateUserSchema = z.object({
  nickname: z.string().trim().min(1).max(50).optional(),
  avatarUrl: z.string().url().optional(),
  gender: z.number().int().min(0).max(2).optional(),
  ageGroup: z.string().max(20).optional(),
  city: z.string().max(64).optional()
});

router.put(
  "/users/me",
  requireAuth,
  asyncHandler(async (req: AuthRequest, res) => {
    const body = updateUserSchema.parse(req.body);

    if (Object.keys(body).length === 0) {
      throw new ApiError(400, "缺少更新字段");
    }

    const result = await pool.query(
      `UPDATE users
       SET nickname = COALESCE($2, nickname),
           avatar_url = COALESCE($3, avatar_url),
           gender = COALESCE($4, gender),
           age_group = COALESCE($5, age_group),
           city = COALESCE($6, city)
       WHERE id = $1
       RETURNING id, phone, nickname, avatar_url, gender, age_group, city`,
      [req.userId, body.nickname ?? null, body.avatarUrl ?? null, body.gender ?? null, body.ageGroup ?? null, body.city ?? null]
    );

    ok(res, result.rows[0]);
  })
);

export default router;
