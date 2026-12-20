#!/usr/bin/env bash
# Single entrypoint for every OpenTofu root.
#
#   ./terraform/tofu.sh <root> <verb> [args]
#   ./terraform/tofu.sh doctor
#   ./terraform/tofu.sh validate-all
#
# Roots: run `./terraform/tofu.sh list`.
set -euo pipefail

case "$-" in
*x*)
  printf 'error: refusing to run with xtrace; secrets could leak\n' >&2
  exit 1
  ;;
esac

umask 077

TERRAFORM_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export TERRAFORM_DIR

# shellcheck source=scripts/roots.sh
. "${TERRAFORM_DIR}/scripts/roots.sh"
# shellcheck source=scripts/credentials.sh
. "${TERRAFORM_DIR}/scripts/credentials.sh"

usage() {
  cat <<'EOF'
usage:
  tofu.sh list
  tofu.sh doctor
  tofu.sh validate-all
  tofu.sh <root> <verb> [args]

verbs:
  validate   init with -backend=false and validate (no credentials)
  fmt        tofu fmt -recursive for the root
  init       load credentials, init backend, validate
  plan       init backend, validate, plan
  apply      init backend, validate, apply
  state      init backend, then pass args to tofu state
  output     init backend, then pass args to tofu output
  console    init backend, then start tofu console
  import     init backend, then pass args to tofu import
  force-unlock  init backend, then pass args to tofu force-unlock
  destroy    init backend, then destroy (explicit only)

credential directory: ~/.config/dotfiles-terraform
  set TF_CRED_DIR to override it.
EOF
}

tf_run_validate() {
  local dir="${1:-}" data_dir
  data_dir="$(mktemp -d "${TMPDIR:-/tmp}/tofu-validate.XXXXXX")"
  if ! TF_DATA_DIR="$data_dir" tofu -chdir="$dir" init -backend=false -input=false -no-color >/dev/null; then
    rm -rf "$data_dir"
    return 1
  fi
  if ! TF_DATA_DIR="$data_dir" tofu -chdir="$dir" validate -no-color; then
    rm -rf "$data_dir"
    return 1
  fi
  rm -rf "$data_dir"
}

tf_run_root() {
  local root="${1:-}" verb="${2:-plan}" dir
  root="${root#terraform/}"
  shift 2 || true

  tf_root_exists "$root" || tf_fail "unknown root: ${root}"
  dir="$(tf_root_dir "$root")"
  [ -d "$dir" ] || tf_fail "root directory does not exist: ${dir}"

  case "$verb" in
  validate)
    tf_run_validate "$dir"
    ;;
  fmt)
    tofu -chdir="$dir" fmt -recursive
    ;;
  init | plan | apply | state | output | console | import | force-unlock | destroy)
    tf_require_backend "$dir"
    tf_load_credentials "$root"
    tofu -chdir="$dir" init -backend-config=backend.hcl -input=false
    tofu -chdir="$dir" validate -no-color
    case "$verb" in
    init) ;;
    plan) tofu -chdir="$dir" plan "$@" ;;
    apply) tofu -chdir="$dir" apply "$@" ;;
    state) tofu -chdir="$dir" state "$@" ;;
    output) tofu -chdir="$dir" output "$@" ;;
    console) tofu -chdir="$dir" console "$@" ;;
    import) tofu -chdir="$dir" import "$@" ;;
    force-unlock) tofu -chdir="$dir" force-unlock "$@" ;;
    destroy) tofu -chdir="$dir" destroy "$@" ;;
    esac
    ;;
  *)
    tf_fail "unknown verb: ${verb}"
    ;;
  esac
}

tf_doctor() {
  local root dir detail status missing=0
  tf_require_tofu

  printf 'terraform: %s\n' "$TERRAFORM_DIR"
  printf 'credentials: %s\n\n' "$TF_CRED_DIR"
  printf '%-30s %s\n' 'root' 'status'

  for root in $(tf_list_roots); do
    dir="$(tf_root_dir "$root")"
    status="ok"
    detail=""

    if [ ! -d "$dir" ]; then
      status="missing"
      detail="root directory"
    elif [ ! -f "$dir/backend.hcl" ]; then
      status="needs setup"
      detail="backend.hcl"
    elif ! detail="$(tf_load_credentials "$root" check 2>&1)"; then
      status="needs setup"
    fi

    if [ "$status" != "ok" ]; then
      missing=1
    fi

    printf '%-30s %s' "$root" "$status"
    if [ -n "$detail" ]; then
      printf ' (%s)' "$(printf '%s' "$detail" | tail -n 1)"
    fi
    printf '\n'
  done

  if [ "$missing" -ne 0 ]; then
    printf '\nmissing credentials: see terraform/README.md#credential\n'
    printf 'OCI stage0:          run ./terraform/bootstrap.sh oci --check\n'
  fi
}

tf_validate_all() {
  local root dir failures=0
  tf_require_tofu

  for root in $(tf_list_roots); do
    dir="$(tf_root_dir "$root")"
    printf '==> %s\n' "$root"
    if tf_run_validate "$dir"; then
      printf '    ok\n'
    else
      printf '    failed\n' >&2
      failures=$((failures + 1))
    fi
  done

  if [ "$failures" -ne 0 ]; then
    tf_fail "${failures} root(s) failed validation"
  fi
}

main() {
  local cmd="${1:-help}" verb
  shift || true

  case "$cmd" in
  help | -h | --help) usage ;;
  list) tf_list_roots ;;
  doctor) tf_doctor ;;
  validate-all) tf_validate_all ;;
  *)
    verb="${1:-plan}"
    shift || true
    tf_run_root "$cmd" "$verb" "$@"
    ;;
  esac
}

main "$@"
