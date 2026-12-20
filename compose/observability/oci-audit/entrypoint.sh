#!/bin/sh
# The OCI SDK is installed once into the persistent vendor directory on
# the data volume; later boots reuse it and need no network access to
# PyPI. The version is pinned to match what was verified at deploy time.
set -e

OCI_SDK_VERSION="2.192.0"
if [ ! -d /vendor/oci ]; then
  echo "[oci-audit-poller] installing oci==${OCI_SDK_VERSION} into /vendor (first boot)"
  pip install --no-cache-dir --target /vendor "oci==${OCI_SDK_VERSION}"
fi

exec python3 -u /app/oci_audit_poller.py
