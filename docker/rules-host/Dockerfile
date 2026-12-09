# SPDX-License-Identifier: Apache-2.0
# The course rules host (rules-host.jar, built by the Maven wrapper) on the same pinned Temurin base as Fuseki.
# scripts/p1-env.sh build copies the jar and rules/course.rules into the build context.

FROM eclipse-temurin@sha256:6685f53f44eb3e4878625c6995e05384066e9d400df2eb18fcc7888740492ec7

WORKDIR /rules-host
COPY rules-host.jar course.rules /rules-host/
RUN chmod 0444 /rules-host/rules-host.jar /rules-host/course.rules
USER 1000:1000

EXPOSE 18501
# Inside the container it listens on all interfaces; Compose publishes it on 127.0.0.1:18501 only.
ENTRYPOINT ["java", "-Xmx1024m", "-cp", "/rules-host/rules-host.jar", "org.example.sifracourse.RulesHost", \
            "serve", "--rules", "/rules-host/course.rules", "--bind", "0.0.0.0", "--port", "18501"]
