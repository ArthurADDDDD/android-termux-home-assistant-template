#!/data/data/com.termux/files/usr/bin/bash
# Chisel reverse tunnel: phone:8123 → server:18123 via wss
#
# 走 nginx (443) → chisel server (127.0.0.1:7777) → 反向转发到本机 8123 (HA)
# 这条路径在 ISP/机房只放行 80/443 出向时仍可用，比裸 SSH 反向隧道更通用。
#
# 进程结构 (PID 记录在 PIDFILE，每行一个):
#   1. chisel-reconnect loop  — 跑 chisel client，断开后 5s 重连
#   2. watchdog loop          — 探活 health check URL
#                               正常 60 分钟一次，失败后切 5 分钟一次
#                               连续 2 次失败 → 杀 chisel 强制重连
#
# 依赖:
#   ~/ha/bin/chisel           — chisel client binary (linux/arm64)
#   ~/ha/.chisel-auth         — 定义 TUNNEL_PATH, AUTH, SERVER_HOST, SERVER_IP (不入 git)
set -euo pipefail

# shellcheck source=/dev/null
source "${HOME}/ha/.chisel-auth"

: "${SERVER_HOST:?Must be set in ~/ha/.chisel-auth}"
: "${SERVER_IP:?Must be set in ~/ha/.chisel-auth}"
LOCAL_PORT="8123"
REMOTE_PORT="18123"
CHISEL="${HOME}/ha/bin/chisel"
HEALTH_URL="https://${SERVER_HOST}/manifest.json"
INTERVAL_NORMAL=3600        # 60 分钟
INTERVAL_DEGRADED=300       # 5 分钟（失败后加密探测）
FAILURES_BEFORE_KILL=2

LOGFILE="${HOME}/HomeAssistant-Termux/tunnel-ha.log"
PIDFILE="${TMPDIR:-/data/data/com.termux/files/usr/tmp}/tunnel-ha.pid"

# 清理上一次的进程
if [ -f "$PIDFILE" ]; then
    while read -r pid; do
        [ -n "$pid" ] && kill -9 "$pid" 2>/dev/null || true
    done < "$PIDFILE"
    rm -f "$PIDFILE"
fi
# 清理迁移到 Chisel 前遗留的旧 SSH 反向隧道进程（无害，当前隧道是 Chisel）
pkill -f "ssh.*18123:localhost:8123" 2>/dev/null || true
pkill -f "ha/bin/chisel" 2>/dev/null || true
sleep 0.5

echo "[INFO] Starting chisel reverse tunnel: wss://${SERVER_HOST}/${TUNNEL_PATH}/  →  ${REMOTE_PORT}:localhost:${LOCAL_PORT}"

# --- chisel reconnect loop ---
(
  set +e   # 进程被杀/网络断开时返回非 0，不能让 -e 让循环退出
  while true; do
    "$CHISEL" client \
        --auth "$AUTH" \
        --hostname "$SERVER_HOST" \
        --tls-skip-verify \
        --keepalive 25s \
        --max-retry-interval 30s \
        "https://${SERVER_IP}/${TUNNEL_PATH}/" \
        "R:${REMOTE_PORT}:localhost:${LOCAL_PORT}" \
        >> "$LOGFILE" 2>&1
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] [WARN] Tunnel dropped, reconnecting in 5s..." >> "$LOGFILE"
    sleep 5
  done
) &
CHISEL_PID=$!
echo "$CHISEL_PID" >> "$PIDFILE"

# --- watchdog loop (自适应频率) ---
(
  set +e   # 健康探测中各种非 0 是正常情形，不能让循环退出
  fail=0
  interval=$INTERVAL_NORMAL
  while true; do
    sleep "$interval"
    if curl -fsS --max-time 10 -o /dev/null "$HEALTH_URL" 2>/dev/null; then
        if [ "$fail" -gt 0 ]; then
            echo "[$(date '+%Y-%m-%d %H:%M:%S')] [HEALTH OK] recovered after $fail fail(s), back to ${INTERVAL_NORMAL}s probe" >> "$LOGFILE"
        fi
        fail=0
        interval=$INTERVAL_NORMAL
    else
        fail=$((fail + 1))
        echo "[$(date '+%Y-%m-%d %H:%M:%S')] [HEALTH FAIL $fail/$FAILURES_BEFORE_KILL] probe failed, next in ${INTERVAL_DEGRADED}s" >> "$LOGFILE"
        if [ "$fail" -ge "$FAILURES_BEFORE_KILL" ]; then
            echo "[$(date '+%Y-%m-%d %H:%M:%S')] [HEALTH] killing chisel client to force reconnect" >> "$LOGFILE"
            pkill -f "ha/bin/chisel" 2>/dev/null || true
            fail=0  # 重置，给 chisel 重连机会，下一轮继续探测
        fi
        interval=$INTERVAL_DEGRADED
    fi
  done
) &
WATCHDOG_PID=$!
echo "$WATCHDOG_PID" >> "$PIDFILE"

sleep 4
if kill -0 "$CHISEL_PID" 2>/dev/null && kill -0 "$WATCHDOG_PID" 2>/dev/null; then
    echo "[OK] Tunnel + watchdog running (chisel=$CHISEL_PID, watchdog=$WATCHDOG_PID)"
    echo "     health probe: $HEALTH_URL (normal ${INTERVAL_NORMAL}s / degraded ${INTERVAL_DEGRADED}s)"
    tail -5 "$LOGFILE" 2>/dev/null
else
    echo "[ERROR] Tunnel failed to start"
    tail -20 "$LOGFILE" 2>/dev/null
    exit 1
fi
