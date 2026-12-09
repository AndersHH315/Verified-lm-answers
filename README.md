# Project 1: environment

This folder holds what you need for Project 1:
- the frozen data, its seed and the ground truth: `release/seed-20261214/` (`RELEASE.txt` names it and lists every file's sha256);
- the course rule pack (`rules/course.rules`, `rules/example-s4.trig`) and the course rules host (`rules-host/target/rules-host.jar`);
- scripts and Dockerfiles that build and run a local, read-only triple store (Apache Jena Fuseki) loaded with the data, and the rules host;
- the project text, `P1_ONBOARDING.md`, and the course rules text, `COURSE_RULES.md`.

## Prerequisites

- Docker, with Docker Compose;
- Java 21 (for `reference`, which runs the rules host on your machine);
- Python 3 with `venv`, and `curl`, `gpg` and `unzip`.

## Run

From this folder:

```sh
python3 -m venv .venv && .venv/bin/pip install --require-hashes -r requirements.lock
docker pull eclipse-temurin@sha256:6685f53f44eb3e4878625c6995e05384066e9d400df2eb18fcc7888740492ec7

scripts/fetch-fuseki.sh                               # downloads and checks Fuseki 6.2.0 and its Docker recipe (signatures and pinned sha256)
scripts/p1-env.sh build                               # both images, with no network during the build
scripts/p1-env.sh reference release/seed-20261214    # runs the rule pack over the data and checks it against the ground truth; must say OK
scripts/p1-env.sh load release/seed-20261214         # loads the data into a new database, checked graph by graph
scripts/p1-env.sh start release/seed-20261214        # starts both services and checks that the store refuses writes
scripts/p1-env.sh smoke release/seed-20261214        # every derivation question: store -> rules host -> ground truth
scripts/p1-env.sh stop
```

Everything the scripts write goes under `out/`.

## Ports

Both services listen on 127.0.0.1 only:
- **18500:** the SPARQL endpoint, `http://127.0.0.1:18500/ds/query` (read-only);
- **18501:** the rules host: `GET /health`, `GET /rules`, `POST /derive`.

## Licences

See `LICENSE`, `NOTICE` and `THIRD-PARTY.md`.
