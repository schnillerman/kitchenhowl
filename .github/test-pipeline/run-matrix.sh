#!/bin/bash
# Migration tests and compatibility matrix for the KitchenOwl upstream pull requests
####################################################################################
# Host only, as root. Usage: run-matrix.sh ID [n]
#   ID  block ID, names the work folder below data/tools-linux-sandbox/work
#   n   run for real; anything else is a dry run
# Environment (all optional; used by the fork pipeline, compat/pipeline.yml):
#   BASE (work root), REF_1307, REF_1308 (branches), PATHS, DBS, PAR, SKIP_PYTEST=1 (no migration tests)
ID=$1; D=$2
R=$(cd "$(dirname "$0")" && pwd)
BASE=${BASE:?set BASE to the work root}
W=$BASE/work/$ID
CI=$BASE/work/ci-check/kitchenowl
DEV=tools-linux-sandbox:kitchenowl-py315
URL=https://github.com/schnillerman/kitchenowl
N=kitchenowl-compat
PRS="1307:${REF_1307:-feat/shopping-list-manual-order}:ordering 1308:${REF_1308:-feat/shopping-list-default}:full"
PATHS=${PATHS:-1307 1308 1307+1308}
DBS=${DBS:-sqlite postgres}

PAR=${PAR:-3}   # scenarios at the same time (limited by memory)

cleanup() {
  docker ps -aq --filter "name=^$N-" | xargs -r docker rm -f >/dev/null 2>&1
  docker volume ls -q --filter "name=^$N-" | xargs -r docker volume rm >/dev/null 2>&1
  docker network rm $N >/dev/null 2>&1
  rm -rf "$W"
}
trap '[ "$OWN" ] && cleanup' EXIT
trap 'kill $(jobs -p) 2>/dev/null; exit 130' INT TERM HUP PIPE

if [ "$D" != n ] && [ "$D" != N ]; then
  echo "dry run: would run the migration tests of #1307 and #1308 in $DEV (clone $CI)"
  echo "dry run: and, at the same time, the matrix ($PATHS on sqlite and postgres:17), $PAR scenarios in parallel, containers $N-*"
  exit 0
fi
[ -z "$(docker ps -aq --filter "name=^$N-")" ] || { echo "ABORT: containers $N-* already exist"; exit 1; }
[ -n "$SKIP_PYTEST" ] || [ -d "$CI/.git" ] || { echo "ABORT: no clone at $CI"; exit 1; }
OWN=1; mkdir -p "$W" || exit 1

migration_tests() {
  for spec in $PRS; do
    IFS=: read -r PR BRANCH FEATURES <<< "$spec"
    echo "== #$PR ($BRANCH)"
    git -C "$CI" fetch -q "$URL" "$BRANCH" && git -C "$CI" checkout -q -f --detach FETCH_HEAD || { echo "ABORT: checkout failed"; touch "$W/fail-pytest"; return 1; }
    git -C "$CI" log --oneline -1
    mkdir -p "$CI/backend/tests/migrations"
    touch "$CI/backend/tests/migrations/__init__.py"
    cp "$R/pr-tests/test_shoppinglist_ordering_migration.py" "$CI/backend/tests/migrations/"
    [ "$FEATURES" = full ] && cp "$R/pr-tests/test_shoppinglist_default_migration.py" "$CI/backend/tests/migrations/"
    docker run --rm --name $N-pytest -v "$BASE/cache/uv:/cache/uv" -v "$CI:/src" -w /src/backend $DEV \
      sh -c 'uv sync && uv run pytest tests/migrations -v' || { echo "  FAILED migration tests of #$PR"; touch "$W/fail-pytest"; }
    rm -rf "$CI/backend/tests/migrations"
  done
}

build() { # tag branch
  git clone -q --depth 1 --branch "$2" "$URL" "$W/$1" || return 1
  git -C "$W/$1" log --oneline -1
  docker build -t $N:$1 "$W/$1/backend"
}

T=
if [ -z "$SKIP_PYTEST" ]; then
  migration_tests 2>&1 | sed -u 's/^/[pytest] /' &
  T=$!
fi
# The old backend first: the other two builds reuse its dependency layers, then run in parallel
build old base/upstream-v0.9.1 || { echo 'ABORT: build of the old backend failed'; exit 1; }
BUILDS=()
for spec in $PRS; do
  IFS=: read -r PR BRANCH FEATURES <<< "$spec"
  { build pr$PR "$BRANCH" || touch "$W/fail-build"; } 2>&1 | sed -u "s/^/[build $PR] /" &
  BUILDS+=($!)
done
wait "${BUILDS[@]}"
[ -e "$W/fail-build" ] && { echo 'ABORT: a build failed'; exit 1; }
docker network create $N >/dev/null || exit 1

