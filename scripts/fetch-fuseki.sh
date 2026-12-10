#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# Fetches and checks what the Fuseki image needs, into out/fuseki-build/.
#
# Sources, over TLS only: Maven Central (the server jar and Apache's Docker recipe, each with its .asc)
# and downloads.apache.org (Apache Jena's KEYS). Each download is checked against:
#   - a good OpenPGP signature by the pinned Jena release key, which must be in Apache's KEYS;
#   - the pinned sha256.
# Then the recipe's entrypoint.sh and log4j2.properties are unpacked unmodified and checked against their
# pinned sha256. The build context is out/fuseki-build/context/ (scripts/p1-env.sh build adds the Dockerfile). FETCH-RECORD.txt records every hash.
# Any failure stops the script; a TLS error is reported, never retried around.
set -euo pipefail

REPO="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$REPO/out/fuseki-build"
CENTRAL=https://repo1.maven.org/maven2/org/apache/jena
KEYS_URL=https://downloads.apache.org/jena/KEYS
JENA=6.2.0
SIGNER=D99038A1731B8B31B71549EF04C95136D236A58F
JAR=jena-fuseki-server-$JENA.jar
JAR_SHA256=2c92c598e65ab69d99820052e05f4277ed1d77980a8845f87545ad35b71a76ee
ZIP=jena-fuseki-docker-$JENA.zip
ZIP_SHA256=7a2dbc918a02adaba2a398c7cebf64c85a42d9a6717ade814acc14ca27d71c66
ENTRYPOINT_SHA256=584c2d88fc9827fba23799b7d8fb5b6b33a7facf69178377ecbf688ddc0c7eaa
LOG4J2_SHA256=787c2736d92988204c59bcbbec7d20c26ef8b5d4433b293042796f086800bf51

if [ -e "$OUT" ]; then
    echo "fetch-fuseki: $OUT exists; remove it to fetch again" >&2
    exit 1
fi
mkdir -p "$OUT/download" "$OUT/context"
# A throw-away keyring, used only to check the signatures. It lives in a short temporary folder (mode 700,
# removed on exit), not under out/: gpg-agent puts its socket in the keyring folder, and a socket path longer
# than the system allows (about 108 bytes) stops gpg-agent, so a clone in a long path would fail here.
GNUPGHOME="$(mktemp -d -t fetch-fuseki-gpg.XXXXXX)"
export GNUPGHOME
trap 'gpgconf --kill all >/dev/null 2>&1 || true; rm -rf "$GNUPGHOME"' EXIT
chmod 700 "$GNUPGHOME"
if [ "${#GNUPGHOME}" -gt 80 ]; then
    echo "fetch-fuseki: the temporary keyring path $GNUPGHOME is too long for gpg-agent's socket; set TMPDIR to a short folder, such as /tmp, and run again" >&2
    exit 1
fi

fetch() { # URL FILE
    if ! curl -sS --fail --proto =https --tlsv1.2 --max-redirs 0 -o "$2" "$1"; then
        echo "fetch-fuseki: download failed: $1 (on a TLS error: stop and report)" >&2
        exit 1
    fi
}

check_sha256() { # FILE SHA256
    local got
    got="$(sha256sum "$1" | cut -d' ' -f1)"
    if [ "$got" != "$2" ]; then
        echo "fetch-fuseki: sha256 mismatch for $1: got $got, pinned $2" >&2
        exit 1
    fi
}

check_sig() { # FILE
    local status
    status="$(gpg --batch --status-fd 1 --verify "$1.asc" "$1" 2>"$GNUPGHOME/verify.err" || true)"
    if ! grep -q "^\[GNUPG:\] VALIDSIG $SIGNER " <<<"$status"; then
        echo "fetch-fuseki: no good signature by $SIGNER on $1; gpg said:" >&2
        cat "$GNUPGHOME/verify.err" >&2
        exit 1
    fi
}

cd "$OUT/download"
fetch "$KEYS_URL" KEYS
if ! err="$(gpg --batch --quiet --import KEYS 2>&1)"; then
    echo "fetch-fuseki: gpg could not import Apache Jena's KEYS (a temporary keyring in $GNUPGHOME); gpg said:" >&2
    echo "$err" >&2
    exit 1
fi
fprs="$(gpg --batch --with-colons --fingerprint "$SIGNER" 2>/dev/null || true)"   # checked below; no grep -q in a pipe
if ! grep -q "^fpr:::::::::$SIGNER:" <<<"$fprs"; then
    echo "fetch-fuseki: the signing key $SIGNER is not in Apache Jena's KEYS" >&2
    exit 1
fi

for f in "$JAR" "$JAR.asc"; do fetch "$CENTRAL/jena-fuseki-server/$JENA/$f" "$f"; done
for f in "$ZIP" "$ZIP.asc"; do fetch "$CENTRAL/jena-fuseki-docker/$JENA/$f" "$f"; done
check_sig "$JAR"
check_sig "$ZIP"
check_sha256 "$JAR" "$JAR_SHA256"
check_sha256 "$ZIP" "$ZIP_SHA256"

# Unpack only the two runtime files, unmodified, with Python's zipfile (no shell globbing over archive names).
python3 -I - "$ZIP" "$OUT/context" <<'PY'
import sys, zipfile
zip_path, dest = sys.argv[1], sys.argv[2]
want = {"jena-fuseki-docker-6.2.0/entrypoint.sh": "entrypoint.sh",
        "jena-fuseki-docker-6.2.0/log4j2.properties": "log4j2.properties"}
with zipfile.ZipFile(zip_path) as z:
    for name, out in want.items():
        with open(f"{dest}/{out}", "wb") as f:
            f.write(z.read(name))
PY
check_sha256 "$OUT/context/entrypoint.sh" "$ENTRYPOINT_SHA256"
check_sha256 "$OUT/context/log4j2.properties" "$LOG4J2_SHA256"
cp "$JAR" "$OUT/context/$JAR"

{
    echo "fetched $(date -u +%Y-%m-%dT%H:%M:%SZ)"
    echo "signer $SIGNER (good signature on $JAR and $ZIP; key present in $KEYS_URL)"
    (cd "$OUT/download" && sha256sum KEYS "$JAR" "$ZIP")
    (cd "$OUT/context" && sha256sum entrypoint.sh log4j2.properties)
} > "$OUT/FETCH-RECORD.txt"
cat "$OUT/FETCH-RECORD.txt"
echo "fetch-fuseki: OK"
