import { Router } from "express";
import { z } from "zod";
import { env } from "../config/env";
import { pool } from "../db/pool";
import { requireAuth, type AuthRequest } from "../middleware/auth";
import { filterSensitive } from "../services/sensitiveFilter";
import { ApiError, asyncHandler, ok } from "../utils/http";

const router = Router();

const createSchema = z.object({
  activityTypeId: z.number().int().positive(),
  startTime: z.string().datetime(),
  endTime: z.string().datetime(),
  lat: z.number().min(-90).max(90),
  lng: z.number().min(-180).max(180),
  address: z.string().trim().min(2).max(300),
  maxParticipants: z.number().int().min(2).max(200),
  joinMode: z.enum(["FREE", "APPROVAL"]),
  note: z.string().max(1000).optional().default("")
});

router.post(
  "/activities",
  requireAuth,
  asyncHandler(async (req: AuthRequest, res) => {
    const body = createSchema.parse(req.body);
    const start = new Date(body.startTime);
    const end = new Date(body.endTime);
    const now = new Date();

    if (Number.isNaN(start.getTime()) || Number.isNaN(end.getTime()) || end <= start) {
      throw new ApiError(400, "时间参数非法");
    }
    if (start <= now) {
      throw new ApiError(400, "不能创建过去时间活动");
    }
    const maxAheadMs = env.maxActivityCreateDaysAhead * 24 * 3600 * 1000;
    if (start.getTime() - now.getTime() > maxAheadMs) {
      throw new ApiError(400, `活动开始时间不能超过${env.maxActivityCreateDaysAhead}天`);
    }

    const client = await pool.connect();
    try {
      await client.query("BEGIN");

      const typeResult = await client.query(
        `SELECT id, name FROM activity_types WHERE id = $1 AND status = 1`,
        [body.activityTypeId]
      );
      if (typeResult.rowCount === 0) {
        throw new ApiError(400, "活动类型不可用");
      }

      const overlap = await client.query(
        `SELECT COUNT(*)::int AS cnt
         FROM activities
         WHERE creator_id = $1
           AND status = 'OPEN'
           AND time_range && tstzrange($2::timestamptz, $3::timestamptz, '[)')`,
        [req.userId, start.toISOString(), end.toISOString()]
      );
      if (overlap.rows[0].cnt >= env.maxOverlapCreatedPerSlot) {
        throw new ApiError(429, "同一时间段创建活动过多，请稍后再试");
      }

      const noteFilter = filterSensitive(body.note ?? "");
      const title = `${typeResult.rows[0].name} · ${body.address.slice(0, 20)}`;

      const insert = await client.query(
        `INSERT INTO activities
         (creator_id, activity_type_id, title, start_time, end_time, location, address, max_participants, join_mode, note, note_filtered)
         VALUES
         ($1, $2, $3, $4, $5, ST_SetSRID(ST_MakePoint($6, $7), 4326)::geography, $8, $9, $10, $11, $12)
         RETURNING id, title, activity_type_id, start_time, end_time, address, max_participants, join_mode,
                   ST_X(location::geometry) AS lng, ST_Y(location::geometry) AS lat`,
        [
          req.userId,
          body.activityTypeId,
          title,
          start.toISOString(),
          end.toISOString(),
          body.lng,
          body.lat,
          body.address,
          body.maxParticipants,
          body.joinMode,
          body.note ?? "",
          noteFilter.masked
        ]
      );

      const activityId = insert.rows[0].id;
      await client.query(
        `INSERT INTO activity_participants(activity_id, user_id, role, status, joined_at, reviewed_at)
         VALUES ($1, $2, 1, 'APPROVED', NOW(), NOW())`,
        [activityId, req.userId]
      );

      await client.query("COMMIT");
      res.status(201);
      ok(res, insert.rows[0]);
    } catch (error) {
      await client.query("ROLLBACK");
      throw error;
    } finally {
      client.release();
    }
  })
);

const searchSchema = z.object({
  lat: z.coerce.number().min(-90).max(90),
  lng: z.coerce.number().min(-180).max(180),
  radiusKm: z.coerce.number().min(1).max(100).optional(),
  windowHours: z.coerce.number().min(24).max(72).optional(),
  activityTypeId: z.coerce.number().int().positive().optional(),
  page: z.coerce.number().int().min(1).default(1),
  pageSize: z.coerce.number().int().min(1).max(50).default(20)
});

