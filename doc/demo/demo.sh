#!/usr/bin/env bash
# k3d demo for AsciiArtify: cluster -> Hello World -> scaling -> cleanup.
#
# Needs docker, k3d and kubectl. Run it from any directory:
#   ./doc/demo/demo.sh
# Re-record the demo:
#   asciinema rec --overwrite -i 2 --window-size 100x30 -c ./doc/demo/demo.sh doc/demo/demo.cast
#   agg --theme github-dark --font-size 16 doc/demo/demo.cast doc/demo/demo.gif
set -euo pipefail
cd "$(dirname "$0")"

CLUSTER=asciiartify
PORT=${PORT:-8088}
# The demo deletes its cluster at the end, so never touch one that is already there.
if k3d cluster get "$CLUSTER" >/dev/null 2>&1; then
  echo "Cluster $CLUSTER already exists. Delete it first: k3d cluster delete $CLUSTER" >&2
  exit 1
fi

# A separate kubeconfig, so the demo never touches ~/.kube/config.
KUBECONFIG=$(mktemp)
export KUBECONFIG
cleanup() {
  k3d cluster delete "$CLUSTER" >/dev/null 2>&1 || true
  rm -f "$KUBECONFIG"
}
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

say "1. Create a cluster: 1 server + 2 agents, port $PORT goes to the ingress"
run "k3d cluster create $CLUSTER --agents 2 -p $PORT:80@loadbalancer"
run "kubectl get nodes"

say "2. Deploy Hello World: Deployment, Service, Ingress"
run "kubectl apply -f hello.yaml"
run "kubectl rollout status deployment/hello"

say "3. k3s ships with the Traefik ingress controller, wait for it and open the app"
run "kubectl -n kube-system wait --for=create deployment/traefik --timeout=180s"
run "kubectl -n kube-system rollout status deployment/traefik"
until curl -fs "localhost:$PORT" >/dev/null; do sleep 0.5; done
run "curl localhost:$PORT"

say "4. Scale to 3 replicas, requests are balanced between pods"
run "kubectl scale deployment/hello --replicas=3"
run "kubectl rollout status deployment/hello"
run "kubectl get pods -o custom-columns=POD:.metadata.name,NODE:.spec.nodeName,STATUS:.status.phase"
run "for i in 1 2 3 4 5 6; do curl -s localhost:$PORT; done"

say "5. Delete the cluster, nothing is left behind"
run "k3d cluster delete $CLUSTER"
sleep 1
