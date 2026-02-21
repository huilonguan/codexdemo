import dotenv from "dotenv";

dotenv.config();

function asNumber(value: string | undefined, fallback: number): number {
  const n = Number(value);
  return Number.isFinite(n) ? n : fallback;
}

export const env = {
  port: asNumber(process.env.PORT, 3000),
  databaseUrl: process.env.DATABASE_URL ?? "postgres://postgres:postgres@localhost:5432/map_meetup",
  jwtSecret: process.env.JWT_SECRET ?? "dev-secret-change-me",
  discoveryWindowHours: asNumber(process.env.DISCOVERY_WINDOW_HOURS, 48),
  maxActivityCreateDaysAhead: asNumber(process.env.MAX_ACTIVITY_CREATE_DAYS_AHEAD, 30),
  maxOverlapCreatedPerSlot: asNumber(process.env.MAX_OVERLAP_CREATED_PER_SLOT, 3),
  quitBeforeHours: asNumber(process.env.QUIT_BEFORE_HOURS, 2),
  defaultSearchRadiusKm: asNumber(process.env.DEFAULT_SEARCH_RADIUS_KM, 10)
};
