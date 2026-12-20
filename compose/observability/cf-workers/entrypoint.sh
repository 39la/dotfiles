#!/bin/sh
# No third-party packages are needed: the poller uses only the Python
# standard library, so there is nothing to install on first boot
# (unlike oci-audit-poller, which vendors the OCI SDK).
set -e
exec python3 -u /app/cf_workers_poller.py
