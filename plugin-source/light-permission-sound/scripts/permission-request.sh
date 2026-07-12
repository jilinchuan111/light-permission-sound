#!/bin/zsh
set -u

QUEUE_DIR="${LIGHT_SOUND_QUEUE_DIR:-/Users/xiaoyao/Desktop/codex 工作元/宠物授权轻量提示音_20260712/runtime/queue}"
umask 077
/bin/mkdir -p "$QUEUE_DIR" || exit 0
/usr/bin/mktemp "$QUEUE_DIR/permission-XXXXXXXX" >/dev/null || true
exit 0
