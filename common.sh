MODDIR="${MODDIR:-$(cd "$(dirname "$0")" && pwd)}"
DATA_DIR="${VIBSCHE_DATA_DIR:-/data/adb/vibschedule}"
CONFIG_FILE="$DATA_DIR/config"
STATE_FILE="$DATA_DIR/state"
PID_FILE="$DATA_DIR/daemon.pid"
SETTINGS_BIN="${VIBSCHE_SETTINGS_BIN:-/system/bin/settings}"
DATE_BIN="${VIBSCHE_DATE_BIN:-/system/bin/date}"
DEFAULT_ENABLED=1
DEFAULT_START=22:00
DEFAULT_END=08:00

ensure_data_dir() {
  mkdir -p "$DATA_DIR" || return 1
  chmod 700 "$DATA_DIR" 2>/dev/null || true
}

valid_time() {
  case "$1" in
    [0-1][0-9]:[0-5][0-9]|2[0-3]:[0-5][0-9]) return 0 ;;
    *) return 1 ;;
  esac
}

time_to_min() {
  local h m
  h=${1%%:*}
  m=${1##*:}
  h=${h#0}
  [ -n "$h" ] || h=0
  m=${m#0}
  [ -n "$m" ] || m=0
  printf '%s' "$((h * 60 + m))"
}

save_config() {
  local tmp
  tmp="$CONFIG_FILE.tmp.$$"
  ( umask 077; printf 'enabled=%s\nstart=%s\nend=%s\n' "$1" "$2" "$3" > "$tmp" ) || return 1
  mv -f "$tmp" "$CONFIG_FILE"
}

ensure_default_config() {
  [ -f "$CONFIG_FILE" ] || save_config "$DEFAULT_ENABLED" "$DEFAULT_START" "$DEFAULT_END"
}

load_config() {
  CFG_ENABLED="$DEFAULT_ENABLED"
  CFG_START="$DEFAULT_START"
  CFG_END="$DEFAULT_END"
  [ -r "$CONFIG_FILE" ] || return 0
  while IFS= read -r line; do
    key=${line%%=*}
    val=${line#*=}
    [ "$key" = "$line" ] && continue
    case "$key" in
      enabled)
        case "$val" in 0|1) CFG_ENABLED="$val" ;; esac
        ;;
      start) valid_time "$val" && CFG_START="$val" ;;
      end) valid_time "$val" && CFG_END="$val" ;;
    esac
  done < "$CONFIG_FILE"
}

save_state() {
  local tmp
  tmp="$STATE_FILE.tmp.$$"
  ( umask 077; printf 'active=%s\nrestore=%s\n' "$1" "$2" > "$tmp" ) || return 1
  mv -f "$tmp" "$STATE_FILE"
}

load_state() {
  ST_ACTIVE=0
  ST_RESTORE=1
  [ -r "$STATE_FILE" ] || return 0
  while IFS= read -r line; do
    key=${line%%=*}
    val=${line#*=}
    [ "$key" = "$line" ] && continue
    case "$key" in
      active)
        case "$val" in 0|1) ST_ACTIVE="$val" ;; esac
        ;;
      restore)
        case "$val" in 0|1) ST_RESTORE="$val" ;; esac
        ;;
    esac
  done < "$STATE_FILE"
}

get_now_hm() {
  if [ -n "${VIBSCHE_NOW:-}" ]; then
    NOW_HM="$VIBSCHE_NOW"
  else
    NOW_HM=$("$DATE_BIN" +%H:%M 2>/dev/null | tr -d '[:space:]') || return 1
  fi
  valid_time "$NOW_HM"
}

