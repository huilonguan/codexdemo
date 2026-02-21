# Map Meetup MVP

## Project Structure

- `infra/`: local infrastructure (`docker-compose`)
- `backend/`: Node.js + Express + TypeScript + PostgreSQL(PostGIS)
- `mobile/`: Flutter code skeleton for iOS/Android
- `docs/`: deployment and App Store guides

## Production (ECS + RDS)

```bash
cd /path/to/New\ project
./infra/scripts/ecs-bootstrap.sh
cd infra && cp .env.prod.example .env.prod
# edit infra/.env.prod
cd .. && ./infra/scripts/deploy-prod.sh
```

## Quick Start (Local)

1. Start PostgreSQL(PostGIS):

```bash
cd /Users/leoli/Documents/New\ project/infra
docker compose up -d
```

2. Start backend:

```bash
cd /Users/leoli/Documents/New\ project/backend
cp .env.example .env
npm install
npm run db:init
npm run dev
```

If `npm run dev` has local watch issues, use:

```bash
npm run build
npm start
```

3. Check API health:

```bash
curl http://localhost:3000/api/v1/health
```

4. Run smoke test (requires `jq`):

```bash
cd /Users/leoli/Documents/New\ project/backend
./scripts/smoke.sh
```

5. Flutter skeleton:

```bash
cd /Users/leoli/Documents/New\ project/mobile
flutter pub get
flutter run
```

If your mobile emulator cannot访问 `localhost:3000`, replace API base URL with host machine IP.
