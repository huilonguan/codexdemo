import type { NextFunction, Request, Response } from "express";
import { ApiError } from "../utils/http";

export function notFound(_req: Request, _res: Response, next: NextFunction): void {
  next(new ApiError(404, "接口不存在"));
}

export function errorHandler(err: unknown, _req: Request, res: Response, _next: NextFunction): void {
  if (err instanceof ApiError) {
    res.status(err.status).json({
      code: err.status,
      message: err.message
    });
    return;
  }

  const message = err instanceof Error && err.message ? err.message : "服务器内部错误";
  res.status(500).json({
    code: 500,
    message
  });
}
