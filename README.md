# cross-platform-autostart-hardening

加固「登录 / 解锁自启本地服务（node 看门狗 / daemon）」的启动器，使其**跨 Windows 与 macOS 通用**，并避免开机瞬间因磁盘 / 运行时未就绪而报「找不到文件」「服务起不来」。

这是一个DSH 的 WorkBuddy Skill，也可作为独立的开源仓库使用。

---

## 问题本质（与机器 / 系统无关）

登录或解锁瞬间，第二块磁盘 / 托管运行时（如 WorkBuddy 的 node）可能尚未挂载或就绪，自启脚本在真正启动子进程前就判定「文件不存在」→ 报错或静默失败。

通用解法三件套：

1. **等待就绪**：轮询目标文件 / 可执行是否存在（最多 ~90s）。
2. **抑制错误 & 可配置**：用环境变量传参，避免写死路径；不弹错误框。
3. **后台常驻 & 自愈**：启动后由看门狗按端口探活、掉线自动拉起（macOS launchd 用 `KeepAlive` 兜底）。

---

## 目录结构

```
cross-platform-autostart-hardening/
├── SKILL.md                              # Skill 元数据与用法说明
├── README.md                             # 本文件
├── LICENSE                               # MIT License
└── assets/
    ├── watchdog.js                       # 通用 node 看门狗（纯 TCP 探活，Win/Mac 通用）
    ├── startup_windows.vbs              # Windows 启动文件夹自启脚本
    ├── launcher_macos.sh                # macOS 启动辅助脚本
    └── com.user.appwatchdog.plist      # macOS launchd 自启配置
```

> 在 WorkBuddy 技能市场打包时，`assets/` 会随 `SKILL.md` 一起被打入 `.skill` 分发包。

---

## 统一环境变量（所有平台）

| 变量 | 含义 | 默认 |
|---|---|---|
| `APP_BIN` | 被守护入口脚本绝对路径（**必填**） | 无 |
| `APP_NODE` | node 命令或路径 | `node`（走 PATH） |
| `APP_PORT` | 探活端口 | `3080` |
| `APP_HOST` | 探活地址 | `127.0.0.1` |
| `APP_CWD` | 工作目录 | `APP_BIN` 所在目录 |
| `APP_INTERVAL` | 探活间隔(ms) | `60000` |

---

## 快速开始

### Windows

1. 把 `assets/watchdog.js` 放到合适位置，或通过 `APP_BIN` 指向它。
2. 把 `assets/startup_windows.vbs` 放进
   `%APPDATA%\Microsoft\Windows\Start Menu\Programs\Startup\`。
3. 设置环境变量（系统 / 用户）：
   - `APP_BIN=C:\...\watchdog.js`
   - `APP_PORT=3080`（按需）
   - 或把 `watchdog.js` 直接放在 VBS 同目录（VBS 会自动取同名 `.js`）。
4. VBS 自带 90s 就绪等待 + `On Error Resume Next` + 双引号包裹路径，**不会弹错**。

### macOS

1. 把 `assets/watchdog.js` 放到目标位置。
2. 编辑 `assets/com.user.appwatchdog.plist`：
   - 把 `ProgramArguments` 里的脚本路径、
   - `EnvironmentVariables` 里的 `APP_BIN` / `APP_PORT` / `PATH`
     改成你的实际值。
3. 放进 `~/Library/LaunchAgents/`，执行：
   ```bash
   launchctl load ~/Library/LaunchAgents/com.user.appwatchdog.plist
   # 新版 macOS：
   launchctl bootstrap gui/$UID ~/Library/LaunchAgents/com.user.appwatchdog.plist
   ```
4. `KeepAlive=true` + launcher 就绪等待 + `exec node` 三重保障；日志见 `StandardOutPath/Err`。

---

## 验证（必做）

- **Windows**：`netstat -ano | grep <port>` 看 LISTENING；`tail` watchdog.log 看 `[watchdog] started`。
- **macOS**：`lsof -i :<port>` 或 `launchctl list | grep appwatchdog`；看 `/tmp/appwatchdog.log`。

---

## 注意事项

- 路径尽量走环境变量，**不要写死用户名 / 版本号 / 盘符**，换机只改环境变量。
- 托管运行时（如 `.workbuddy/binaries/...`）若不在 PATH，用 `APP_NODE` 指向绝对路径即可。
- 需要「不依赖登录会话」可改用 Windows 任务计划程序（延迟启动 + 无论是否登录都运行），逻辑同样适用。

---

## License

[MIT](./LICENSE)
