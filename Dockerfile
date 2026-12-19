# warehouse-kbo-13270-register — owner one-shot image for the
# game 13270 source registration (ChatGPT ruling 2026-12-18).
# Same supply chain as the lane images: the exact PostgreSQL
# 18.6 base by digest, one dated Debian snapshot, exact package
# pins. Inert by default (sleep infinity); the step runs only
# when the gated start-command change invokes its runner. The
# service is temporary and deleted after its log is
# downloaded. DATABASE_URL is referenced only on this temp
# service (${{Postgres.DATABASE_URL}}), never on a standing
# service.

FROM postgres:18.6@sha256:e3d24f6906d0760bf4da0dae872415391ededefad23fd471c47dc53b0ddf3c42

ARG DEBIAN_SNAPSHOT=20251105T000000Z
ARG PYTHON3_VERSION=3.13.5-1
ARG CA_CERTIFICATES_VERSION=20250419

RUN rm -f /etc/apt/sources.list /etc/apt/sources.list.d/debian.sources \
    && printf 'deb [check-valid-until=no] http://snapshot.debian.org/archive/debian/%s trixie main\n' "$DEBIAN_SNAPSHOT" \
       > /etc/apt/sources.list \
    && apt-get update \
    && apt-get install -y --no-install-recommends python3=$PYTHON3_VERSION ca-certificates=$CA_CERTIFICATES_VERSION \
    && rm -rf /var/lib/apt/lists/* \
    && psql --version \
    && python3 --version

WORKDIR /app
COPY register_source_13270.sql run_register.sh /app/

CMD ["sleep", "infinity"]
