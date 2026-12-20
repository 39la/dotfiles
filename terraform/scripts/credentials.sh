# shellcheck shell=bash
# Credential loading and environment hygiene for tofu.sh and bootstrap.sh.
#
# Rules:
# - Secrets live outside the repository, under TF_CRED_DIR (default
#   ~/.config/dotfiles-terraform) or ~/.aws-tofu for AWS SSO.
# - Every root starts from a clean provider environment. This prevents the
#   documented failure mode where OCI S3 credentials leak into the AWS
#   provider and produce InvalidClientTokenId.
# - Never print secret values. Only names and paths.

TF_CRED_DIR="${TF_CRED_DIR:-${HOME}/.config/dotfiles-terraform}"
TF_AWS_DIR="${TF_AWS_DIR:-${HOME}/.aws-tofu}"
export TF_CRED_DIR TF_AWS_DIR

tf_fail() {
  printf 'error: %s\n' "$*" >&2
  return 1
}

tf_note() {
  printf '%s\n' "$*" >&2
}

tf_require_tofu() {
  command -v tofu >/dev/null 2>&1 || tf_fail "tofu (OpenTofu) is not in PATH"
}

tf_require_file() {
  [ -f "${1:-}" ] || {
    tf_fail "missing file: ${1:-<empty>}"
    exit 1
  }
}

tf_require_var() {
  local name="${1:-}"
  if [ -z "${!name:-}" ]; then
    tf_fail "missing variable ${name} (see terraform/README.md#credential)"
    exit 1
  fi
}

# Like tf_require_var, but an explicitly empty value is accepted. Use this for
# passphrases that may legitimately be empty.
tf_require_defined() {
  local name="${1:-}"
  if [ -z "${!name+x}" ]; then
    tf_fail "missing variable ${name} (it may be empty, but must be defined)"
    exit 1
  fi
}

tf_check_file_mode() {
  local file="${1:-}" mode
  [ -e "$file" ] || return 0
  mode="$(stat -f '%Lp' "$file" 2>/dev/null || stat -c '%a' "$file" 2>/dev/null || true)"
  case "$mode" in
  600 | 400) ;;
  '') tf_note "warning: cannot read mode of $file" ;;
  *) tf_note "warning: $file has mode $mode (expected 600)" ;;
  esac
}

tf_source_env() {
  local file="${1:-}"
  tf_require_file "$file" || return 1
  tf_check_file_mode "$file"
  set -a
  # shellcheck disable=SC1090
  . "$file"
  set +a
}

# Remove provider variables inherited from the interactive shell before
# loading the profile for one root. TF_VAR_* is cleared so a stale variable
# from another root cannot silently change a plan.
tf_clear_cloud_env() {
  local var
  unset AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_SESSION_TOKEN AWS_SECURITY_TOKEN
  unset AWS_PROFILE AWS_DEFAULT_PROFILE AWS_CONFIG_FILE AWS_SHARED_CREDENTIALS_FILE
  unset GOOGLE_APPLICATION_CREDENTIALS GOOGLE_CREDENTIALS GOOGLE_OAUTH_ACCESS_TOKEN
  unset GOOGLE_CLOUD_PROJECT GOOGLE_PROJECT CLOUDSDK_CORE_PROJECT
  unset CLOUDFLARE_API_TOKEN CLOUDFLARE_ACCOUNT_ID
  unset GRAFANA_CLOUD_ACCESS_POLICY_TOKEN GRAFANA_STACK_SERVICE_ACCOUNT_TOKEN
  unset DD_API_KEY DD_APP_KEY DD_API_URL DD_SITE
  unset NEW_RELIC_API_KEY NEW_RELIC_ACCOUNT_ID NEW_RELIC_REGION
  unset OCI_CLI_PROFILE OCI_CLI_TENANCY OCI_CLI_USER OCI_CLI_FINGERPRINT
  unset OCI_CLI_KEY_FILE OCI_CLI_REGION OCI_CLI_PASSPHRASE

  for var in $(compgen -v TF_VAR_ 2>/dev/null || true); do
    unset "$var"
  done
}

tf_profile_file() {
  case "${1:-}" in
  oci-backend) printf '%s\n' "${TF_CRED_DIR}/oci-backend.env" ;;
  oci-iam) printf '%s\n' "${TF_CRED_DIR}/oci-iam.env" ;;
  oci-observability) printf '%s\n' "${TF_CRED_DIR}/oci-observability.env" ;;
  gcp) printf '%s\n' "${TF_CRED_DIR}/gcp.env" ;;
  gcp-observability) printf '%s\n' "${TF_CRED_DIR}/gcp-observability.env" ;;
  cloudflare-dns) printf '%s\n' "${TF_CRED_DIR}/cloudflare-dns.env" ;;
  cloudflare-zone) printf '%s\n' "${TF_CRED_DIR}/cloudflare-zone.env" ;;
  grafana-cloud-access) printf '%s\n' "${TF_CRED_DIR}/grafana-cloud-access.env" ;;
  grafana-cloud-dashboard) printf '%s\n' "${TF_CRED_DIR}/grafana-cloud-dashboard.env" ;;
  datadog-access) printf '%s\n' "${TF_CRED_DIR}/datadog-access.env" ;;
  datadog-dashboard) printf '%s\n' "${TF_CRED_DIR}/datadog-dashboard.env" ;;
  new-relic) printf '%s\n' "${TF_CRED_DIR}/new-relic.env" ;;
  aws) printf '%s\n' '' ;;
  *) return 1 ;;
  esac
}

