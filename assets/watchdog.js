'use strict';
// 通用本地服务看门狗（Windows / macOS 通用，零外部依赖）
// 全部通过环境变量配置，无需改代码：
//   APP_BIN       被守护入口脚本的绝对路径（必填）
//   APP_NODE      执行 node 的命令或路径（默认 node，走 PATH）
//   APP_PORT      探活端口（默认 3080）
//   APP_HOST      探活地址（默认 127.0.0.1）
//   APP_CWD       工作目录（默认 APP_BIN 所在目录）
//   APP_INTERVAL  探活间隔毫秒（默认 60000）

const net = require('net');
const fs = require('fs');
const path = require('path');
const { spawn } = require('child_process');

const HOST = process.env.APP_HOST || '127.0.0.1';
const PORT = parseInt(process.env.APP_PORT || '3080', 10);
const NODE = process.env.APP_NODE || 'node';
const BIN  = process.env.APP_BIN;
const CWD  = process.env.APP_CWD || (BIN ? path.dirname(BIN) : process.cwd());
const INTERVAL = parseInt(process.env.APP_INTERVAL || '60000', 10);

function log(m) {
  const line = new Date().toISOString() + ' ' + m + '\n';
  try { fs.appendFileSync(path.join(CWD, 'watchdog.log'), line); } catch (e) {}
  try { console.log(line.trim()); } catch (e) {}
}

if (!BIN || !fs.existsSync(BIN)) {
  log('[watchdog] APP_BIN 未设置或不存在: ' + BIN + ' — 退出');
  process.exit(1);
}

// 纯 node TCP 探活（跨平台，无需 netstat）
function listening() {
  return new Promise((resolve) => {
    const s = net.connect(PORT, HOST);
    let done = false;
    const finish = (ok) => { if (!done) { done = true; resolve(ok); } };
    s.setTimeout(1500);
    s.on('connect', () => { s.destroy(); finish(true); });
    s.on('timeout', () => { try { s.destroy(); } catch (e) {} finish(false); });
    s.on('error', () => { finish(false); });
  });
}

function start() {
  try {
    const p = spawn(NODE, [BIN], { cwd: CWD, detached: true, stdio: 'ignore', windowsHide: true });
    p.unref();
    log('[heal] launched pid=' + p.pid);
  } catch (e) {
    log('[heal] error: ' + e.message);
  }
}

async function loop() {
  if (!(await listening())) {
    log('[watchdog] ' + HOST + ':' + PORT + ' down, restarting...');
    start();
  }
}

log('[watchdog] started, monitoring ' + HOST + ':' + PORT + ' every ' + INTERVAL + 'ms (bin=' + BIN + ')');
start(); // 首次确保拉起
setInterval(loop, INTERVAL);
