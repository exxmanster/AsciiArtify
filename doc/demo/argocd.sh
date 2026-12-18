#!/usr/bin/env bash
# PoC for AsciiArtify: a k3d cluster with Argo CD and access to its web UI.
#
# Needs docker, k3d, kubectl and curl. Run it from any directory:
#   ./doc/demo/argocd.sh
# The script keeps the UI available until Ctrl+C. The cluster stays up after that, remove it with:
#   k3d cluster delete asciiartify
# Ports can be changed: APP_PORT=9088 UI_PORT=9443 ./doc/demo/argocd.sh
# Re-record the demo (press Ctrl+C at the end):
#   asciinema rec --overwrite -i 2 --window-size 100x30 -c ./doc/demo/argocd.sh doc/demo/argocd.cast
#   agg --theme github-dark --font-size 16 doc/demo/argocd.cast doc/demo/argocd.gif
set -euo pipefail

CLUSTER=asciiartify
K3S_IMAGE=rancher/k3s:v1.35.5-k3s1
ARGOCD_VERSION=v3.6.7
APP_PORT=${APP_PORT:-8088}
UI_PORT=${UI_PORT:-8443}

if k3d cluster get "$CLUSTER" >/dev/null 2>&1; then
  echo "Cluster $CLUSTER already exists. Open the UI with:" >&2
  echo "  kubectl port-forward -n argocd svc/argocd-server $UI_PORT:443" >&2
  echo "or start over with: k3d cluster delete $CLUSTER" >&2
  exit 1
fi

# A busy port is not always an error: on macOS port-forward can silently take over localhost.
for port in "$APP_PORT" "$UI_PORT"; do
  if (exec 3<>"/dev/tcp/localhost/$port") 2>/dev/null; then
    echo "Port $port is busy. Choose another one: APP_PORT=9088 UI_PORT=9443 $0" >&2
    exit 1
  fi
done

PF_PID=
cleanup() { [ -z "$PF_PID" ] || kill "$PF_PID" 2>/dev/null || true; }
trap cleanup EXIT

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

say "1. Create a cluster with a pinned Kubernetes version"
run "k3d cluster create $CLUSTER --image $K3S_IMAGE -p $APP_PORT:80@loadbalancer"

say "2. Install Argo CD $ARGOCD_VERSION from the official manifest"
run "kubectl create namespace argocd"
run "kubectl apply -n argocd --server-side --force-conflicts \\
  -f https://raw.githubusercontent.com/argoproj/argo-cd/$ARGOCD_VERSION/manifests/install.yaml | tail -n 3"

say "3. Wait until every component is up"
run "kubectl wait -n argocd --for=condition=Available deployment --all --timeout=600s"
run "kubectl rollout status -n argocd statefulset/argocd-application-controller --timeout=300s"
run "kubectl get pods -n argocd"

say "4. The admin password is generated at install time, here we only print its length"
run "kubectl get secret -n argocd argocd-initial-admin-secret \\
  -o jsonpath='{.data.password}' | base64 -d | wc -c"

say "5. Open access to the web UI and check that it answers"
run "kubectl port-forward -n argocd svc/argocd-server $UI_PORT:443 >/dev/null &"
PF_PID=$!
until curl -sk -o /dev/null "https://localhost:$UI_PORT"; do
  kill -0 "$PF_PID" 2>/dev/null || { echo "port-forward failed, is port $UI_PORT free?" >&2; exit 1; }
  sleep 0.5
done
run "curl -sk -o /dev/null -w 'HTTP %{http_code}\n' https://localhost:$UI_PORT"

say "Argo CD is ready: open https://localhost:$UI_PORT, user admin. Ctrl+C closes access"
wait "$PF_PID"
