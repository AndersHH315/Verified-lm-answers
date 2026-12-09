# SPDX-License-Identifier: Apache-2.0
# Apache Jena Fuseki 6.2.0 for the course, built from Apache's own Docker recipe.
#
# Apache's Docker recipe (jena-fuseki-docker-6.2.0) is followed except for its build stage, which installs
# unpinned Alpine packages; that stage is replaced by this file. Its runtime files, entrypoint.sh and
# log4j2.properties, are used unmodified. scripts/fetch-fuseki.sh puts them and the unmodified, signature-checked
# jena-fuseki-server-6.2.0.jar into the build context; scripts/p1-env.sh build adds this file. Nothing is downloaded during the build.

FROM eclipse-temurin@sha256:6685f53f44eb3e4878625c6995e05384066e9d400df2eb18fcc7888740492ec7

# The recipe's entrypoint runs: exec "$JAVA_HOME/bin/java" $JAVA_OPTIONS -jar "${FUSEKI_DIR}/${FUSEKI_JAR}" "$@"
# JAVA_HOME comes from the base image (/opt/java/openjdk).
ENV FUSEKI_DIR=/fuseki \
    FUSEKI_JAR=jena-fuseki-server-6.2.0.jar \
    JENA_VERSION=6.2.0 \
    JAVA_OPTIONS="-Xmx2048m -Xms512m"

WORKDIR /fuseki
COPY jena-fuseki-server-6.2.0.jar entrypoint.sh log4j2.properties /fuseki/

# The recipe runs as a non-root user with uid/gid 1000; in this base image uid 1000 is the user "ubuntu".
# Fuseki 6.2.0 also needs a writable base area, /fuseki/run (FUSEKI_BASE default); the recipe's image gets it by
# owning all of /fuseki. Here only the three directories it writes are owned by that user.
RUN chmod 0555 /fuseki/entrypoint.sh \
 && chmod 0444 /fuseki/jena-fuseki-server-6.2.0.jar /fuseki/log4j2.properties \
 && mkdir -p /fuseki/databases /fuseki/logs /fuseki/run \
 && chown 1000:1000 /fuseki/databases /fuseki/logs /fuseki/run
USER 1000:1000

EXPOSE 3030
ENTRYPOINT ["./entrypoint.sh"]
CMD []
