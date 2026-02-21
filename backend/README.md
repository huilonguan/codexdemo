# Backend API

## Tech

- Node.js 22
- Express + TypeScript
- PostgreSQL 15 + PostGIS

## Environment

Copy `.env.example` to `.env`.

## Scripts

- `npm run db:init`: run schema and seed
- `npm run dev`: start dev server
- `npm run build`: compile TS
- `npm start`: run compiled server

## Core Endpoints

- `POST /api/v1/auth/send-code`
- `POST /api/v1/auth/login`
- `GET /api/v1/activity-types`
- `POST /api/v1/activities`
- `GET /api/v1/activities/search`
- `POST /api/v1/activities/:id/join`
- `POST /api/v1/activities/:id/messages`
