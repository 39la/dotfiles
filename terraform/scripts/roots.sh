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
    oci \
    observability/aws \
    observability/datadog \
    observability/gcp \
    observability/grafana-cloud \
    observability/new-relic \
    observability/oci
}

tf_root_exists() {
  case "${1:-}" in
  aws | cloudflare | dns | gcp | oci | observability/aws | observability/datadog | observability/gcp | observability/grafana-cloud | observability/new-relic | observability/oci)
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
  oci) printf '%s\n' "${TERRAFORM_DIR}/oci" ;;
  observability/aws) printf '%s\n' "${TERRAFORM_DIR}/observability/aws" ;;
  observability/datadog) printf '%s\n' "${TERRAFORM_DIR}/observability/datadog" ;;
  observability/gcp) printf '%s\n' "${TERRAFORM_DIR}/observability/gcp" ;;
  observability/grafana-cloud) printf '%s\n' "${TERRAFORM_DIR}/observability/grafana-cloud" ;;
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
  cloudflare) printf '%s\n' oci-backend cloudflare ;;
  dns) printf '%s\n' oci-backend cloudflare ;;
  gcp) printf '%s\n' oci-backend gcp ;;
  oci) printf '%s\n' oci-backend oci-iam ;;
  observability/aws) printf '%s\n' aws ;;
  observability/datadog) printf '%s\n' oci-backend datadog ;;
  observability/gcp) printf '%s\n' oci-backend gcp-observability ;;
  observability/grafana-cloud) printf '%s\n' oci-backend grafana-cloud ;;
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
  gcp) printf '%s\n' gcp ;;
  observability/gcp) printf '%s\n' gcp-observability ;;
  *) return 1 ;;
  esac
}
