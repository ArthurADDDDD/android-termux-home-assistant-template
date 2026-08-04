#!/data/data/com.termux/files/usr/bin/bash
# 5-day battery/CPU monitor — auto-stops after 120 samples (~5 days)
# Log: ~/ha/monitor-battery.log
set -euo pipefail

LOGFILE="${HOME}/ha/monitor-battery.log"
MAX_SAMPLES=120    # 120 hours = 5 days
INTERVAL=3600      # 1 hour

echo "=== MONITOR START: $(date '+%Y-%m-%d %H:%M:%S') ===" >> "$LOGFILE"
echo "# timestamp,battery_pct,ha_utime,ha_stime,tunnel_utime,tunnel_stime,uptime_sec" >> "$LOGFILE"

sample=0
while [ $sample -lt $MAX_SAMPLES ]; do
    sample=$((sample + 1))
    ts=$(date '+%Y-%m-%d %H:%M:%S')

    # Battery % — try dumpsys first, then sysfs
    bat=$(dumpsys battery 2>/dev/null | grep 'level:' | awk '{print $2}' || true)
    if [ -z "$bat" ]; then
        bat=$(cat /sys/class/power_supply/battery/capacity 2>/dev/null || echo "N/A")
    fi

    # HA process (python3 -m homeassistant)
    ha_pid=$(pgrep -f "python3 -m homeassistant" 2>/dev/null | head -1 || true)
    if [ -n "$ha_pid" ]; then
        ha_stat=$(cat "/proc/${ha_pid}/stat" 2>/dev/null | awk '{print $14, $15}' || echo "0 0")
        ha_utime=$(echo "$ha_stat" | awk '{print $1}')
        ha_stime=$(echo "$ha_stat" | awk '{print $2}')
    else
        ha_utime="N/A"
        ha_stime="N/A"
    fi

    # Tunnel process (Chisel client — 与 run-tunnel-ha.sh 的 ~/ha/bin/chisel 保持一致)
    tun_pid=$(pgrep -f "ha/bin/chisel" 2>/dev/null | head -1 || true)
    if [ -n "$tun_pid" ]; then
        tun_stat=$(cat "/proc/${tun_pid}/stat" 2>/dev/null | awk '{print $14, $15}' || echo "0 0")
        tun_utime=$(echo "$tun_stat" | awk '{print $1}')
        tun_stime=$(echo "$tun_stat" | awk '{print $2}')
    else
        tun_utime="N/A"
        tun_stime="N/A"
    fi

    # Uptime
    uptime_sec=$(awk '{print int($1)}' /proc/uptime 2>/dev/null || echo "N/A")

    echo "$ts,$bat,$ha_utime,$ha_stime,$tun_utime,$tun_stime,$uptime_sec" >> "$LOGFILE"
    echo "[$sample/$MAX_SAMPLES] $ts bat=${bat}% HA_CPU=${ha_utime}/${ha_stime} tun_CPU=${tun_utime}/${tun_stime} up=${uptime_sec}s"

    sleep "$INTERVAL"
done

echo "=== MONITOR END: $(date '+%Y-%m-%d %H:%M:%S') === ($MAX_SAMPLES samples)" >> "$LOGFILE"
echo "DONE — $MAX_SAMPLES samples collected"
