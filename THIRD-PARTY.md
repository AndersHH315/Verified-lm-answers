# Third-party components

This project's own files are licensed under Apache-2.0; see `LICENSE` and `NOTICE`. `rules/course.rules` is
kept verbatim. All third-party components are used unmodified.

## Bundled in the jar

`rules-host/target/rules-host.jar` bundles the libraries below, unmodified, from Maven Central. The jar carries this project's
`LICENSE` and `NOTICE` as `META-INF/LICENSE` and `META-INF/NOTICE`, and every bundled library's own licence and
notice files, verbatim, under `META-INF/third-party/<artifact>/`. The same files are in `rules-host/third-party/`
in this folder, with an index (`README.txt`) that names the source of each. Each licence below is as the
library publishes it, in its POM or the parent POM that declares it.

| Component | Version | Licence |
|---|---|---|
| Apache Jena: jena-arq, jena-base, jena-core, jena-iri3986, jena-langtag, jena-shacl | 6.2.0 | Apache-2.0 |
| Apache Commons: codec 1.22.0, io 2.22.0, collections4 4.5.0, compress 1.28.0, csv 1.14.1, lang3 3.20.0 | | Apache-2.0 |
| Apache Thrift (libthrift) | 0.24.0 | Apache-2.0 |
| Caffeine | 3.2.4 | Apache-2.0 |
| Gson | 2.14.0 | Apache-2.0 |
| Error Prone annotations | 2.48.0 | Apache-2.0 |
| JSpecify | 1.0.0 | Apache-2.0 |
| RoaringBitmap | 1.6.15 | Apache-2.0 |
| Titanium JSON-LD 1.7.0, JCS 1.1.1, RDF API 1.0.0, RDF N-Quads 1.0.2 | | Apache-2.0 |
| SLF4J: jcl-over-slf4j | 2.0.18 | Apache-2.0 (its POM); its jar ships the slf4j MIT text, kept as shipped |
| SLF4J: slf4j-api, slf4j-simple | 2.0.18 | MIT |
| Dexx collection | 0.7 | MIT |
| Protocol Buffers (protobuf-java) | 4.35.1 | BSD-3-Clause |
| JSON-P Default Provider (org.glassfish:jakarta.json) | 2.0.1 | EPL-2.0 or GPL-2.0 with Classpath Exception (its `NOTICE.md` is in `rules-host/third-party/jakarta.json-2.0.1/`) |

`NOTICE` in this folder repeats, verbatim, the NOTICE files of the bundled Apache Software Foundation works.

## Installed by you from PyPI (`requirements.lock`, pinned with hashes; not included here)

| Component | Version | Licence |
|---|---|---|
| rdflib | 7.6.0 | BSD-3-Clause |
| pyparsing | 3.3.3 | MIT |

## Downloaded or pulled by you, and built where they run (not included here)

| Component | Version | Licence |
|---|---|---|
| Apache Jena Fuseki server (`jena-fuseki-server`), fetched by `scripts/fetch-fuseki.sh` | 6.2.0 | Apache-2.0 (the jar carries `LICENSE.txt` and its own `META-INF/NOTICE`) |
| Apache Jena Fuseki Docker recipe (`jena-fuseki-docker`): `entrypoint.sh` and `log4j2.properties`, used unmodified | 6.2.0 | Apache-2.0 (its `LICENSE` and `NOTICE`) |
| Eclipse Temurin JRE image (`eclipse-temurin:21-jre`, by digest `sha256:6685f53f…`) | 21.0.13.1+2, on Ubuntu 26.04 | OpenJDK: GPL-2.0 with the Classpath Exception (in the image: `/opt/java/openjdk/legal/java.base/`, `LICENSE`, `ADDITIONAL_LICENSE_INFO`, `ASSEMBLY_EXCEPTION`); the Temurin `NOTICE` in `/opt/java/openjdk`; the Ubuntu packages carry their own licences in `/usr/share/doc/*/copyright` |

## The data's vocabulary

`release/seed-20261214/vocabulary/` holds the SIFRA model files the data uses:

| Component | Version | Licence |
|---|---|---|
| SIFRA model release | v0.3.0 | Apache-2.0, `LICENSE` shipped with it (`vocabulary/v0.3.0/LICENSE`) |
| SIFRA model release | v0.2.0 | Apache-2.0, `LICENSE` shipped with it (`vocabulary/v0.2.0/LICENSE`) |
