# SPDX-License-Identifier: Apache-2.0
Licence and notice files of the works bundled into rules-host.jar (runtime scope).
The build copies this folder into the jar as META-INF/third-party/. Every file is verbatim from the
source named below; nothing is edited, except that the Dexx comment markers were removed (see below).

Artifact (Maven Central)                           Licence (as published)            Files here, and where they come from
org.apache.jena:jena-{arq,base,core,iri3986,langtag,shacl}:6.2.0
                                                   Apache-2.0 (parent POM)           LICENSE, NOTICE from each jar
org.apache.commons:commons-{collections4 4.5.0,compress 1.28.0,csv 1.14.1,lang3 3.20.0},
commons-codec 1.22.0, commons-io 2.22.0             Apache-2.0 (parent POM)           LICENSE.txt, NOTICE.txt from each jar
org.apache.thrift:libthrift:0.24.0                 Apache-2.0                        LICENSE.txt, NOTICE.txt from the jar
com.github.ben-manes.caffeine:caffeine:3.2.4       Apache-2.0                        LICENSE from the jar
org.glassfish:jakarta.json:2.0.1                   EPL-2.0 or GPL-2.0 with Classpath Exception
                                                                                     LICENSE.md, NOTICE.md from the jar
org.slf4j:slf4j-api:2.0.18, slf4j-simple:2.0.18    MIT                               LICENSE.txt from each jar
org.slf4j:jcl-over-slf4j:2.0.18                    Apache-2.0 (POM)                  LICENSE.txt from the jar (it holds the
                                                                                     slf4j MIT text; kept as shipped)
com.google.protobuf:protobuf-java:4.35.1           BSD-3-Clause (parent POM)         LICENSE: no licence file in the jar or
                                                                                     sources jar; taken from the same
                                                                                     release's sdist on PyPI,
                                                                                     protobuf-7.35.1.tar.gz (sha256
                                                                                     ce115a26fe0c39a2c29973d914d327e516a6455464489fe3cd1e51a1b354f81a),
                                                                                     file protobuf-7.35.1/LICENSE
com.github.andrewoma.dexx:collection:0.7           MIT                               LICENSE: no licence file in the jar;
                                                                                     the MIT notice is the header of the
                                                                                     sources jar's .java files (identical in
                                                                                     58 entries with a valid CRC), with the
                                                                                     comment markers removed
com.apicatalog:titanium-{jcs 1.1.1,json-ld 1.7.0,rdf-api 1.0.0,rdf-n-quads 1.0.2},
com.google.code.gson:gson:2.14.0, com.google.errorprone:error_prone_annotations:2.48.0,
org.jspecify:jspecify:1.0.0, org.roaringbitmap:RoaringBitmap:1.6.15
                                                   Apache-2.0                        none: no licence or notice file in the
                                                                                     jar or sources jar; the Apache-2.0
                                                                                     text is META-INF/LICENSE

Every bundled artifact, in full (checked by scripts/check-jar-licences.py):
  com.apicatalog:titanium-jcs:1.1.1
  com.apicatalog:titanium-json-ld:1.7.0
  com.apicatalog:titanium-rdf-api:1.0.0
  com.apicatalog:titanium-rdf-n-quads:1.0.2
  com.github.andrewoma.dexx:collection:0.7
  com.github.ben-manes.caffeine:caffeine:3.2.4
  com.google.code.gson:gson:2.14.0
  com.google.errorprone:error_prone_annotations:2.48.0
  com.google.protobuf:protobuf-java:4.35.1
  commons-codec:commons-codec:1.22.0
  commons-io:commons-io:2.22.0
  org.apache.commons:commons-collections4:4.5.0
  org.apache.commons:commons-compress:1.28.0
  org.apache.commons:commons-csv:1.14.1
  org.apache.commons:commons-lang3:3.20.0
  org.apache.jena:jena-arq:6.2.0
  org.apache.jena:jena-base:6.2.0
  org.apache.jena:jena-core:6.2.0
  org.apache.jena:jena-iri3986:6.2.0
  org.apache.jena:jena-langtag:6.2.0
  org.apache.jena:jena-shacl:6.2.0
  org.apache.thrift:libthrift:0.24.0
  org.glassfish:jakarta.json:2.0.1
  org.jspecify:jspecify:1.0.0
  org.roaringbitmap:RoaringBitmap:1.6.15
  org.slf4j:jcl-over-slf4j:2.0.18
  org.slf4j:slf4j-api:2.0.18
  org.slf4j:slf4j-simple:2.0.18