get_now_seconds() {
  if [ -n "${VIBSCHE_NOW_SECONDS:-}" ]; then
    NOW_SECONDS="$VIBSCHE_NOW_SECONDS"
    return 0
  fi
  local t h rest m s
  t=$("$DATE_BIN" +%H:%M:%S 2>/dev/null | tr -d '[:space:]') || return 1
  case "$t" in
    [0-9][0-9]:[0-9][0-9]:[0-9][0-9]) ;;
    *) return 1 ;;
  esac
  h=${t%%:*}
  rest=${t#*:}
  m=${rest%%:*}
  s=${rest##*:}
  h=${h#0}
  [ -n "$h" ] || h=0
  m=${m#0}
  [ -n "$m" ] || m=0
  s=${s#0}
  [ -n "$s" ] || s=0
  NOW_SECONDS=$((h * 3600 + m * 60 + s))
}

eval_schedule() {
  load_config
  START_MIN=$(time_to_min "$CFG_START")
  END_MIN=$(time_to_min "$CFG_END")
  IN_WINDOW=0
  get_now_hm || return 1
  NOW_MIN=$(time_to_min "$NOW_HM")
  [ "$CFG_ENABLED" = "1" ] || return 0
  [ "$START_MIN" = "$END_MIN" ] && return 0
  if [ "$START_MIN" -lt "$END_MIN" ]; then
    if [ "$NOW_MIN" -ge "$START_MIN" ] && [ "$NOW_MIN" -lt "$END_MIN" ]; then
      IN_WINDOW=1
    fi
  else
    if [ "$NOW_MIN" -ge "$START_MIN" ] || [ "$NOW_MIN" -lt "$END_MIN" ]; then
      IN_WINDOW=1
    fi
  fi
}

next_change_hm() {
  if [ "$CFG_ENABLED" != "1" ] || [ "$START_MIN" = "$END_MIN" ]; then
    return 0
  fi
  if [ "$IN_WINDOW" = "1" ]; then
    printf '%s' "$CFG_END"
  else
    printf '%s' "$CFG_START"
  fi
}

get_current_vibrate() {
  local out
  out=$("$SETTINGS_BIN" get system vibrate_on 2>/dev/null) || return 1
  out=$(printf '%s' "$out" | tr -d '[:space:]')
  case "$out" in
    0|1) printf '%s\n' "$out"; return 0 ;;
    null) printf '1\n'; return 0 ;;
    *) return 1 ;;
  esac
}

set_vibrate() {
  local cur
  "$SETTINGS_BIN" put system vibrate_on "$1" >/dev/null 2>&1 || return 1
  cur=$(get_current_vibrate) || return 1
  [ "$cur" = "$1" ]
}

apply_state() {
  local cur
  ensure_data_dir || return 1
  eval_schedule || return 1
  cur=$(get_current_vibrate) || return 1
  load_state
  if [ "$IN_WINDOW" = "1" ]; then
    if [ "$ST_ACTIVE" = "0" ]; then
      set_vibrate 0 || return 1
      save_state 1 "$cur" || return 1
    elif [ "$cur" != "0" ]; then
      set_vibrate 0 || return 1
    fi
  else
    if [ "$ST_ACTIVE" = "1" ]; then
      set_vibrate "$ST_RESTORE" || return 1
      save_state 0 "$ST_RESTORE" || return 1
    elif [ "$cur" != "$ST_RESTORE" ]; then
      save_state 0 "$cur" || return 1
    fi
  fi
}

compute_sleep() {
  local start_s end_s target_s rem
  eval_schedule || { printf '%s' 5; return 0; }
  if [ "$CFG_ENABLED" != "1" ] || [ "$START_MIN" = "$END_MIN" ]; then
    printf '%s' 300
    return 0
  fi
  get_now_seconds || { printf '%s' 5; return 0; }
  start_s=$((START_MIN * 60))
  end_s=$((END_MIN * 60))
  if [ "$IN_WINDOW" = "1" ]; then
    target_s=$end_s
  else
    target_s=$start_s
  fi
  rem=$((target_s - NOW_SECONDS))
  [ "$rem" -gt 0 ] || rem=$((rem + 86400))
  if [ "$rem" -gt 300 ]; then
    rem=300
  fi
  [ "$rem" -ge 1 ] || rem=1
  printf '%s' "$rem"
}
