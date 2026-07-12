#!/bin/zsh
set -euo pipefail

ROOT='/Users/xiaoyao/Desktop/codex 工作元/宠物授权轻量提示音_20260712'
OLD_ROOT='/Users/xiaoyao/Desktop/codex 工作元/白犬操盘手_授权声音提醒_20260712'
OLD_SERVICE='com.xiaoyao.codex.voice-alert-service'
OLD_PROBE='com.xiaoyao.codex.voice-alert-probe'
NEW_SERVICE='com.xiaoyao.codex.light-permission-sound'
DOMAIN="gui/$(id -u)"
LAUNCH_AGENTS='/Users/xiaoyao/Library/LaunchAgents'
PLUGIN_DIR='/Users/xiaoyao/.agents/plugins/plugins/light-permission-sound'
MARKETPLACE='/Users/xiaoyao/.agents/plugins/marketplace.json'
CODEX='/Applications/ChatGPT.app/Contents/Resources/codex'

echo '1/5 正在停止旧的重型声音服务……'
launchctl bootout "$DOMAIN/$OLD_SERVICE" 2>/dev/null || true
launchctl bootout "$DOMAIN/$OLD_PROBE" 2>/dev/null || true
sleep 1
if launchctl print "$DOMAIN/$OLD_SERVICE" >/dev/null 2>&1; then
  echo '旧服务仍在运行。为避免僵尸进程，安装已停止，旧项目没有删除。'
  read -k 1 '?按任意键关闭……'
  exit 11
fi

echo '2/5 正在删除旧模型、旧音频副本和旧项目……'
rm -f "$LAUNCH_AGENTS/${OLD_SERVICE}.plist" "$LAUNCH_AGENTS/${OLD_PROBE}.plist"
rm -rf '/Users/xiaoyao/.codex/plugins/cache/personal/voice-approval-alert'
rm -rf '/Users/xiaoyao/.agents/plugins/plugins/voice-approval-alert'
rm -rf "$OLD_ROOT"

echo '3/5 正在安装轻量授权插件……'
mkdir -p "${PLUGIN_DIR:h}" "${MARKETPLACE:h}" '/private/tmp/com.xiaoyao.codex.light-permission-sound/queue' "$ROOT/logs"
rm -rf "$PLUGIN_DIR"
/usr/bin/ditto "$ROOT/plugin-source/light-permission-sound" "$PLUGIN_DIR"
/usr/bin/python3 - "$MARKETPLACE" <<'PY'
import json
import sys
from pathlib import Path

path = Path(sys.argv[1])
if path.exists():
    payload = json.loads(path.read_text(encoding="utf-8"))
else:
    payload = {"name": "personal", "interface": {"displayName": "Personal"}, "plugins": []}
payload.setdefault("interface", {"displayName": "Personal"})
plugins = [
    item for item in payload.get("plugins", [])
    if item.get("name") not in {"voice-approval-alert", "light-permission-sound"}
]
plugins.append({
    "name": "light-permission-sound",
    "source": {
        "source": "local",
        "path": "./.agents/plugins/plugins/light-permission-sound",
    },
    "policy": {"installation": "AVAILABLE", "authentication": "ON_INSTALL"},
    "category": "Productivity",
})
payload["plugins"] = plugins
path.write_text(json.dumps(payload, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
PY
"$CODEX" plugin remove voice-approval-alert@personal >/dev/null 2>&1 || true
"$CODEX" plugin remove light-permission-sound@personal >/dev/null 2>&1 || true
"$CODEX" plugin add light-permission-sound@personal

echo '4/5 正在启动轻量桌面声音服务……'
launchctl bootout "$DOMAIN/$NEW_SERVICE" 2>/dev/null || true
cp "$ROOT/launchagent/${NEW_SERVICE}.plist" "$LAUNCH_AGENTS/${NEW_SERVICE}.plist"
launchctl bootstrap "$DOMAIN" "$LAUNCH_AGENTS/${NEW_SERVICE}.plist"
sleep 1
if ! launchctl print "$DOMAIN/$NEW_SERVICE" >/dev/null 2>&1; then
  echo '轻量声音服务没有启动，安装停止。'
  read -k 1 '?按任意键关闭……'
  exit 12
fi

echo '5/5 正在触发一次独立 Ping 试听……'
/usr/bin/mktemp '/private/tmp/com.xiaoyao.codex.light-permission-sound/queue/permission-XXXXXXXX' >/dev/null
sleep 2
project_size=$(du -sh "$ROOT" | awk '{print $1}')
pid=$(launchctl print "$DOMAIN/$NEW_SERVICE" | awk '/pid =/ {print $3; exit}')
rss_kb=$(/bin/ps -o rss= -p "$pid" | tr -d ' ')
rss_mb=$(awk -v kb="${rss_kb:-0}" 'BEGIN {printf "%.1f", kb/1024}')

echo
echo "安装完成。项目占用：$project_size；声音服务内存：${rss_mb}MB。"
echo '刚才应当响过一次 Ping。请回到 Codex 回复：听到了 / 没听到。'
echo '插件钩子通常需要新任务才能加载；独立试听不受此限制。'
read -k 1 '?按任意键关闭窗口……'
