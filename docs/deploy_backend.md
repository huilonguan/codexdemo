# Backend Deployment Guide

## 1) Buy These Services

Recommended for Mainland China (Alibaba Cloud):

1. ECS
- Ubuntu 22.04
- 2C4G minimum, 4C8G recommended
- 40GB+ SSD
2. RDS PostgreSQL
- PostgreSQL 15+
- enable PostGIS extension
- same VPC with ECS
3. ALB or CLB
- HTTPS entry
- forward traffic to ECS
4. Domain + DNS
5. SSL certificate (DV is fine for MVP)

Optional:

1. ApsaraDB Redis
2. OSS
3. SLS / CloudMonitor
4. SMS service

## 2) Network and Security

1. Create one VPC and one vSwitch.
2. Place ECS and RDS in same VPC.
3. ECS security group inbound:
- 22 (SSH)
- 80 (HTTP, if using host Nginx)
- 443 (HTTPS, if using host Nginx)
4. RDS whitelist/security group:
- allow only ECS private network
- do not expose 5432 to internet

## 3) Server Bootstrap (automated)

On ECS, run:

```bash
cd /path/to/New\ project
./infra/scripts/ecs-bootstrap.sh
newgrp docker
```

This script installs Docker Engine, Docker Compose plugin, and firewall rules.

## 4) Prepare Production Env

```bash
cd /path/to/New\ project/infra
cp .env.prod.example .env.prod
```

Edit `.env.prod` with real values:

1. `DATABASE_URL` -> your RDS private endpoint
2. `JWT_SECRET` -> long random secret

## 5) Deploy Backend + Nginx (automated)

```bash
cd /path/to/New\ project
./infra/scripts/deploy-prod.sh
```

What this script does:

1. Build and start `backend` + `nginx` using `infra/docker-compose.prod.yml`
2. Run one-time DB init (`schema + seed`)
3. Print compose status
4. Validate `http://127.0.0.1/api/v1/health`

If DB already initialized, skip init:

```bash
RUN_DB_INIT=0 ./infra/scripts/deploy-prod.sh
```

## 6) Domain and HTTPS

Recommended:

1. Terminate HTTPS at ALB
2. ALB backend points to ECS:80
3. Nginx forwards to backend container

Alternative:

1. Configure cert directly in host Nginx
2. Expose 443 on ECS

## 7) Post-Deploy Validation

From your laptop:

```bash
curl https://your-api-domain/api/v1/health
```

Should return `{"code":0,...}`.

Then run smoke flow:

1. send code
2. login
3. create activity
4. search nearby
5. send group message

## 8) Operations Checklist

1. Enable RDS auto backup + PITR.
2. Rotate `JWT_SECRET` and DB password regularly.
3. Add alerting for CPU/memory/disk and API 5xx.
4. Keep Docker images and base OS patched monthly.
5. Keep only one path exposed to internet: ALB/CLB.
