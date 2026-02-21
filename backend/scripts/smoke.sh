#!/usr/bin/env bash
set -euo pipefail

BASE_URL="${BASE_URL:-http://localhost:3000/api/v1}"
PHONE="${PHONE:-13800138000}"

echo "[1] send code"
SEND_CODE_RESP=$(curl -sS -X POST "${BASE_URL}/auth/send-code" \
  -H "Content-Type: application/json" \
  -d "{\"phone\":\"${PHONE}\"}")
CODE=$(echo "${SEND_CODE_RESP}" | jq -r '.data.debugCode')
echo "debugCode=${CODE}"

echo "[2] login"
LOGIN_RESP=$(curl -sS -X POST "${BASE_URL}/auth/login" \
  -H "Content-Type: application/json" \
  -d "{\"phone\":\"${PHONE}\",\"code\":\"${CODE}\"}")
TOKEN=$(echo "${LOGIN_RESP}" | jq -r '.data.token')
echo "token ready"

echo "[3] create activity"
START_TIME=$(date -u -v+3H +"%Y-%m-%dT%H:%M:%SZ" 2>/dev/null || python3 - <<'PY'
from datetime import datetime, timezone, timedelta
print((datetime.now(timezone.utc)+timedelta(hours=3)).strftime("%Y-%m-%dT%H:%M:%SZ"))
PY
)
END_TIME=$(date -u -v+5H +"%Y-%m-%dT%H:%M:%SZ" 2>/dev/null || python3 - <<'PY'
from datetime import datetime, timezone, timedelta
print((datetime.now(timezone.utc)+timedelta(hours=5)).strftime("%Y-%m-%dT%H:%M:%SZ"))
PY
)

CREATE_RESP=$(curl -sS -X POST "${BASE_URL}/activities" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${TOKEN}" \
  -d "{
    \"activityTypeId\":1,
    \"startTime\":\"${START_TIME}\",
    \"endTime\":\"${END_TIME}\",
    \"lat\":31.2304,
    \"lng\":121.4737,
    \"address\":\"人民广场地铁站\",
    \"maxParticipants\":6,
    \"joinMode\":\"FREE\",
    \"note\":\"一起健康运动\"
  }")
ACTIVITY_ID=$(echo "${CREATE_RESP}" | jq -r '.data.id')
echo "activityId=${ACTIVITY_ID}"

echo "[4] search nearby"
curl -sS "${BASE_URL}/activities/search?lat=31.2304&lng=121.4737&radiusKm=20&windowHours=48" | jq '.data[0]'

echo "[5] send group message"
curl -sS -X POST "${BASE_URL}/activities/${ACTIVITY_ID}/messages" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${TOKEN}" \
  -d '{"content":"大家好，今晚见"}' | jq

echo "[done] smoke test passed"
