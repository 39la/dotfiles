#!/usr/bin/env bash
# Stage-0 bootstrap dispatcher.
#
#   ./terraform/bootstrap.sh oci [--check]  # OCI state bucket / backend identity / operators
#   ./terraform/bootstrap.sh gcp [--check]  # GCP operator impersonation bootstrap
#   ./terraform/bootstrap.sh aws [--check]  # AWS SSO / backend readiness
#   ./terraform/bootstrap.sh doctor         # same as tofu.sh doctor
set -euo pipefail

umask 077

TERRAFORM_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export TERRAFORM_DIR

usage() {
  cat <<'EOF'
usage:
  bootstrap.sh oci [--check]
  bootstrap.sh gcp [gcp|observability/gcp] [--check]
  bootstrap.sh aws [aws|observability/aws] [--check]
  bootstrap.sh doctor
EOF
}

cmd="${1:-help}"
shift || true

case "$cmd" in
oci) exec "${TERRAFORM_DIR}/bootstrap/oci.sh" "$@" ;;
gcp) exec "${TERRAFORM_DIR}/bootstrap/gcp.sh" "$@" ;;
aws) exec "${TERRAFORM_DIR}/bootstrap/aws.sh" "$@" ;;
doctor) exec "${TERRAFORM_DIR}/tofu.sh" doctor ;;
help | -h | --help) usage ;;
*)
  usage >&2
  exit 1
  ;;
esac
