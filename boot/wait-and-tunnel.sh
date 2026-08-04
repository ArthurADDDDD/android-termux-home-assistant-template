#!/data/data/com.termux/files/usr/bin/bash
# 等待 HA (port 8123) HTTP 就绪后启动可选 Chisel 反向隧道
# 路径: ~/.termux/boot/wait-and-tunnel.sh
# 说明: 由 boot/start-ha 在存在 ~/ha/.chisel-auth 时调用，隧道是可选的。
#
# ⚠️ 为什么用 HTTP 检测而不是 ss / netstat:
# Android proot/udocker 环境下 ss 看不到容器内映射的端口，
# 如果写成 while ! ss -tlnp | grep :8123; do sleep 1; done
# 会导致:
#   1. 循环永远不成立 → tunnel 永远不会自动拉起（表面症状）
#   2. ss 每 1s 一次 syscall + fork → 手机无法 deep sleep（隐藏症状）
#   3. 结果: 一天耗电 80% + 网络间歇性卡顿
#
# 用 Python HTTP 请求检测端口是应用层判断，不受容器网络隔离影响。

while true; do
    if python3 -c "import urllib.request; urllib.request.urlopen('http://localhost:8123')" 2>/dev/null; then
        break
    fi
    sleep 5
done

bash ~/ha/scripts/run-tunnel-ha.sh
