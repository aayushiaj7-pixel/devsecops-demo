#!/usr/bin/env bash
# Deploys a candidate image to the ephemeral staging environment on the CI runner.
# If a "stable" image (built from main) is given, it is started first; when the
# candidate fails its health check, the candidate is removed and the stable
# version keeps serving (rollback, test case TC-P07).
#   usage: deploy_staging.sh <candidate-image> [stable-image]
set -euo pipefail
CANDIDATE="$1"
STABLE="${2:-}"

wait_healthy() {  # port
  for _ in $(seq 1 30); do
    if curl -fsS "http://localhost:$1/health" >/dev/null 2>&1; then return 0; fi
    sleep 1
  done
  return 1
}

if [ -n "$STABLE" ]; then
  docker run -d --name stable -e APP_SECRET_KEY -p 8000:8000 "$STABLE" >/dev/null
  if wait_healthy 8000; then echo "Stable version is serving on :8000"; else echo "WARNING: stable version is not healthy"; fi
fi

docker run -d --name candidate -e APP_SECRET_KEY -p 8001:8000 "$CANDIDATE" >/dev/null
if wait_healthy 8001; then
  echo "Candidate passed health check: promoting to :8000"
  docker rm -f stable candidate >/dev/null 2>&1 || true
  docker run -d --name staging -e APP_SECRET_KEY -p 8000:8000 "$CANDIDATE" >/dev/null
  wait_healthy 8000
  echo "DEPLOY_RESULT=promoted" | tee -a "${GITHUB_STEP_SUMMARY:-/dev/null}"
else
  echo "Candidate FAILED health check within 30 s. Last log lines:"
  docker logs --tail 20 candidate || true
  docker rm -f candidate >/dev/null
  if [ -n "$STABLE" ] && wait_healthy 8000; then
    echo "Rollback: previous stable version is still serving on :8000"
  fi
  echo "DEPLOY_RESULT=rolled_back" | tee -a "${GITHUB_STEP_SUMMARY:-/dev/null}"
  exit 1
fi