start() { # image tag
  docker rm -f $C-app >/dev/null 2>&1
  docker run -d --name $C-app --network $N -v $C-data:/data -e JWT_SECRET_KEY=compat-test-only \
    -e SKIP_UPGRADE_DEFAULT_ITEMS=true "${ENVS[@]}" $N:$1 --ini wsgi.ini:web --gevent 100 --max-fd 1048576 >/dev/null || return 1
  for i in $(seq 1 90); do
    docker exec $C-app python -c 'import urllib.request; urllib.request.urlopen("http://127.0.0.1:8080/api/onboarding", timeout=5)' 2>/dev/null && { echo "  $1 backend ready"; return 0; }
    [ "$(docker inspect -f '{{.State.Running}}' $C-app)" = true ] || { echo "  $1 backend exited:"; docker logs --tail 8 $C-app 2>&1; return 1; }
    echo "  waiting for the $1 backend ($((i * 5)) s)"; sleep 5
  done
  echo "  $1 backend not ready"; docker logs --tail 8 $C-app 2>&1; return 1
}
check() { docker exec -i $C-app python -u - "$1" $ARG < "$R/compat_test.py" || { echo "  FAILED phase $1"; return 1; }; }

migrate() { # image tag: time the migration alone, then the same command without anything to do
  docker rm -f $C-app >/dev/null 2>&1
  for run in migration 'no-op'; do
    t0=$SECONDS
    docker run --rm --name $C-migrate --network $N -v $C-data:/data "${ENVS[@]}" --entrypoint flask $N:$1 db upgrade >/dev/null 2>&1 || { echo "  FAILED $run"; return 1; }
    echo "  TIME $1, $run: $((SECONDS - t0)) s (with container and app start, up to $PAR scenarios in parallel)"
  done
}

scenario() { # path database
  local UP=$1 DB=$2
  FIRST=${UP%+*}; LAST=${UP#*+}
  C=$N-${UP/+/-}-$DB
  ENVS=()
  if [ $DB = postgres ]; then
    docker run -d --name $C-db --network $N -v $C-pg:/var/lib/postgresql/data -e POSTGRES_USER=compat \
      -e POSTGRES_PASSWORD=compat-test-only -e POSTGRES_DB=compat postgres:17 >/dev/null || return 1
    for i in $(seq 1 30); do docker exec $C-db pg_isready -h 127.0.0.1 -U compat >/dev/null 2>&1 && break; echo "  waiting for postgres ($((i * 5)) s)"; sleep 5; done
    ENVS=(-e DB_DRIVER=postgresql -e DB_HOST=$C-db -e DB_PORT=5432 -e DB_USER=compat -e DB_PASSWORD=compat-test-only -e DB_NAME=compat)
  fi
  ARG=; [ "$FIRST" = 1307 ] && ARG=ordering
  echo '== 1. old backend: create test data'; start old && check seed || return 1
  echo "== 2. upgrade to #$FIRST"; migrate pr$FIRST && start pr$FIRST && check upgraded || return 1
  ARG=; [ "$LAST" = 1307 ] && ARG=ordering
  if [ "$FIRST" != "$LAST" ]; then
    echo "== 2b. staged: upgrade to #$LAST"; migrate pr$LAST && start pr$LAST && check second || return 1
  fi
  echo '== 3. old backend on the upgraded database (expected: does not start)'
  if start old; then echo '  RESULT: old backend starts on the upgraded database'; else echo '  RESULT: old backend does not start'; fi
  echo '== 4. downgrade with the new image, then old backend'
  docker rm -f $C-app >/dev/null 2>&1
  docker run --rm --name $C-migrate --network $N -v $C-data:/data "${ENVS[@]}" --entrypoint flask $N:pr$LAST db downgrade 9be931bd22d6 || { echo '  FAILED downgrade'; return 1; }
  start old && check downgraded || return 1
  echo '== 5. upgrade again'; start pr$LAST && check reupgraded || return 1
  docker rm -f $C-app $C-db >/dev/null 2>&1
  echo '  SCENARIO passed'
}

echo "######## matrix, $PAR scenarios in parallel"
JOBS=()
for UP in $PATHS; do
  for DB in $DBS; do
    while [ "$(jobs -rp | grep -vc "^$T\$")" -ge "$PAR" ]; do sleep 5; done
    { scenario $UP $DB || { echo '  SCENARIO FAILED'; touch "$W/fail-$UP-$DB"; docker rm -f $N-${UP/+/-}-$DB-app $N-${UP/+/-}-$DB-db >/dev/null 2>&1; }; } 2>&1 | sed -u "s/^/[$UP $DB] /" &
    JOBS+=($!)
  done
done
wait "${JOBS[@]}" $T
FAIL=0; ls "$W"/fail-* >/dev/null 2>&1 && { FAIL=1; ls "$W" | grep '^fail-'; }
echo "RESULT: $([ $FAIL = 0 ] && echo 'all checks passed' || echo 'at least one check failed')"
exit $FAIL