router.get(
  "/activities/search",
  asyncHandler(async (req, res) => {
    const q = searchSchema.parse(req.query);
    const radiusKm = q.radiusKm ?? env.defaultSearchRadiusKm;
    const windowHours = q.windowHours ?? env.discoveryWindowHours;
    const from = new Date();
    const to = new Date(from.getTime() + windowHours * 3600 * 1000);
    const offset = (q.page - 1) * q.pageSize;

    const result = await pool.query(
      `SELECT a.id, a.title, a.activity_type_id, at.name AS activity_type_name,
              a.start_time, a.end_time, a.address, a.max_participants, a.join_mode,
              ST_X(a.location::geometry) AS lng, ST_Y(a.location::geometry) AS lat,
              ROUND(ST_Distance(a.location, ST_SetSRID(ST_MakePoint($1, $2), 4326)::geography))::int AS distance_m,
              COALESCE(p.approved_count, 0) AS joined_count
       FROM activities a
       JOIN activity_types at ON at.id = a.activity_type_id
       LEFT JOIN LATERAL (
         SELECT COUNT(*)::int AS approved_count
         FROM activity_participants ap
         WHERE ap.activity_id = a.id AND ap.status = 'APPROVED'
       ) p ON TRUE
       WHERE a.status = 'OPEN'
         AND a.start_time BETWEEN $3 AND $4
         AND ST_DWithin(a.location, ST_SetSRID(ST_MakePoint($1, $2), 4326)::geography, $5 * 1000)
         AND ($6::bigint IS NULL OR a.activity_type_id = $6)
       ORDER BY distance_m ASC, a.start_time ASC
       LIMIT $7 OFFSET $8`,
      [
        q.lng,
        q.lat,
        from.toISOString(),
        to.toISOString(),
        radiusKm,
        q.activityTypeId ?? null,
        q.pageSize,
        offset
      ]
    );

    ok(res, result.rows);
  })
);

router.get(
  "/activities/:id",
  asyncHandler(async (req, res) => {
    const activityId = z.coerce.number().int().positive().parse(req.params.id);
    const result = await pool.query(
      `SELECT a.id, a.title, a.start_time, a.end_time, a.address, a.max_participants, a.join_mode,
              a.note_filtered, a.status, at.name AS activity_type_name,
              u.id AS creator_id, u.nickname AS creator_nickname, u.avatar_url AS creator_avatar_url,
              COALESCE(p.approved_count, 0) AS joined_count,
              COALESCE(p.pending_count, 0) AS pending_count
       FROM activities a
       JOIN activity_types at ON at.id = a.activity_type_id
       JOIN users u ON u.id = a.creator_id
       LEFT JOIN LATERAL (
         SELECT
           COUNT(*) FILTER (WHERE ap.status = 'APPROVED')::int AS approved_count,
           COUNT(*) FILTER (WHERE ap.status = 'PENDING')::int AS pending_count
         FROM activity_participants ap
         WHERE ap.activity_id = a.id
       ) p ON TRUE
       WHERE a.id = $1`,
      [activityId]
    );
    if (result.rowCount === 0) {
      throw new ApiError(404, "活动不存在");
    }
    ok(res, result.rows[0]);
  })
);

router.get(
  "/activities/:id/members",
  asyncHandler(async (req, res) => {
    const activityId = z.coerce.number().int().positive().parse(req.params.id);
    const result = await pool.query(
      `SELECT ap.user_id, ap.role, ap.status, ap.joined_at,
              u.nickname, u.avatar_url, u.gender, u.age_group, u.city
       FROM activity_participants ap
       JOIN users u ON u.id = ap.user_id
       WHERE ap.activity_id = $1
       ORDER BY ap.role ASC, ap.joined_at ASC NULLS LAST, ap.created_at ASC`,
      [activityId]
    );
    ok(res, result.rows);
  })
);

