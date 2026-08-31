#!/bin/bash
# launcher_macos.sh —— macOS launchd 调用的启动器（跨用户/跨机通用）
# 配置通过 plist 的 EnvironmentVariables 传入：
#   APP_BIN  被守护脚本绝对路径（不设则取 $HOME/watchdog.js）
#   APP_NODE node 命令或路径（默认 node）
# 就绪等待 + exec node，交给 launchd 的 KeepAlive 兜底重启。

TARGET_JS="${APP_BIN:-$HOME/watchdog.js}"
NODE_BIN="${APP_NODE:-node}"

# 等待就绪（最多 90 秒，覆盖登录瞬间磁盘/运行时未挂载）
for i in $(seq 1 90); do
  if command -v "$NODE_BIN" >/dev/null 2>&1 && [ -f "$TARGET_JS" ]; then
    break
  fi
  sleep 1
done

# exec 替换为 node 进程，使 launchd 直接监控服务本身
exec "$NODE_BIN" "$TARGET_JS"
