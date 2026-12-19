# shellcheck shell=bash
# Helpers shared by the demo scripts. Source this file, do not run it.

# Print a heading.
say() { printf '\n\033[1;36m# %s\033[0m\n' "$*"; sleep 1; }

# Print a command as if it was typed, then run it.
run() {
  local i
  printf '\033[1;32m$\033[0m '
  for ((i = 0; i < ${#1}; i++)); do
    printf '%s' "${1:i:1}"
    sleep 0.03
  done
  sleep 0.4
  printf '\n'
  eval "$1"
  sleep 1.2
}

# Stop if a port is taken. A busy port is not always an error:
# on macOS port-forward can silently take over localhost.
need_free_port() { # port, variable that changes it
  if (exec 3<>"/dev/tcp/localhost/$1") 2>/dev/null; then
    echo "Port $1 is busy. Choose another one, for example: $2=$(($1 + 1000)) $0" >&2
    exit 1
  fi
}

# Forward a local port to a service in the background and wait until it answers.
# The forwarding stops together with the script.
PF_PID=
trap '[ -z "$PF_PID" ] || kill "$PF_PID" 2>/dev/null || true' EXIT
forward() { # url to check, kubectl port-forward arguments
  local url=$1
  shift
  run "kubectl port-forward $* >/dev/null &"
  PF_PID=$!
  until curl -sk -o /dev/null "$url"; do
    kill -0 "$PF_PID" 2>/dev/null || { echo "port-forward failed" >&2; exit 1; }
    sleep 0.5
  done
}