router.post(
  "/activities/:id/join",
  requireAuth,
  asyncHandler(async (req: AuthRequest, res) => {
    const activityId = z.coerce.number().int().positive().parse(req.params.id);

    const client = await pool.connect();
    try {
      await client.query("BEGIN");
      const activity = await client.query(
        `SELECT id, creator_id, join_mode, max_participants, start_time, status
         FROM activities
         WHERE id = $1
         FOR UPDATE`,
        [activityId]
      );
      if (activity.rowCount === 0) {
        throw new ApiError(404, "活动不存在");
      }

      const row = activity.rows[0];
      if (row.status !== "OPEN") {
        throw new ApiError(400, "活动不可加入");
      }
      if (new Date(row.start_time).getTime() <= Date.now()) {
        throw new ApiError(400, "活动已开始，不能加入");
      }

      const existing = await client.query(
        `SELECT id, role, status
         FROM activity_participants
         WHERE activity_id = $1 AND user_id = $2
         FOR UPDATE`,
        [activityId, req.userId]
      );
      const existingCount = existing.rowCount ?? 0;
      if (existingCount > 0 && existing.rows[0].status === "APPROVED") {
        await client.query("COMMIT");
        ok(res, { status: "APPROVED", alreadyJoined: true });
        return;
      }

      if (row.join_mode === "FREE") {
        const seats = await client.query(
          `SELECT COUNT(*)::int AS joined_count
           FROM activity_participants
           WHERE activity_id = $1 AND status = 'APPROVED'`,
          [activityId]
        );
        if (seats.rows[0].joined_count >= row.max_participants) {
          throw new ApiError(400, "活动人数已满");
        }

        await client.query(
          `INSERT INTO activity_participants(activity_id, user_id, role, status, joined_at)
           VALUES ($1, $2, 2, 'APPROVED', NOW())
           ON CONFLICT (activity_id, user_id) DO UPDATE
             SET status = 'APPROVED',
                 joined_at = NOW(),
                 left_at = NULL,
                 reviewed_at = NOW(),
                 reviewed_by = NULL`,
          [activityId, req.userId]
        );
        await client.query("COMMIT");
        ok(res, { status: "APPROVED" }, "加入成功");
        return;
      }

      await client.query(
        `INSERT INTO activity_participants(activity_id, user_id, role, status)
         VALUES ($1, $2, 2, 'PENDING')
         ON CONFLICT (activity_id, user_id) DO UPDATE
           SET status = 'PENDING',
               reviewed_at = NULL,
               reviewed_by = NULL,
               left_at = NULL`,
        [activityId, req.userId]
      );
      await client.query("COMMIT");
      ok(res, { status: "PENDING" }, "已提交申请");
    } catch (error) {
      await client.query("ROLLBACK");
      throw error;
    } finally {
      client.release();
    }
  })
);

router.post(
  "/activities/:id/leave",
  requireAuth,
  asyncHandler(async (req: AuthRequest, res) => {
    const activityId = z.coerce.number().int().positive().parse(req.params.id);
    const result = await pool.query(
      `SELECT ap.id, ap.role, ap.status, a.start_time
       FROM activity_participants ap
       JOIN activities a ON a.id = ap.activity_id
       WHERE ap.activity_id = $1 AND ap.user_id = $2`,
      [activityId, req.userId]
    );
    if (result.rowCount === 0 || result.rows[0].status !== "APPROVED") {
      throw new ApiError(400, "你当前不在该活动中");
    }
    if (result.rows[0].role === 1) {
      throw new ApiError(400, "发起人不能退出，请关闭活动");
    }

    const startTime = new Date(result.rows[0].start_time).getTime();
    const diffHours = (startTime - Date.now()) / 3600000;
    if (diffHours < env.quitBeforeHours) {
      throw new ApiError(400, `活动开始前${env.quitBeforeHours}小时内不可退出`);
    }

    await pool.query(
      `UPDATE activity_participants
       SET status = 'LEFT', left_at = NOW()
       WHERE activity_id = $1 AND user_id = $2`,
      [activityId, req.userId]
    );
    ok(res, { left: true }, "退出成功");
  })
);

