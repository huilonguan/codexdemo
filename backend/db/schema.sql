CREATE EXTENSION IF NOT EXISTS postgis;
CREATE EXTENSION IF NOT EXISTS btree_gist;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'activity_status') THEN
    CREATE TYPE activity_status AS ENUM ('OPEN', 'CLOSED', 'CANCELLED');
  END IF;
END$$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'join_mode') THEN
    CREATE TYPE join_mode AS ENUM ('FREE', 'APPROVAL');
  END IF;
END$$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'participant_status') THEN
    CREATE TYPE participant_status AS ENUM ('PENDING', 'APPROVED', 'REJECTED', 'LEFT');
  END IF;
END$$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'report_target_type') THEN
    CREATE TYPE report_target_type AS ENUM ('ACTIVITY', 'USER', 'MESSAGE');
  END IF;
END$$;

CREATE TABLE IF NOT EXISTS users (
  id BIGSERIAL PRIMARY KEY,
  phone VARCHAR(20) NOT NULL UNIQUE,
  nickname VARCHAR(50) NOT NULL,
  avatar_url TEXT,
  gender SMALLINT DEFAULT 0 CHECK (gender IN (0, 1, 2)),
  age_group VARCHAR(20),
  city VARCHAR(64),
  real_name_status SMALLINT NOT NULL DEFAULT 0 CHECK (real_name_status IN (0, 1, 2, 3)),
  real_name_hash VARCHAR(128),
  real_name_updated_at TIMESTAMPTZ,
  status SMALLINT NOT NULL DEFAULT 1 CHECK (status IN (1, 2)),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS sms_login_codes (
  id BIGSERIAL PRIMARY KEY,
  phone VARCHAR(20) NOT NULL,
  code VARCHAR(8) NOT NULL,
  purpose VARCHAR(20) NOT NULL DEFAULT 'login',
  expires_at TIMESTAMPTZ NOT NULL,
  used_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS activity_types (
  id BIGSERIAL PRIMARY KEY,
  name VARCHAR(64) NOT NULL UNIQUE,
  category VARCHAR(32) NOT NULL,
  icon VARCHAR(128),
  status SMALLINT NOT NULL DEFAULT 1 CHECK (status IN (0, 1)),
  sort_order INT NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS activities (
  id BIGSERIAL PRIMARY KEY,
  creator_id BIGINT NOT NULL REFERENCES users(id),
  activity_type_id BIGINT NOT NULL REFERENCES activity_types(id),
  title VARCHAR(128) NOT NULL,
  start_time TIMESTAMPTZ NOT NULL,
  end_time TIMESTAMPTZ NOT NULL,
  time_range TSTZRANGE GENERATED ALWAYS AS (tstzrange(start_time, end_time, '[)')) STORED,
  location GEOGRAPHY(POINT, 4326) NOT NULL,
  address TEXT NOT NULL,
  max_participants INT NOT NULL CHECK (max_participants BETWEEN 2 AND 200),
  join_mode join_mode NOT NULL,
  note TEXT,
  note_filtered TEXT,
  status activity_status NOT NULL DEFAULT 'OPEN',
  closed_reason VARCHAR(128),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CHECK (end_time > start_time)
);

CREATE TABLE IF NOT EXISTS activity_participants (
  id BIGSERIAL PRIMARY KEY,
  activity_id BIGINT NOT NULL REFERENCES activities(id) ON DELETE CASCADE,
  user_id BIGINT NOT NULL REFERENCES users(id),
  role SMALLINT NOT NULL DEFAULT 2 CHECK (role IN (1, 2)),
  status participant_status NOT NULL,
  joined_at TIMESTAMPTZ,
  reviewed_by BIGINT REFERENCES users(id),
  reviewed_at TIMESTAMPTZ,
  left_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (activity_id, user_id)
);

CREATE UNIQUE INDEX IF NOT EXISTS ux_activity_host ON activity_participants(activity_id)
WHERE role = 1 AND status = 'APPROVED';

CREATE TABLE IF NOT EXISTS messages (
  id BIGSERIAL PRIMARY KEY,
  activity_id BIGINT NOT NULL REFERENCES activities(id) ON DELETE CASCADE,
  sender_id BIGINT NOT NULL REFERENCES users(id),
  msg_type SMALLINT NOT NULL DEFAULT 1 CHECK (msg_type IN (1)),
  content TEXT NOT NULL,
  content_filtered TEXT NOT NULL,
  extra JSONB,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS follows (
  id BIGSERIAL PRIMARY KEY,
  user_id BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  follow_type SMALLINT NOT NULL CHECK (follow_type IN (1, 2)),
  activity_type_id BIGINT REFERENCES activity_types(id),
  center GEOGRAPHY(POINT, 4326),
  radius_km INT DEFAULT 5 CHECK (radius_km BETWEEN 1 AND 100),
  city VARCHAR(64),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CHECK (
    (follow_type = 1 AND activity_type_id IS NOT NULL)
    OR (follow_type = 2 AND center IS NOT NULL)
  )
);

CREATE UNIQUE INDEX IF NOT EXISTS ux_follow_user_type ON follows(user_id, activity_type_id)
WHERE follow_type = 1;

CREATE TABLE IF NOT EXISTS reports (
  id BIGSERIAL PRIMARY KEY,
  reporter_id BIGINT NOT NULL REFERENCES users(id),
  target_type report_target_type NOT NULL,
  target_id BIGINT NOT NULL,
  reason_code VARCHAR(32) NOT NULL,
  description TEXT,
  status SMALLINT NOT NULL DEFAULT 0 CHECK (status IN (0, 1, 2, 3)),
  handled_by BIGINT REFERENCES users(id),
  handled_note TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS notification_events (
  id BIGSERIAL PRIMARY KEY,
  user_id BIGINT NOT NULL REFERENCES users(id),
  type VARCHAR(32) NOT NULL,
  payload JSONB NOT NULL,
  status SMALLINT NOT NULL DEFAULT 0 CHECK (status IN (0, 1, 2)),
  scheduled_at TIMESTAMPTZ NOT NULL,
  sent_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_activities_location ON activities USING GIST(location);
CREATE INDEX IF NOT EXISTS idx_activities_time_status ON activities(start_time, status, activity_type_id);
CREATE INDEX IF NOT EXISTS idx_activities_creator_range ON activities USING GIST(creator_id, time_range);
CREATE INDEX IF NOT EXISTS idx_participants_activity_status ON activity_participants(activity_id, status);
CREATE INDEX IF NOT EXISTS idx_messages_activity_time ON messages(activity_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_reports_target ON reports(target_type, target_id, status);
CREATE INDEX IF NOT EXISTS idx_sms_phone_created ON sms_login_codes(phone, created_at DESC);

CREATE OR REPLACE FUNCTION set_updated_at()
RETURNS trigger AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_users_updated_at ON users;
CREATE TRIGGER trg_users_updated_at
BEFORE UPDATE ON users
FOR EACH ROW
EXECUTE FUNCTION set_updated_at();

DROP TRIGGER IF EXISTS trg_activities_updated_at ON activities;
CREATE TRIGGER trg_activities_updated_at
BEFORE UPDATE ON activities
FOR EACH ROW
EXECUTE FUNCTION set_updated_at();

DROP TRIGGER IF EXISTS trg_reports_updated_at ON reports;
CREATE TRIGGER trg_reports_updated_at
BEFORE UPDATE ON reports
FOR EACH ROW
EXECUTE FUNCTION set_updated_at();
