#!/usr/bin/env bash
# GCP stage-0 bootstrap: create the operator/runtime identities before the
# workload roots can run with impersonation.
#
#   ./terraform/bootstrap.sh gcp [gcp-iam|observability/gcp-iam] [--check]
#
# The workload entrypoint never creates IAM implicitly.
set -euo pipefail

umask 077

TERRAFORM_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export TERRAFORM_DIR
# shellcheck source=../scripts/roots.sh
. "${TERRAFORM_DIR}/scripts/roots.sh"
# shellcheck source=../scripts/credentials.sh
. "${TERRAFORM_DIR}/scripts/credentials.sh"

ROOT="gcp-iam"
CHECK_ONLY=""
for arg in "$@"; do
  case "$arg" in
  gcp-iam | observability/gcp-iam) ROOT="$arg" ;;
  --check) CHECK_ONLY="check" ;;
  *) tf_fail "usage: bootstrap.sh gcp [gcp-iam|observability/gcp-iam] [--check]" ;;
  esac
done

if [ "$CHECK_ONLY" = "check" ]; then
  # Check mode must work before the backend credential exists.
  tf_load_profile "$(tf_root_gcp_env "$ROOT")" || exit 1
  command -v gcloud >/dev/null 2>&1 || {
    tf_fail "gcloud is not in PATH"
    exit 1
  }
  gcloud auth print-access-token >/dev/null 2>&1 || {
    tf_fail "gcloud user session is not active; run: gcloud auth login"
    exit 1
  }
else
  tf_load_credentials "$ROOT"
fi

PROJECT="$(tf_root_gcp_project "$ROOT")"
OPERATOR_ID="$(tf_root_gcp_operator_id "$ROOT")"
OPERATOR="${OPERATOR_ID}@${PROJECT}.iam.gserviceaccount.com"
DIR="$(tf_root_dir "$ROOT")"

if [ "$CHECK_ONLY" = "check" ]; then
  if gcloud iam service-accounts describe "$OPERATOR" --project="$PROJECT" >/dev/null 2>&1; then
    printf 'operator %s exists\n' "$OPERATOR"
  else
    printf 'operator %s is missing\n' "$OPERATOR"
  fi
  exit 0
fi

tf_require_backend "$DIR"
tofu -chdir="$DIR" init -backend-config=backend.hcl -input=false >/dev/null

if gcloud iam service-accounts describe "$OPERATOR" --project="$PROJECT" >/dev/null 2>&1; then
  printf 'operator %s already exists\n' "$OPERATOR"
  exec "${TERRAFORM_DIR}/tofu.sh" "$ROOT" plan
fi

printf 'operator %s is missing\n' "$OPERATOR"

case "$ROOT" in
gcp-iam)
  gcloud services enable \
    iam.googleapis.com \
    cloudresourcemanager.googleapis.com \
    serviceusage.googleapis.com \
    compute.googleapis.com \
    billingbudgets.googleapis.com \
    --project="$PROJECT"
  ;;
observability/gcp-iam)
  gcloud services enable \
    iam.googleapis.com \
    cloudresourcemanager.googleapis.com \
    serviceusage.googleapis.com \
    logging.googleapis.com \
    pubsub.googleapis.com \
    monitoring.googleapis.com \
    cloudtrace.googleapis.com \
    --project="$PROJECT"
  ;;
esac

tofu -chdir="$DIR" apply -input=false -auto-approve
exec "${TERRAFORM_DIR}/tofu.sh" "$ROOT" plan
