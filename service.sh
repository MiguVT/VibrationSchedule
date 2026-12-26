#!/system/bin/sh

MODDIR=$(cd "$(dirname "$0")" && pwd)
. "$MODDIR/common.sh"

ensure_data_dir
ensure_default_config

if [ -f "$PID_FILE" ]; then
  old_pid=$(cat "$PID_FILE" 2>/dev/null)
  case "$old_pid" in
    ''|*[!0-9]*) ;;
    *) kill "$old_pid" 2>/dev/null || true ;;
  esac
  rm -f "$PID_FILE"
fi

if command -v setsid >/dev/null 2>&1; then
  setsid /system/bin/sh "$MODDIR/daemon.sh" </dev/null >/dev/null 2>&1 &
elif command -v nohup >/dev/null 2>&1; then
  nohup /system/bin/sh "$MODDIR/daemon.sh" </dev/null >/dev/null 2>&1 &
else
  /system/bin/sh "$MODDIR/daemon.sh" </dev/null >/dev/null 2>&1 &
fi
