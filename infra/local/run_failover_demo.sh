#!/usr/bin/env bash
set -euo pipefail

# Local VirtualBox / Ubuntu VM Demo:
# Starts 2 ResourceTuner dashboard nodes (Primary :8001, Backup :8002) behind HAProxy (:8080).

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
HAPROXY_CFG="${REPO_ROOT}/infra/local/haproxy.cfg"

# Pick Python interpreter (venv > .venv > system python3)
if [ -x "${REPO_ROOT}/venv/bin/python" ]; then
  PY="${REPO_ROOT}/venv/bin/python"
elif [ -x "${REPO_ROOT}/.venv/bin/python" ]; then
  PY="${REPO_ROOT}/.venv/bin/python"
else
  PY="$(command -v python3)"
fi

if ! command -v haproxy >/dev/null 2>&1; then
  echo "ERROR: haproxy is not installed. Run: sudo apt update && sudo apt install -y haproxy"
  exit 1
fi

NODE1_PID_FILE="/tmp/rt-node1.pid"
NODE2_PID_FILE="/tmp/rt-node2.pid"
HAPROXY_PID_FILE="/tmp/rt-haproxy.pid"

cleanup() {
  echo ""
  echo "Stopping HAProxy and ResourceTuner demo nodes..."
  for pf in "$HAPROXY_PID_FILE" "$NODE1_PID_FILE" "$NODE2_PID_FILE"; do
    if [ -f "$pf" ]; then
      pid="$(cat "$pf" 2>/dev/null || true)"
      if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then
        kill "$pid" 2>/dev/null || true
      fi
      rm -f "$pf"
    fi
  done
}
trap cleanup EXIT INT TERM

wait_health() {
  local name="$1"
  local port="$2"
  for _ in $(seq 1 20); do
    if curl -fsS "http://127.0.0.1:${port}/api/health" >/dev/null 2>&1; then
      echo "  [OK] ${name} listening on :${port}"
      return 0
    fi
    sleep 1
  done
  echo "  [FAIL] ${name} on :${port} did not become healthy. Check /tmp/rt-*.log"
  return 1
}

cd "$REPO_ROOT"

echo "Starting Primary Node (port 8001)..."
"$PY" -m resourcetuner.dashboard --host 127.0.0.1 --port 8001 >/tmp/rt-node1.log 2>&1 &
echo $! > "$NODE1_PID_FILE"

echo "Starting Backup Node (port 8002)..."
"$PY" -m resourcetuner.dashboard --host 127.0.0.1 --port 8002 >/tmp/rt-node2.log 2>&1 &
echo $! > "$NODE2_PID_FILE"

wait_health "Node 1 (Primary)" 8001
wait_health "Node 2 (Backup)" 8002

echo "Starting HAProxy failover load balancer on :8080 (Stats on :8404/stats)..."
haproxy -c -f "$HAPROXY_CFG"
haproxy -f "$HAPROXY_CFG" -p "$HAPROXY_PID_FILE"

echo ""
echo "=================================================================="
echo " Local Failover Demo is LIVE!"
echo "   Dashboard (via HAProxy): http://localhost:8080/ui/"
echo "   HAProxy Live Stats:      http://localhost:8404/stats"
echo ""
echo " How to test automatic failover in another terminal:"
echo "   1) Kill Primary Node 1:   kill \$(cat /tmp/rt-node1.pid)"
echo "      -> Within ~4s HAProxy marks node1 DOWN and routes to node2!"
echo "      -> http://localhost:8080/ui/ keeps working seamlessly."
echo "   2) Press Ctrl+C here when done."
echo "=================================================================="

while true; do
  sleep 2
done
