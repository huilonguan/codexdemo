SHELL := /bin/zsh

.PHONY: db-up db-down backend-install backend-db-init backend-dev backend-build prod-up prod-down

db-up:
	cd infra && docker compose up -d

db-down:
	cd infra && docker compose down

backend-install:
	cd backend && npm install

backend-db-init:
	cd backend && npm run db:init

backend-dev:
	cd backend && npm run dev

backend-build:
	cd backend && npm run build

prod-up:
	cd infra && docker compose --env-file .env.prod -f docker-compose.prod.yml up -d --build

prod-down:
	cd infra && docker compose --env-file .env.prod -f docker-compose.prod.yml down
