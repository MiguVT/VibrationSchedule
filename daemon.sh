#!/system/bin/sh

MODDIR=$(cd "$(dirname "$0")" && pwd)
. "$MODDIR/common.sh"

ensure_data_dir
ensure_default_config
echo $$ > "$PID_FILE"

cleanup() {
  if [ -f "$PID_FILE" ] && [ "$(cat "$PID_FILE" 2>/dev/null)" = "$$" ]; then
    rm -f "$PID_FILE"
  fi
}
trap cleanup 0
trap 'exit 0' 1 2 15

while :; do
  if apply_state; then
    wait_s=$(compute_sleep)
  else
    wait_s=5
  fi
  sleep "$wait_s"
done