router.post(
  "/activities/:id/participants/:userId/review",
  requireAuth,
  asyncHandler(async (req: AuthRequest, res) => {
    const activityId = z.coerce.number().int().positive().parse(req.params.id);
    const targetUserId = z.coerce.number().int().positive().parse(req.params.userId);
    const action = z.enum(["approve", "reject"]).parse(req.body.action);

    const client = await pool.connect();
    try {
      await client.query("BEGIN");

      const activity = await client.query(
        `SELECT id, creator_id, max_participants
         FROM activities
         WHERE id = $1
         FOR UPDATE`,
        [activityId]
      );
      if (activity.rowCount === 0) {
        throw new ApiError(404, "活动不存在");
      }
      if (activity.rows[0].creator_id !== req.userId) {
        throw new ApiError(403, "只有发起人可以审批");
      }

      const target = await client.query(
        `SELECT id, status
         FROM activity_participants
         WHERE activity_id = $1 AND user_id = $2
         FOR UPDATE`,
        [activityId, targetUserId]
      );
      if (target.rowCount === 0 || target.rows[0].status !== "PENDING") {
        throw new ApiError(400, "该申请状态不可审批");
      }

      if (action === "approve") {
        const seats = await client.query(
          `SELECT COUNT(*)::int AS joined_count
           FROM activity_participants
           WHERE activity_id = $1 AND status = 'APPROVED'`,
          [activityId]
        );
        if (seats.rows[0].joined_count >= activity.rows[0].max_participants) {
          throw new ApiError(400, "活动人数已满");
        }
      }

      const nextStatus = action === "approve" ? "APPROVED" : "REJECTED";
      await client.query(
        `UPDATE activity_participants
         SET status = $1,
             reviewed_at = NOW(),
             reviewed_by = $2,
             joined_at = CASE WHEN $1 = 'APPROVED' THEN NOW() ELSE joined_at END
         WHERE activity_id = $3 AND user_id = $4`,
        [nextStatus, req.userId, activityId, targetUserId]
      );

      await client.query("COMMIT");
      ok(res, { status: nextStatus }, "审批成功");
    } catch (error) {
      await client.query("ROLLBACK");
      throw error;
    } finally {
      client.release();
    }
  })
);

const updateSchema = z.object({
  startTime: z.string().datetime().optional(),
  endTime: z.string().datetime().optional(),
  lat: z.number().min(-90).max(90).optional(),
  lng: z.number().min(-180).max(180).optional(),
  address: z.string().trim().min(2).max(300).optional(),
  maxParticipants: z.number().int().min(2).max(200).optional(),
  joinMode: z.enum(["FREE", "APPROVAL"]).optional(),
  note: z.string().max(1000).optional()
});

router.put(
  "/activities/:id",
  requireAuth,
  asyncHandler(async (req: AuthRequest, res) => {
    const activityId = z.coerce.number().int().positive().parse(req.params.id);
    const body = updateSchema.parse(req.body);
    if (Object.keys(body).length === 0) {
      throw new ApiError(400, "缺少更新字段");
    }

    const current = await pool.query(
      `SELECT id, creator_id, start_time, end_time, address, max_participants
       FROM activities
       WHERE id = $1`,
      [activityId]
    );
    if (current.rowCount === 0) {
      throw new ApiError(404, "活动不存在");
    }
    if (current.rows[0].creator_id !== req.userId) {
      throw new ApiError(403, "只有发起人可编辑");
    }
    if (new Date(current.rows[0].start_time).getTime() <= Date.now()) {
      throw new ApiError(400, "活动开始后不可编辑");
    }

    const nextStart = body.startTime ? new Date(body.startTime) : new Date(current.rows[0].start_time);
    const nextEnd = body.endTime ? new Date(body.endTime) : new Date(current.rows[0].end_time);
    if (nextEnd <= nextStart) {
      throw new ApiError(400, "结束时间必须晚于开始时间");
    }

    await pool.query(
      `UPDATE activities
       SET start_time = $2,
           end_time = $3,
           location = CASE WHEN $4 IS NOT NULL AND $5 IS NOT NULL
             THEN ST_SetSRID(ST_MakePoint($4, $5), 4326)::geography
             ELSE location END,
           address = COALESCE($6, address),
           max_participants = COALESCE($7, max_participants),
           join_mode = COALESCE($8, join_mode),
           note = COALESCE($9, note),
           note_filtered = COALESCE($10, note_filtered),
           title = title
       WHERE id = $1`,
      [
        activityId,
        nextStart.toISOString(),
        nextEnd.toISOString(),
        body.lng ?? null,
        body.lat ?? null,
        body.address ?? null,
        body.maxParticipants ?? null,
        body.joinMode ?? null,
        body.note ?? null,
        body.note ? filterSensitive(body.note).masked : null
      ]
    );

    ok(res, { updated: true });
  })
);

router.post(
  "/activities/:id/close",
  requireAuth,
  asyncHandler(async (req: AuthRequest, res) => {
    const activityId = z.coerce.number().int().positive().parse(req.params.id);
    const reason = z.string().trim().min(1).max(128).parse(req.body.reason ?? "发起人关闭");

    const result = await pool.query(
      `UPDATE activities
       SET status = 'CLOSED', closed_reason = $2
       WHERE id = $1 AND creator_id = $3
       RETURNING id`,
      [activityId, reason, req.userId]
    );
    if (result.rowCount === 0) {
      throw new ApiError(404, "活动不存在或无权限");
    }

    ok(res, { closed: true });
  })
);

export default router;
