# shellcheck shell=bash
# root manifest for tofu.sh.
#
# Keep this file as the only place that knows the root layout. A new root is
# added here, plus its credential profile in credentials.sh.

tf_list_roots() {
  printf '%s\n' \
    aws \
    cloudflare \
    dns \
    gcp \
    gcp-iam \
    oci \
    oci-iam \
    observability/aws \
    observability/datadog \
    observability/datadog-access \
    observability/gcp \
    observability/gcp-iam \
    observability/grafana-cloud \
    observability/grafana-cloud-access \
    observability/new-relic \
    observability/oci
}

tf_root_exists() {
  case "${1:-}" in
  aws | cloudflare | dns | gcp | gcp-iam | oci | oci-iam | observability/aws | observability/datadog | observability/datadog-access | observability/gcp | observability/gcp-iam | observability/grafana-cloud | observability/grafana-cloud-access | observability/new-relic | observability/oci)
    return 0
    ;;
  *)
    return 1
    ;;
  esac
}

tf_root_dir() {
  case "${1:-}" in
  aws) printf '%s\n' "${TERRAFORM_DIR}/aws" ;;
  cloudflare) printf '%s\n' "${TERRAFORM_DIR}/cloudflare" ;;
  dns) printf '%s\n' "${TERRAFORM_DIR}/dns" ;;
  gcp) printf '%s\n' "${TERRAFORM_DIR}/gcp" ;;
  gcp-iam) printf '%s\n' "${TERRAFORM_DIR}/gcp-iam" ;;
  oci) printf '%s\n' "${TERRAFORM_DIR}/oci" ;;
  oci-iam) printf '%s\n' "${TERRAFORM_DIR}/oci-iam" ;;
  observability/aws) printf '%s\n' "${TERRAFORM_DIR}/observability/aws" ;;
  observability/datadog) printf '%s\n' "${TERRAFORM_DIR}/observability/datadog" ;;
  observability/datadog-access) printf '%s\n' "${TERRAFORM_DIR}/observability/datadog-access" ;;
  observability/gcp) printf '%s\n' "${TERRAFORM_DIR}/observability/gcp" ;;
  observability/gcp-iam) printf '%s\n' "${TERRAFORM_DIR}/observability/gcp-iam" ;;
  observability/grafana-cloud) printf '%s\n' "${TERRAFORM_DIR}/observability/grafana-cloud" ;;
  observability/grafana-cloud-access) printf '%s\n' "${TERRAFORM_DIR}/observability/grafana-cloud-access" ;;
  observability/new-relic) printf '%s\n' "${TERRAFORM_DIR}/observability/new-relic" ;;
  observability/oci) printf '%s\n' "${TERRAFORM_DIR}/observability/oci" ;;
  *) return 1 ;;
  esac
}

# Credential profiles are resolved by credentials.sh. "aws" is not a file: it
# selects the ~/.aws-tofu SSO profile for the root.
tf_root_credentials() {
  case "${1:-}" in
  aws) printf '%s\n' aws ;;
  cloudflare) printf '%s\n' oci-backend cloudflare-zone ;;
  dns) printf '%s\n' oci-backend cloudflare-dns ;;
  gcp) printf '%s\n' oci-backend gcp ;;
  gcp-iam) printf '%s\n' oci-backend gcp ;;
  oci) printf '%s\n' oci-backend ;;
  oci-iam) printf '%s\n' oci-backend oci-iam ;;
  observability/aws) printf '%s\n' aws ;;
  observability/datadog) printf '%s\n' oci-backend datadog-dashboard ;;
  observability/datadog-access) printf '%s\n' oci-backend datadog-access ;;
  observability/gcp) printf '%s\n' oci-backend gcp-observability ;;
  observability/gcp-iam) printf '%s\n' oci-backend gcp-observability ;;
  observability/grafana-cloud) printf '%s\n' oci-backend grafana-cloud-dashboard ;;
  observability/grafana-cloud-access) printf '%s\n' oci-backend grafana-cloud-access ;;
  observability/new-relic) printf '%s\n' oci-backend new-relic ;;
  observability/oci) printf '%s\n' oci-backend oci-observability ;;
  *) return 1 ;;
  esac
}

tf_root_aws_profile() {
  case "${1:-}" in
  aws) printf '%s\n' aws-admin ;;
  observability/aws) printf '%s\n' aws-iam-tf ;;
  *) return 1 ;;
  esac
}

tf_root_gcp_env() {
  case "${1:-}" in
  gcp | gcp-iam) printf '%s\n' gcp ;;
  observability/gcp | observability/gcp-iam) printf '%s\n' gcp-observability ;;
  *) return 1 ;;
  esac
}
