#!/usr/bin/env bash
# MVP demo 1: Argo CD deploys go-demo-app, the app turns a picture into ASCII art.
#
# Needs the cluster from argocd.sh, kubectl and curl. Run it from any directory:
#   ./doc/demo/mvp-app.sh
# Re-record the demo:
#   asciinema rec --overwrite -i 2 --window-size 100x32 -c ./doc/demo/mvp-app.sh doc/demo/mvp-app.cast
#   agg --theme github-dark --font-size 16 doc/demo/mvp-app.cast doc/demo/mvp-app.gif
set -euo pipefail
cd "$(dirname "$0")"
. ./lib.sh

PORT=${PORT:-8089}
need_free_port "$PORT" PORT

say "1. One manifest tells Argo CD to deploy the go-demo-app fork and keep it in sync"
run "kubectl apply -f argocd-mvp.yaml"
# The order matters: health can show Healthy for a moment while the first sync is still creating resources.
run "kubectl wait -n argocd application/go-demo-app --timeout=300s \\
  --for=jsonpath='{.status.sync.status}'=Synced"
run "kubectl wait -n argocd application/go-demo-app --timeout=600s \\
  --for=jsonpath='{.status.health.status}'=Healthy"
run "kubectl get application -n argocd go-demo-app"
run "kubectl get pods -n demo"

say "2. Open the API gateway, every service answers with its version"
forward "localhost:$PORT" -n demo svc/ambassador "$PORT:80"
run "for s in api ascii img; do curl localhost:$PORT/\$s/; echo; done"

say "3. Send a picture, get ASCII art back"
run "curl -F image=@cat.png localhost:$PORT/img/"
sleep 3
