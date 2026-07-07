#!/usr/bin/env sh
set -eu

NS="${NS:-grafana-observe-stack}"
STATE_DIR="${STATE_DIR:-.port-forward}"

mkdir -p "$STATE_DIR/logs"

pid_file() {
  printf '%s/%s.pid' "$STATE_DIR" "$1"
}

log_file() {
  printf '%s/logs/%s.log' "$STATE_DIR" "$1"
}

is_running() {
  kill -0 "$1" >/dev/null 2>&1
}

each_forward() {
  action="$1"

  while IFS='|' read -r name resource mapping url; do
    [ -n "$name" ] || continue
    "$action" "$name" "$resource" "$mapping" "$url"
  done <<EOF
grafana|svc/grafana|3000:3000|http://localhost:3000
prometheus|svc/prometheus|9090:9090|http://localhost:9090
shoehub|svc/shoehub|8080:8080|http://localhost:8080
loki|svc/loki|3100:3100|http://localhost:3100/ready
tempo|svc/tempo|3200:3200|http://localhost:3200/ready
mimir|svc/mimir|9009:9009|http://localhost:9009
EOF
}

start_one() {
  name="$1"
  resource="$2"
  mapping="$3"
  url="$4"
  pid_path="$(pid_file "$name")"
  log_path="$(log_file "$name")"

  if [ -f "$pid_path" ]; then
    old_pid="$(cat "$pid_path")"
    if [ -n "$old_pid" ] && is_running "$old_pid"; then
      echo "$name already running: pid=$old_pid url=$url"
      return 0
    fi
    rm -f "$pid_path"
  fi

  if ! kubectl -n "$NS" get "$resource" >/dev/null 2>&1; then
    echo "skip $name: $resource not found in namespace $NS"
    return 0
  fi

  nohup kubectl -n "$NS" port-forward "$resource" "$mapping" >"$log_path" 2>&1 &
  pid="$!"
  echo "$pid" >"$pid_path"
  echo "started $name: pid=$pid url=$url log=$log_path"
}

stop_one() {
  name="$1"
  pid_path="$(pid_file "$name")"

  if [ ! -f "$pid_path" ]; then
    echo "$name not running"
    return 0
  fi

  pid="$(cat "$pid_path")"

  if [ -n "$pid" ] && is_running "$pid"; then
    kill "$pid" >/dev/null 2>&1 || true
    echo "stopped $name: pid=$pid"
  else
    echo "$name pid not active: pid=$pid"
  fi

  rm -f "$pid_path"
}

status_one() {
  name="$1"
  url="$4"
  pid_path="$(pid_file "$name")"

  if [ -f "$pid_path" ]; then
    pid="$(cat "$pid_path")"
    if [ -n "$pid" ] && is_running "$pid"; then
      echo "$name running: pid=$pid url=$url"
      return 0
    fi
  fi

  echo "$name stopped"
}

print_url() {
  name="$1"
  url="$4"
  echo "  $name: $url"
}

usage() {
  cat <<EOF
Usage: sh port-forward.sh [start|stop|restart|status|logs]

Environment:
  NS=$NS
  STATE_DIR=$STATE_DIR
EOF
}

cmd="${1:-start}"

case "$cmd" in
  start)
    each_forward start_one
    echo
    echo "Browser URLs:"
    each_forward print_url
    ;;
  stop)
    each_forward stop_one
    ;;
  restart)
    each_forward stop_one
    each_forward start_one
    echo
    echo "Browser URLs:"
    each_forward print_url
    ;;
  status)
    each_forward status_one
    ;;
  logs)
    echo "Logs are under: $STATE_DIR/logs"
    ls -1 "$STATE_DIR/logs" 2>/dev/null || true
    ;;
  -h|--help|help)
    usage
    ;;
  *)
    usage
    exit 1
    ;;
esac
