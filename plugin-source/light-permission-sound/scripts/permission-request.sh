#!/bin/zsh
set -u

QUEUE_DIR="${LIGHT_SOUND_QUEUE_DIR:-/private/tmp/com.xiaoyao.codex.light-permission-sound/queue}"
umask 077
/bin/mkdir -p "$QUEUE_DIR" || exit 0
/usr/bin/mktemp "$QUEUE_DIR/permission-XXXXXXXX" >/dev/null || true
exit 0
