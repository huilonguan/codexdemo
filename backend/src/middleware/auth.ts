import type { NextFunction, Request, Response } from "express";
import { ApiError } from "../utils/http";
import { verifyUserToken } from "../utils/jwt";

export interface AuthRequest extends Request {
  userId?: number;
  userPhone?: string;
}

export function requireAuth(req: AuthRequest, _res: Response, next: NextFunction): void {
  const auth = req.headers.authorization;
  if (!auth || !auth.startsWith("Bearer ")) {
    next(new ApiError(401, "缺少认证信息"));
    return;
  }

  const token = auth.slice("Bearer ".length);
  try {
    const payload = verifyUserToken(token);
    req.userId = payload.userId;
    req.userPhone = payload.phone;
    next();
  } catch {
    next(new ApiError(401, "登录已过期，请重新登录"));
  }
}
