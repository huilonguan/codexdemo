import cors from "cors";
import express from "express";
import helmet from "helmet";
import morgan from "morgan";
import activityRoutes from "./routes/activityRoutes";
import activityTypeRoutes from "./routes/activityTypeRoutes";
import authRoutes from "./routes/authRoutes";
import followRoutes from "./routes/followRoutes";
import healthRoutes from "./routes/healthRoutes";
import messageRoutes from "./routes/messageRoutes";
import reportRoutes from "./routes/reportRoutes";
import { errorHandler, notFound } from "./middleware/errorHandler";

export function createApp(): express.Express {
  const app = express();

  app.use(helmet());
  app.use(cors());
  app.use(express.json({ limit: "1mb" }));
  app.use(morgan("dev"));

  app.use("/api/v1", healthRoutes);
  app.use("/api/v1", authRoutes);
  app.use("/api/v1", activityTypeRoutes);
  app.use("/api/v1", activityRoutes);
  app.use("/api/v1", messageRoutes);
  app.use("/api/v1", followRoutes);
  app.use("/api/v1", reportRoutes);

  app.use(notFound);
  app.use(errorHandler);

  return app;
}
