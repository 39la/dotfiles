#!/usr/bin/env bash
# AWS stage-0 readiness check.
#
# Identity Center enablement and the identity source are intentionally manual
# (they are the AWS equivalent of the OCI DEFAULT-profile bootstrap). This
# script verifies the SSO profiles and backend wiring, then runs a plan.
#
#   ./terraform/bootstrap.sh aws [aws|observability/aws] [--check]
set -euo pipefail

umask 077

TERRAFORM_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export TERRAFORM_DIR
# shellcheck source=../scripts/roots.sh
. "${TERRAFORM_DIR}/scripts/roots.sh"
# shellcheck source=../scripts/credentials.sh
. "${TERRAFORM_DIR}/scripts/credentials.sh"

ROOT="aws"
CHECK_ONLY=""
for arg in "$@"; do
  case "$arg" in
  aws | observability/aws) ROOT="$arg" ;;
  --check) CHECK_ONLY="check" ;;
  *) tf_fail "usage: bootstrap.sh aws [aws|observability/aws] [--check]" ;;
  esac
done

tf_load_credentials "$ROOT" "$CHECK_ONLY"
DIR="$(tf_root_dir "$ROOT")"
PROFILE="$(tf_root_aws_profile "$ROOT")"

printf 'root:    %s\n' "$ROOT"
printf 'profile: %s\n' "$PROFILE"
printf 'config:  %s\n' "$AWS_CONFIG_FILE"
printf 'backend: %s/backend.hcl\n' "$DIR"

if [ "$CHECK_ONLY" = "check" ]; then
  if aws sts get-caller-identity --profile "$PROFILE" >/dev/null 2>&1; then
    printf 'sso:     active\n'
  else
    printf 'sso:     login required (aws sso login --profile %s)\n' "$PROFILE"
  fi
  exit 0
fi

tf_require_backend "$DIR"
exec "${TERRAFORM_DIR}/tofu.sh" "$ROOT" plan
