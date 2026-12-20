#!/usr/bin/env bash
set -euo pipefail

install -d -m 0700 /data/backups/observability/grafana
if [ -s /data/apps/observability/grafana/data/grafana.db ]; then
  umask 077
  grafana_backup_timestamp="$(date -u +%Y%m%dT%H%M%SZ)"
  sqlite3 /data/apps/observability/grafana/data/grafana.db \
    ".backup '/data/backups/observability/grafana/grafana-$grafana_backup_timestamp.db'"
fi

install -d -m 0755 /data/apps/observability/victoriametrics/data
install -d -m 0755 /data/apps/observability/grafana/data
install -d -m 0755 /data/apps/observability/alloy/data
install -d -m 0755 /data/apps/observability/alloy/symb-cache
install -d -m 0755 /data/apps/observability/victorialogs/data
install -d -m 0755 /data/apps/observability/victoriatraces/data
install -d -m 0755 /data/apps/observability/pyroscope/data
install -d -m 0755 /data/apps/observability/pyroscope/data-compactor
chown -R 10002:10002 /data/apps/observability/victoriametrics/data
chown -R 472:472 /data/apps/observability/grafana/data
chown -R 473:473 /data/apps/observability/alloy/data
chown -R 10003:10003 /data/apps/observability/victorialogs/data
chown -R 10004:10004 /data/apps/observability/victoriatraces/data
chown -R 10001:10001 /data/apps/observability/pyroscope/data
chown -R 10001:10001 /data/apps/observability/pyroscope/data-compactor

# Grafana (uid 472) cannot read the root-only materialised secrets, so hand it
# an owned copy of the GCP Monitoring SA key for the $__file{} datasource value.
if [ -r /run/compose-secrets/observability/gcp-monitoring-sa-key ]; then
  install -d -m 0755 /data/apps/observability/grafana/secrets
  install -m 0400 -o 472 -g 472 /run/compose-secrets/observability/gcp-monitoring-sa-key \
    /data/apps/observability/grafana/secrets/gcp-monitoring-sa-key.pem
fi

# OCI Audit poller (uid 10005): state + raw archive, and the persistent
# vendor dir holding the pinned OCI SDK installed on first boot.
install -d -m 0755 /data/apps/observability/oci-audit-poller/data
install -d -m 0755 /data/apps/observability/oci-audit-poller/vendor
chown -R 10005:10005 /data/apps/observability/oci-audit-poller/data
chown -R 10005:10005 /data/apps/observability/oci-audit-poller/vendor

# Cloudflare Workers poller (uid 10007): state + raw archive.
install -d -m 0755 /data/apps/observability/cf-workers-poller/data
chown -R 10007:10007 /data/apps/observability/cf-workers-poller/data
