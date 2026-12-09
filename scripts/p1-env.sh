#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# The Project 1 environment: Fuseki (TDB2) on 127.0.0.1:18500 and the course rules host on 127.0.0.1:18501.
#
#   scripts/p1-env.sh build                  build both images, offline (run scripts/fetch-fuseki.sh first)
#   scripts/p1-env.sh reference [RELEASE]    reference closure and derivation-gold comparison
#   scripts/p1-env.sh load [RELEASE]         load the release into a new TDB2 database and check it
#   scripts/p1-env.sh start [RELEASE]        start the stack on the loaded database and smoke-check it
#   scripts/p1-env.sh smoke [RELEASE]        every derivation question end to end: Fuseki -> rules host -> gold
#   scripts/p1-env.sh stop                   stop and remove the stack's containers
#   scripts/p1-env.sh status
#
# RELEASE is a generator output directory (default out/seed-20261214, else release/seed-20261214). The data is frozen only when the
# reference run agrees with every derivation gold: load and start refuse a release without that report.
# All output goes under out/ (databases under $P1_ENV_DIR, default out/p1-env). Only 127.0.0.1:18500 and
# 18501 are bound.
set -euo pipefail

REPO="$(cd "$(dirname "$0")/.." && pwd)"
COMPOSE=(docker compose -p sifra-course-p1 -f "$REPO/compose.p1.yaml")
FUSEKI_IMAGE=sifra-course/fuseki:6.2.0
RULES_IMAGE=sifra-course/rules-host:0.1.0
JAR="$REPO/rules-host/target/rules-host.jar"
PY="$REPO/.venv/bin/python"
PORTS=(18500 18501)
ENV_DIR="${P1_ENV_DIR:-$REPO/out/p1-env}"
case "$ENV_DIR" in "$REPO"/out/*) ;; *) echo "p1-env: P1_ENV_DIR must be under $REPO/out" >&2; exit 1;; esac

die() { echo "p1-env: $*" >&2; exit 1; }

release_dir() {
    local r="${1:-}"
    if [ -z "$r" ]; then   # the repository's generator output, else the hand-out's copy of the release
        r="$REPO/out/seed-20261214"; [ -d "$r" ] || r="$REPO/release/seed-20261214"
    fi
    [ -f "$r/dataset.trig" ] && [ -f "$r/questions.jsonl" ] || die "not a release directory: $r"
    (cd "$r" && pwd)
}

ports_free() {
    local p listeners
    listeners="$(ss -ltnH | awk '{print $4}')"
    for p in "${PORTS[@]}"; do
        # the listing is taken first; a `| grep -q` under pipefail could hide a match
        if grep -Eq "[:.]$p\$" <<<"$listeners"; then die "port $p is in use"; fi
    done
}

wait_http() { # URL
    local i
    for i in $(seq 1 60); do
        if curl -sS --fail -o /dev/null "$1" 2>/dev/null; then return 0; fi
        sleep 1
    done
    die "no answer from $1 after 60 s"
}

# The reference report must exist, say ok, and be for this release's data.
require_frozen() { # RELEASE
    local name ref
    name="$(basename "$1")"
    ref="$REPO/out/reference-$name/report.json"
    [ -f "$ref" ] || die "no reference report for $name; run: scripts/p1-env.sh reference $1"
    "$PY" -I - "$ref" "$1/dataset.trig" <<'PY' || die "the reference report does not freeze this data"
import hashlib, json, sys
r = json.load(open(sys.argv[1]))
sha = hashlib.sha256(open(sys.argv[2], "rb").read()).hexdigest()
ok = r.get("ok") is True and r["inputs"]["data_sha256"] == sha and r["derivation_gold"]["failed"] == 0
sys.exit(0 if ok else 1)
PY
}

# Per-graph triple counts of the release, and of the store, must be equal.
check_store() { # RELEASE
    local csv="$ENV_DIR/store-counts.csv"
    mkdir -p "$ENV_DIR"
    curl -sS --fail -H 'Accept: text/csv' --data-urlencode \
        'query=SELECT ?g (COUNT(*) AS ?n) WHERE { GRAPH ?g { ?s ?p ?o } } GROUP BY ?g' \
        -o "$csv" http://127.0.0.1:18500/ds/query
    "$PY" -I - "$1/dataset.trig" "$csv" <<'PY' || die "the store does not match $1/dataset.trig"
import collections, csv, sys
import rdflib
ds = rdflib.Dataset()
ds.parse(sys.argv[1], format="trig")
want = collections.Counter()
for s, p, o, g in ds.quads((None, None, None, None)):
    if g is None or g == rdflib.graph.DATASET_DEFAULT_GRAPH_ID:
        sys.exit("the release has default-graph triples")
    want[str(g)] += 1
with open(sys.argv[2], newline="") as f:
    got = {row["g"]: int(row["n"]) for row in csv.DictReader(f)}
if dict(want) != got:
    missing = sorted(set(want) - set(got)); extra = sorted(set(got) - set(want))
    diff = sorted(g for g in set(want) & set(got) if want[g] != got[g])
    print(f"graphs: release {len(want)}, store {len(got)}; missing {missing[:3]}; extra {extra[:3]}; counts differ {diff[:3]}")
    sys.exit(1)
print(f"store matches the release: {len(got)} graphs, {sum(got.values())} triples")
PY
}

cmd="${1:-}"
shift || true
case "$cmd" in
build)
    [ -f "$REPO/out/fuseki-build/FETCH-RECORD.txt" ] || die "run scripts/fetch-fuseki.sh first"
    cp "$REPO/docker/fuseki/Dockerfile" "$REPO/out/fuseki-build/context/Dockerfile"
    [ -f "$JAR" ] || die "build rules-host first: (cd rules-host && MAVEN_SKIP_RC=true ./mvnw -B package)"
    ctx="$REPO/out/rules-host-build"
    rm -rf "$ctx"
    mkdir -p "$ctx"
    cp "$JAR" "$REPO/rules/course.rules" "$REPO/docker/rules-host/Dockerfile" "$ctx/"
    # The legacy builder with no network: nothing can be downloaded during either build.
    DOCKER_BUILDKIT=0 docker build -q --network none --pull=false -t "$FUSEKI_IMAGE" "$REPO/out/fuseki-build/context"
    DOCKER_BUILDKIT=0 docker build -q --network none --pull=false -t "$RULES_IMAGE" "$ctx"
    docker image inspect "$FUSEKI_IMAGE" "$RULES_IMAGE" --format '{{index .RepoTags 0}} {{.Id}}'
    ;;
reference)
    rel="$(release_dir "${1:-}")"
    [ -f "$JAR" ] || die "build rules-host first"
    java -cp "$JAR" org.example.sifracourse.RulesHost reference --data "$rel/dataset.trig" \
        --questions "$rel/questions.jsonl" --rules "$REPO/rules/course.rules" \
        --example "$REPO/rules/example-s4.trig" --out "$REPO/out/reference-$(basename "$rel")"
    ;;
load)
    rel="$(release_dir "${1:-}")"
    require_frozen "$rel"
    db="$ENV_DIR/$(basename "$rel")/databases"
    [ -e "$db" ] && die "$db exists; remove it to load again"
    ports_free
    mkdir -p "$db/DB2"   # Fuseki 6.2.0 refuses a --loc directory that does not exist
    name=sifra-course-p1-load
    docker run -d --rm --name "$name" -p 127.0.0.1:18500:3030 -v "$db:/fuseki/databases" \
        --cap-drop ALL --security-opt no-new-privileges:true \
        "$FUSEKI_IMAGE" --ping --tdb2 --update --loc databases/DB2 /ds >/dev/null
    trap 'docker stop "$name" >/dev/null 2>&1 || true' EXIT
    sleep 2
    [ -n "$(docker ps -q -f "name=^$name\$")" ] || die "the load container exited at start"
    wait_http 'http://127.0.0.1:18500/$/ping'
    curl -sS --fail -X POST -H 'Content-Type: application/trig' --data-binary "@$rel/dataset.trig" \
        http://127.0.0.1:18500/ds >/dev/null
    check_store "$rel"
    docker stop "$name" >/dev/null
    trap - EXIT
    sha256sum "$rel/dataset.trig" > "$db/LOADED-FROM.sha256"
    echo "p1-env: loaded $rel into $db"
    ;;
start)
    rel="$(release_dir "${1:-}")"
    require_frozen "$rel"
    db="$ENV_DIR/$(basename "$rel")/databases"
    [ -f "$db/LOADED-FROM.sha256" ] || die "nothing loaded for $rel; run: scripts/p1-env.sh load $rel"
    [ "$(cut -d' ' -f1 "$db/LOADED-FROM.sha256")" = "$(sha256sum "$rel/dataset.trig" | cut -d' ' -f1)" ] \
        || die "the loaded database is not from this release's dataset.trig"
    ports_free
    P1_DB_DIR="$db" "${COMPOSE[@]}" up -d
    wait_http 'http://127.0.0.1:18500/$/ping'
    wait_http 'http://127.0.0.1:18501/health'
    check_store "$rel"
    # Read-only: SPARQL update and every graph-store write must be refused. The admin routes exist in this
    # Fuseki (FMod_Admin) and are refused to non-local clients by its LocalhostOnly filter (403); they are probed
    # here also under encoded and doubled-slash spellings, since that filter compares the raw request URI.
    refused() { # LABEL CURL-ARGS...
        local label="$1" code
        shift
        code="$(curl -sS -o /dev/null -w '%{http_code}' "$@" || true)"
        case "$code" in 2??|000) die "$label was not refused (HTTP $code)";; esac
        echo "  $label refused (HTTP $code)"
    }
    refused "SPARQL update" -X POST -H 'Content-Type: application/sparql-update' \
        --data 'INSERT DATA { <urn:x:s> <urn:x:p> <urn:x:o> }' http://127.0.0.1:18500/ds/update
    refused "graph-store upload" -X POST -H 'Content-Type: application/trig' \
        --data '<urn:x:g> { <urn:x:s> <urn:x:p> <urn:x:o> }' http://127.0.0.1:18500/ds
    check_store "$rel"
    gold="$("$PY" -I -c 'import json,sys
for l in open(sys.argv[1]):
    q = json.loads(l)
    if q.get("gold_evidence"): print(q["gold_evidence"][0]); break' "$rel/questions.jsonl")"
    [ -n "$gold" ] || die "no gold evidence graph in $rel/questions.jsonl"
    genc="$("$PY" -I -c 'import sys, urllib.parse; print(urllib.parse.quote(sys.argv[1], safe=""))' "$gold")"
    echo "  graph-store probes on gold graph $gold"
    F=http://127.0.0.1:18500
    refused "GSP PUT named graph" -X PUT -H 'Content-Type: text/turtle' --data '<urn:x:s> <urn:x:p> <urn:x:o> .' "$F/ds?graph=$genc"
    check_store "$rel"
    refused "GSP DELETE named graph" -X DELETE "$F/ds?graph=$genc"
    check_store "$rel"
    refused "GSP PUT default graph" -X PUT -H 'Content-Type: text/turtle' --data '<urn:x:s> <urn:x:p> <urn:x:o> .' "$F/ds?default"
    check_store "$rel"
    refused "POST /ds as sparql-update" -X POST -H 'Content-Type: application/sparql-update' \
        --data "DROP GRAPH <$gold>" "$F/ds"
    check_store "$rel"
    refused "PATCH /ds (RDF Patch)" -X PATCH -H 'Content-Type: application/rdf-patch' --data "D <$gold> <urn:x:p> <urn:x:o> ." "$F/ds"
    check_store "$rel"
    for path in '/$/datasets' '/%24/datasets' '//$/datasets' '//%24/datasets' '/$/backup/ds' '/%24/backup/ds' \
                '/$/compact/ds' '/%24/compact/ds'; do
        refused "admin POST $path" -X POST --path-as-is --data 'dbName=x&dbType=mem' "$F$path"
        check_store "$rel"
    done
    refused "admin DELETE /%24/datasets/ds" -X DELETE --path-as-is "$F/%24/datasets/ds"
    check_store "$rel"
    echo "p1-env: up. Fuseki http://127.0.0.1:18500/ds (read-only); rules host http://127.0.0.1:18501"
    ;;
smoke)
    rel="$(release_dir "${1:-}")"
    "$PY" -I "$REPO/scripts/p1_smoke.py" "$rel"
    ;;
stop)
    P1_DB_DIR=/nonexistent "${COMPOSE[@]}" down
    ;;
status)
    P1_DB_DIR=/nonexistent "${COMPOSE[@]}" ps
    ;;
*)
    die "usage: p1-env.sh build | reference [RELEASE] | load [RELEASE] | start [RELEASE] | smoke [RELEASE] | stop | status"
    ;;
esac
