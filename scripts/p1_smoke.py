# SPDX-License-Identifier: Apache-2.0
"""End-to-end smoke check of the running Project 1 stack, as a student would use it.

For every rule-derivation question of a release:
  1. fetch its gold-evidence sets from Fuseki (127.0.0.1:18500) as N-Quads, graph names kept;
  2. post them with the question's parameters to the rules host (127.0.0.1:18501) /derive;
  3. compare the answering deductions, their rules and their premise sets with the gold.

Standard library only. Usage: python -I scripts/p1_smoke.py RELEASE_DIR
"""
from __future__ import annotations

import json
import re
import sys
import urllib.parse
import urllib.request

FUSEKI = "http://127.0.0.1:18500/ds/query"
RULES = "http://127.0.0.1:18501/derive"
CRS = "https://example.org/course#"
LOT = re.compile(r"HEAT-\d{4}")


def fetch_quads(sets: list[str]) -> bytes:
    values = " ".join(f"<{s}>" for s in sets)
    q = f"CONSTRUCT {{ GRAPH ?g {{ ?s ?p ?o }} }} WHERE {{ VALUES ?g {{ {values} }} GRAPH ?g {{ ?s ?p ?o }} }}"
    req = urllib.request.Request(FUSEKI, data=urllib.parse.urlencode({"query": q}).encode(),
                                 headers={"Accept": "application/n-quads",
                                          "Content-Type": "application/x-www-form-urlencoded"})
    with urllib.request.urlopen(req, timeout=60) as r:
        return r.read()


def derive(quads: bytes, params: dict | None) -> dict:
    url = RULES + ("?" + urllib.parse.urlencode(params) if params else "")
    req = urllib.request.Request(url, data=quads, headers={"Content-Type": "application/n-quads"})
    with urllib.request.urlopen(req, timeout=60) as r:
        return json.load(r)


def nt_split(triple: str) -> tuple[str, str, str]:
    m = re.fullmatch(r"(<[^>]*>|_:\S+) (<[^>]*>) (.*) \.", triple)
    if not m:
        raise ValueError(f"cannot read {triple!r}")
    return m.group(1), m.group(2), m.group(3)


def check(q: dict) -> list[str]:
    problems = []
    gd, ga = q["gold_derivation"], q["gold_answer"]
    quads = fetch_quads(q["gold_evidence"])
    got_sets = {line.rsplit(" ", 2)[-2] for line in quads.decode().splitlines() if line.strip()}
    if got_sets != {f"<{s}>" for s in q["gold_evidence"]}:
        problems.append(f"Fuseki returned graphs {sorted(got_sets)[:3]}..., not the gold evidence")
    res = derive(quads, q["parameters"])
    ds = res["deductions"]
    t = q["template"]
    if t == "gwp-per-tonne":
        c = gd["conclusion"]
        want = f'<{c["subject"]}> <{c["predicate"]}> "{c["value"]}"^^<http://www.w3.org/2001/XMLSchema#decimal> .'
        answering = [d for d in ds if nt_split(d["triple"])[:2] == (f'<{c["subject"]}>', f'<{c["predicate"]}>')]
        if [d["triple"] for d in answering] != [want]:
            problems.append(f"per-tonne: got {[d['triple'] for d in answering]}, want {want}")
    elif t == "recycled-threshold":
        lot = LOT.findall(q["text"])[0]
        answering = [d for d in ds if d["triple"].split(" ")[1] == f"<{CRS}meetsRecycledContentPct>"
                     and nt_split(d["triple"])[0].endswith(f"/10/{lot}>")]
        if bool(answering) != ga["value"]:
            problems.append(f"recycled: derived {bool(answering)}, gold {ga['value']}")
    elif t == "low-carbon-candidates":
        lots = set(LOT.findall(q["text"]))
        answering = [d for d in ds if d["triple"].split(" ")[1] == f"<{CRS}lowCarbonCandidate>"]
        pairs = sorted((nt_split(d["triple"])[0], nt_split(d["triple"])[2]) for d in answering)
        gold_pairs = sorted((f'<{c["subject"]}>', f'<{c["object"]}>') for c in gd["conclusions"])
        if pairs != gold_pairs:
            problems.append(f"low-carbon: {len(pairs)} conclusions differ from the {len(gold_pairs)} gold ones")
        got = sorted({s.rsplit("/10/", 1)[1].rstrip(">") for s, _ in pairs})
        if not set(got) <= lots or got != sorted(ga["items"]):
            problems.append(f"low-carbon: got {got}, gold {sorted(ga['items'])}")
    else:
        return [f"unknown template {t}"]
    rules = sorted({der["rule"] for d in answering for der in d["derivations"]})
    if rules != sorted(gd["rules"]):
        problems.append(f"rules {rules}, gold {sorted(gd['rules'])}")
    prem = sorted({s for d in answering for s in d["premise_sets"]})
    if prem != sorted(gd["premise_sets"]):
        problems.append(f"premise sets differ from gold: got {len(prem)}, gold {len(gd['premise_sets'])}")
    return problems


def main() -> int:
    release = sys.argv[1]
    qs = [json.loads(line) for line in open(f"{release}/questions.jsonl", encoding="utf-8") if line.strip()]
    qs = [q for q in qs if q["class"] == "rule-derivation"]
    failed = 0
    for q in qs:
        problems = check(q)
        if problems:
            failed += 1
            for p in problems:
                print(f"  {q['id']}: {p}")
    print(f"p1-smoke: {len(qs) - failed}/{len(qs)} derivation questions agree end to end "
          f"(Fuseki 127.0.0.1:18500 -> rules host 127.0.0.1:18501)")
    return 0 if failed == 0 and qs else 1


if __name__ == "__main__":
    sys.exit(main())
