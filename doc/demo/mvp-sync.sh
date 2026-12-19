#!/usr/bin/env bash
# MVP demo 2: commits to the go-demo-app fork change the cluster, nobody runs kubectl apply.
#
# Needs the app from mvp-app.sh and a clone of the fork you can push to:
#   FORK=../go-demo-app ./doc/demo/mvp-sync.sh
# The script pushes two commits: one switches the app version, the other reverts it.
# Re-record the demo:
#   asciinema rec --overwrite -i 2 --window-size 100x32 -c ./doc/demo/mvp-sync.sh doc/demo/mvp-sync.cast
#   agg --theme github-dark --font-size 16 doc/demo/mvp-sync.cast doc/demo/mvp-sync.gif
set -euo pipefail
. "$(dirname "$0")/lib.sh"

PORT=${PORT:-8089}
OLD=build-599e1af
NEW=build-802e329
export GIT_PAGER=cat

need_free_port "$PORT" PORT
cd "${FORK:-../go-demo-app}"
if [ -n "$(git status --porcelain)" ] || ! grep -q "tag: $OLD" helm/values.yaml; then
  echo "The fork must be clean and use $OLD in helm/values.yaml" >&2
  exit 1
fi

# Wait until Argo CD has rolled out the last commit, then ask the app for its version.
deployed() {
  run "kubectl wait -n argocd application/go-demo-app --timeout=400s \\
  --for=jsonpath='{.status.history[-1:].revision}'=\$(git rev-parse HEAD)"
  run "kubectl rollout status -n demo deployment/demo-api"
  run "curl localhost:$PORT/api/; echo"
}

say "1. The version that runs now"
forward "localhost:$PORT" -n demo svc/ambassador "$PORT:80"
run "curl localhost:$PORT/api/; echo"

say "2. Change the version in Git and push"
run "perl -pi -e 's/$OLD/$NEW/' helm/values.yaml"
run "git diff --unified=0"
run "git commit -qam 'Switch to $NEW' && git push -q && git log --oneline -1"

say "3. Argo CD checks Git every 2-3 minutes and deploys the commit on its own"
deployed

say "4. Roll back the same way: revert the commit and push"
run "git revert --no-edit HEAD >/dev/null && git push -q && git log --oneline -1"
deployed

say "5. Manual changes do not last either: delete a service, Argo CD brings it back"
run "kubectl delete deployment -n demo demo-img"
run "kubectl wait -n demo --for=create deployment/demo-img --timeout=120s"
run "kubectl rollout status -n demo deployment/demo-img"
run "curl localhost:$PORT/img/; echo"
sleep 3