tf_load_profile() {
  local profile="${1:-}" file
  file="$(tf_profile_file "$profile")" || tf_fail "unknown credential profile: $profile"

  case "$profile" in
  aws)
    # Handled by tf_prepare_aws; no file to source.
    ;;
  oci-backend)
    tf_source_env "$file"
    tf_require_var AWS_ACCESS_KEY_ID
    tf_require_var AWS_SECRET_ACCESS_KEY
    ;;
  oci-iam)
    tf_source_env "$file"
    tf_require_var TF_VAR_iam_user_ocid
    tf_require_var TF_VAR_iam_fingerprint
    tf_require_var TF_VAR_iam_private_key_path
    tf_require_file "${TF_VAR_iam_private_key_path:-}"
    tf_require_defined TF_VAR_iam_private_key_password
    ;;
  oci-observability)
    tf_source_env "$file"
    tf_require_var TF_VAR_operator_user_ocid
    tf_require_var TF_VAR_operator_fingerprint
    tf_require_var TF_VAR_operator_private_key_path
    tf_require_file "${TF_VAR_operator_private_key_path:-}"
    tf_require_defined TF_VAR_operator_private_key_password
    ;;
  gcp | gcp-observability)
    # These files only carry bootstrap identifiers (project / SA ID).
    # Normal plan/apply uses the gcloud user session and impersonation.
    if [ -f "$file" ]; then
      tf_source_env "$file"
    fi
    ;;
  cloudflare-dns | cloudflare-zone)
    tf_source_env "$file"
    tf_require_var TF_VAR_api_token
    ;;
  grafana-cloud-access)
    tf_source_env "$file"
    tf_require_var TF_VAR_operator_token
    ;;
  grafana-cloud-dashboard)
    tf_source_env "$file"
    tf_require_var TF_VAR_stack_token
    ;;
  datadog-access | datadog-dashboard)
    tf_source_env "$file"
    tf_require_var TF_VAR_api_key
    tf_require_var TF_VAR_app_key
    ;;
  new-relic)
    tf_source_env "$file"
    tf_require_var TF_VAR_api_key
    ;;
  *)
    tf_fail "unknown credential profile: $profile"
    return 1
    ;;
  esac
}

tf_prepare_aws() {
  local root="${1:-}" check_only="${2:-}"
  export AWS_CONFIG_FILE="${AWS_CONFIG_FILE:-${TF_AWS_DIR}/config}"
  export AWS_SHARED_CREDENTIALS_FILE="${AWS_SHARED_CREDENTIALS_FILE:-${TF_AWS_DIR}/credentials}"
  export AWS_PROFILE
  AWS_PROFILE="$(tf_root_aws_profile "$root")" || {
    tf_fail "no AWS profile for root $root"
    return 1
  }

  tf_require_file "$AWS_CONFIG_FILE" || return 1
  tf_require_file "$AWS_SHARED_CREDENTIALS_FILE" || return 1

  [ "$check_only" = "check" ] && return 0

  command -v aws >/dev/null 2>&1 || {
    tf_fail "aws CLI is not in PATH"
    return 1
  }
  if ! aws sts get-caller-identity >/dev/null 2>&1; then
    if [ -t 0 ]; then
      tf_note "AWS SSO session is not active; logging in as ${AWS_PROFILE}"
      aws sso login --profile "$AWS_PROFILE" >&2
    else
      tf_fail "AWS SSO session is not active; run: aws sso login --profile ${AWS_PROFILE}"
      return 1
    fi
  fi
}

tf_prepare_gcp() {
  local check_only="${1:-}"
  command -v gcloud >/dev/null 2>&1 || {
    tf_fail "gcloud is not in PATH"
    return 1
  }
  [ "$check_only" = "check" ] && return 0

  local token
  if ! token="$(gcloud auth print-access-token 2>/dev/null)"; then
    tf_fail "gcloud user session is not active; run: gcloud auth login"
    return 1
  fi
  export GOOGLE_OAUTH_ACCESS_TOKEN="$token"
  unset GOOGLE_APPLICATION_CREDENTIALS GOOGLE_CREDENTIALS
}

# tf_load_credentials <root> [check]
# In check mode, only file/var presence is verified. No network or SSO calls.
tf_load_credentials() {
  local root="${1:-}" check_only="${2:-}" profile
  tf_clear_cloud_env

  for profile in $(tf_root_credentials "$root"); do
    tf_load_profile "$profile" || return 1
  done

  case "$root" in
  aws | observability/aws) tf_prepare_aws "$root" "$check_only" || return 1 ;;
  gcp | gcp-iam | observability/gcp | observability/gcp-iam) tf_prepare_gcp "$check_only" || return 1 ;;
  esac
}

tf_require_backend() {
  local dir="${1:-}"
  if [ ! -f "${dir}/backend.hcl" ]; then
    tf_fail "missing ${dir}/backend.hcl; copy backend.hcl.example and fill <namespace>"
  fi
}

tf_root_gcp_project() {
  local root="${1:-}" default
  case "$root" in
  gcp | gcp-iam) default="saqula-479720" ;;
  observability/gcp | observability/gcp-iam) default="observability-509319" ;;
  *) return 1 ;;
  esac
  printf '%s\n' "${GCP_PROJECT_ID:-$default}"
}

tf_root_gcp_operator_id() {
  local root="${1:-}" default
  case "$root" in
  gcp | gcp-iam) default="dotfiles-gcp-tf" ;;
  observability/gcp | observability/gcp-iam) default="dotfiles-observability-tf" ;;
  *) return 1 ;;
  esac
  printf '%s\n' "${GCP_OPERATOR_SA_ID:-$default}"
}
