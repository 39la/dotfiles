#!/usr/bin/env bash
set -euo pipefail

compose_root="${COMPOSE_ROOT:-/data/compose}"
current_root="${COMPOSE_CURRENT_ROOT:-${compose_root}/current}"
run_root="${COMPOSE_RUN_ROOT:-/run/compose}"
secrets_root="${COMPOSE_SECRETS_ROOT:-/run/compose-secrets}"
age_identity="${COMPOSE_AGE_IDENTITY:-/persist/var/lib/age/keys.txt}"

usage() {
  printf '%s\n' \
    'Usage:' \
    '  compose-runtime list' \
    '  compose-runtime check <service|all>' \
    '  compose-runtime receive <revision> <service|all>' \
    '  compose-runtime apply <service>' \
    '  compose-runtime secrets <service|all>' \
    '  compose-runtime inventory [--json]' \
    '  compose-runtime reset --plan <service|all>' \
    '  compose-runtime reset --yes <service|all>' \
    '  compose-runtime backup plan <service|all>' \
    '  compose-runtime cleanup --yes' \
    '  compose-runtime stop <service>' \
    '  compose-runtime health <service|all>' \
    '  compose-runtime status [service]' \
    '  compose-runtime logs <service> [container]' \
    '  compose-runtime tailnet'
}

as_root() {
  if [ "${EUID:-$(id -u)}" -eq 0 ]; then
    "$@"
  else
    sudo "$@"
  fi
}

docker_cmd() {
  as_root docker "$@"
}

require_name() {
  case "${1:-}" in
  '' | *[!A-Za-z0-9._-]*)
    echo "Invalid service or revision name: ${1:-<empty>}" >&2
    exit 2
    ;;
  esac
}

service_root() {
  require_name "$1"
  printf '%s/%s\n' "$current_root" "$1"
}

service_file() {
  printf '%s/service.json\n' "$(service_root "$1")"
}

compose_file() {
  printf '%s/compose.yaml\n' "$(service_root "$1")"
}

services() {
  [ -d "$current_root" ] || return 0
  find -L "$current_root" -mindepth 2 -maxdepth 2 -name service.json -print |
    sed "s#^${current_root}/##; s#/service.json\$##" |
    sort
}

require_service() {
  local service="${1:-}"
  require_name "$service"
  if ! services | grep -Fxq "$service"; then
    echo "Unknown or unavailable Compose service: $service" >&2
    exit 2
  fi
}

runtime_env_file() {
  local service="$1"
  local root
  root="$(service_root "$service")"
  local output="${run_root}/${service}.env"
  local temporary="${output}.tmp.$$"
  local key kind value path

  as_root mkdir -p "$run_root"
  as_root touch "$temporary"
  as_root chmod 600 "$temporary"

  if [ -f "$root/config.env" ]; then
    printf 'PUBLIC_ENV_FILE=%s\n' "$root/config.env" | as_root tee "$temporary" >/dev/null
  fi

  while IFS=$'\t' read -r key kind value; do
    [ -n "$key" ] || continue
    case "$kind" in
    path)
      if [[ "$value" = /* ]]; then
        path="$value"
      else
        path="$root/$value"
      fi
      printf '%s=%s\n' "$key" "$path" | as_root tee -a "$temporary" >/dev/null
      ;;
    value)
      printf '%s=%s\n' "$key" "$value" | as_root tee -a "$temporary" >/dev/null
      ;;
    *)
      echo "Unsupported runtimeEnvironment kind for ${service}: ${kind}" >&2
      as_root rm -f "$temporary"
      exit 1
      ;;
    esac
  done < <(
    jq -r '
      (.runtimeEnvironment // {})
      | to_entries[]
      | if (.value | type) != "object" then
          error("runtimeEnvironment values must be objects")
        elif (.value | has("path")) then
          [.key, "path", .value.path] | @tsv
        elif (.value | has("value")) then
          [.key, "value", (.value.value | tostring)] | @tsv
        else
          error("runtimeEnvironment entry must define path or value")
        end
    ' "$(service_file "$service")"
  )

  if jq -e '(.secrets // []) | length > 0' "$(service_file "$service")" >/dev/null; then
    materialize_secrets "$service" >/dev/null
    local var
    while IFS= read -r var; do
      [ -n "$var" ] || continue
      printf '%s=%s\n' "$var" "${run_root}/${service}.${var}.env" | as_root tee -a "$temporary" >/dev/null
    done < <(
      jq -r '.secrets[]? | select(.env) | (.envFile // "SECRET_ENV_FILE")' "$(service_file "$service")" | sort -u
    )
    while IFS=$'\t' read -r key value; do
      [ -n "$key" ] || continue
      printf '%s=%s\n' "$key" "${secrets_root}/${service}/${value}" | as_root tee -a "$temporary" >/dev/null
    done < <(
      jq -r '.secrets[]? | select(.pathEnv) | [.pathEnv, .name] | @tsv' "$(service_file "$service")"
    )
  fi

  as_root mv -f "$temporary" "$output"
  printf '%s\n' "$output"
}

compose_run() {
  local service="$1"
  shift
  local root env_file
  root="$(service_root "$service")"
  env_file="$(runtime_env_file "$service")"
  local args=(--project-name "$service" --file "${root}/compose.yaml")
  if [ -f "$root/config.env" ]; then
    args=(--env-file "$root/config.env" "${args[@]}")
  fi
  args+=(--env-file "$env_file")
  docker_cmd compose "${args[@]}" "$@"
}

validate_service() {
  local service="$1"
  require_service "$service"
  jq -e --arg name "$service" '
    (.name == $name)
    and ((.runtimeEnvironment // {}) | type) == "object"
    and ((.statePaths // []) | type) == "array"
    and ((.protectedStatePaths // []) | type) == "array"
    and ((.networks // []) | type) == "array"
    and ((.volumes // []) | type) == "array"
    and ((.tailnet // []) | type) == "array"
    and ((.secrets // []) | type) == "array"
    and ((.backup // {}) | type) == "object"
    and all((.secrets // [])[]?;
      (.name | type) == "string"
      and (.name | test("^[a-z0-9][a-z0-9-]*$"))
      and (((.env? // null) == null) or ((.env | type) == "string"))
      and (((.pathEnv? // null) == null) or ((.pathEnv | type) == "string"))
      and ((((.env? // null) != null) and ((.pathEnv? // null) != null)) | not)
      and (((.envFile? // null) == null) or ((.envFile | type) == "string"))
      and (((.generated? // null) == null) or (.generated == "ephemeral") or (((.generated | type) == "string") and (.generated | startswith("/"))))
      and (((.source? // null) == null) or (.source == "vault"))
      and (if (.source? // null) == "vault" then
             (((.generated? // null) == null)
               and ((.vaultSecretId | type) == "string")
               and (.vaultSecretId | test("^ocid1[.]vaultsecret[.]")))
           else
             ((.vaultSecretId? // null) == null)
           end)
    )
    and all((.runtimeEnvironment // {}) | to_entries[];
      (.value | type) == "object"
      and (((.value | has("path")) and ((.value | has("value")) | not))
        or ((.value | has("value")) and ((.value | has("path")) | not)))
    )
  ' "$(service_file "$service")" >/dev/null
  local secret_name secret_root
  secret_root="$(service_root "$service")"
  while IFS= read -r secret_name; do
    [ -n "$secret_name" ] || continue
    if [ ! -f "$secret_root/secrets/$secret_name.age" ]; then
      echo "Missing encrypted secret for ${service}: $secret_root/secrets/$secret_name.age" >&2
      exit 1
    fi
  done < <(jq -r '.secrets[]? | select(has("generated") | not) | select((.source // "age") != "vault") | .name' "$(service_file "$service")" | sort -u)
  compose_run "$service" config --quiet
}

ensure_external_resources() {
  local service="$1"
  local name
  while IFS= read -r name; do
    [ -n "$name" ] || continue
    if ! docker_cmd network inspect "$name" >/dev/null 2>&1; then
      docker_cmd network create "$name" >/dev/null
    fi
  done < <(jq -r '.networks[]?' "$(service_file "$service")")

  while IFS= read -r name; do
    [ -n "$name" ] || continue
    if ! docker_cmd volume inspect "$name" >/dev/null 2>&1; then
      docker_cmd volume create "$name" >/dev/null
    fi
  done < <(jq -r '.volumes[]?' "$(service_file "$service")")
}

materialize_secrets() {
  local service="$1"
  local root
  root="$(service_root "$service")"
  jq -e '(.secrets // []) | length > 0' "$(service_file "$service")" >/dev/null || return 0
  if jq -e '[.secrets[]? | select(has("generated") | not) | select((.source // "age") != "vault")] | length > 0' "$(service_file "$service")" >/dev/null; then
    if ! command -v rage >/dev/null 2>&1; then
      echo "rage is required to materialize secrets but was not found in PATH" >&2
      exit 1
    fi
    if [ ! -r "$age_identity" ]; then
      echo "Age identity is not readable: $age_identity" >&2
      exit 1
    fi
  fi
  local service_secrets_root="${secrets_root}/${service}"
  as_root mkdir -p "$service_secrets_root"
  as_root chmod 700 "$secrets_root" "$service_secrets_root"

  local name source target temporary
  while IFS= read -r name; do
    [ -n "$name" ] || continue
    source="$root/secrets/$name.age"
    target="${service_secrets_root}/${name}"
    if [ ! -f "$source" ]; then
      echo "Missing encrypted secret for ${service}: $source" >&2
      exit 1
    fi
    temporary="${target}.tmp.$$"
    if ! as_root rage -d -i "$age_identity" -o "$temporary" "$source"; then
      echo "Failed to decrypt secret ${name} for ${service}" >&2
      as_root rm -f "$temporary"
      exit 1
    fi
    as_root chown "root:" "$temporary"
    as_root chmod 400 "$temporary"
    as_root mv -f "$temporary" "$target"
  done < <(jq -r '.secrets[]? | select(has("generated") | not) | select((.source // "age") != "vault") | .name' "$(service_file "$service")" | sort -u)

  local vault_secret_id oci_bin content_b64
  while IFS=$'\t' read -r name vault_secret_id; do
    [ -n "$name" ] || continue
    target="${service_secrets_root}/${name}"
    temporary="${target}.tmp.$$"
    oci_bin="${COMPOSE_OCI_CLI:-oci}"
    if ! command -v "$oci_bin" >/dev/null 2>&1; then
      echo "oci CLI is required to fetch Vault secret ${name} for ${service} but was not found in PATH" >&2
      exit 1
    fi
    # Vault の値は instance principal で取得する。ホストに復号鍵は置かない。
    if ! content_b64="$(as_root "$oci_bin" secrets secret-bundle get --auth instance_principal --secret-id "$vault_secret_id" --query 'data."secret-bundle-content".content' --raw-output)"; then
      echo "Failed to fetch Vault secret ${name} for ${service}" >&2
      exit 1
    fi
    if [ -z "$content_b64" ] || [ "$content_b64" = "null" ]; then
      echo "Vault secret ${name} for ${service} returned empty content" >&2
      exit 1
    fi
    printf '%s' "$content_b64" | base64 -d | as_root tee "$temporary" >/dev/null
    as_root chown "root:" "$temporary"
    as_root chmod 400 "$temporary"
    as_root mv -f "$temporary" "$target"
  done < <(jq -r '.secrets[]? | select(.source? == "vault") | [.name, .vaultSecretId] | @tsv' "$(service_file "$service")" | sort -u)

  local generated state_path value
  while IFS=$'\t' read -r name generated; do
    [ -n "$name" ] || continue
    target="${service_secrets_root}/${name}"
    temporary="${target}.tmp.$$"
    if [ "$generated" = ephemeral ]; then
      head -c 32 /dev/urandom | base64 | tr -d '\n' | as_root tee "$temporary" >/dev/null
    else
      state_path="$generated"
      if [ ! -f "$state_path" ]; then
        as_root mkdir -p "$(dirname "$state_path")"
        head -c 32 /dev/urandom | base64 | tr -d '\n' | as_root tee "${state_path}.tmp.$$" >/dev/null
        as_root chmod 400 "${state_path}.tmp.$$"
        as_root ln "${state_path}.tmp.$$" "$state_path" 2>/dev/null || as_root rm -f "${state_path}.tmp.$$"
        as_root rm -f "${state_path}.tmp.$$"
        echo "${service}: generated persistent secret ${name}"
      fi
      as_root cp -f "$state_path" "$temporary"
    fi
    as_root chown "root:" "$temporary"
    as_root chmod 400 "$temporary"
    as_root mv -f "$temporary" "$target"
  done < <(jq -r '.secrets[]? | select(has("generated")) | [.name, (.generated | tostring)] | @tsv' "$(service_file "$service")" | sort -u)

  local var assembly env value escaped line
  while IFS= read -r var; do
    [ -n "$var" ] || continue
    assembly="${run_root}/${service}.${var}.env"
    temporary="${assembly}.tmp.$$"
    as_root mkdir -p "$run_root"
    as_root touch "$temporary"
    as_root chmod 600 "$temporary"
    while IFS=$'\t' read -r env name; do
      [ -n "$env" ] || continue
      value="$(as_root cat "${service_secrets_root}/${name}")"
      if [[ "$value" =~ ^[A-Za-z0-9_./:@%+=,-]+$ ]]; then
        line="${env}=${value}"
      else
        escaped="${value//\\/\\\\}"
        escaped="${escaped//\"/\\\"}"
        escaped="${escaped//$'\n'/\\n}"
        escaped="${escaped//$'\r'/\\r}"
        escaped="${escaped//$'\t'/\\t}"
        line="${env}=\"${escaped}\""
      fi
      printf '%s\n' "$line" | as_root tee -a "$temporary" >/dev/null
    done < <(
      jq -r --arg var "$var" '
        .secrets[]?
        | select(.env)
        | select((.envFile // "SECRET_ENV_FILE") == $var)
        | [.env, .name] | @tsv
      ' "$(service_file "$service")"
    )
    as_root mv -f "$temporary" "$assembly"
  done < <(jq -r '.secrets[]? | select(.env) | (.envFile // "SECRET_ENV_FILE")' "$(service_file "$service")" | sort -u)
}

run_prepare() {
  local service="$1"
  local script
  script="$(jq -r '.prepareScript // empty' "$(service_file "$service")")"
  [ -n "$script" ] || return 0
  case "$script" in
  /* | *..*)
    echo "Invalid prepareScript path for $service: $script" >&2
    exit 1
    ;;
  esac
  local root
  root="$(service_root "$service")"
  [ -f "$root/$script" ] || {
    echo "Missing prepareScript for $service: $root/$script" >&2
    exit 1
  }
  (cd "$root" && as_root bash "$root/$script")
}

apply_tmpfiles() {
  local service="$1"
  local temporary="${run_root}/${service}.tmpfiles.$$"
  local rules
  rules="$(jq -r '.tmpfiles[]?' "$(service_file "$service")")"
  [ -n "$rules" ] || return 0
  printf '%s\n' "$rules" | as_root tee "$temporary" >/dev/null
  as_root systemd-tmpfiles --create "$temporary"
  as_root rm -f "$temporary"
}

health_service() {
  local service="$1" ids id state health failed=0
  require_service "$service"
  ids="$(docker_cmd ps -aq --filter "label=com.docker.compose.project=$service")"
  [ -n "$ids" ] || {
    echo "$service: no compose containers" >&2
    return 1
  }
  for id in $ids; do
    state="$(docker_cmd inspect -f '{{.State.Status}}' "$id")"
    health="$(docker_cmd inspect -f '{{if .State.Health}}{{.State.Health.Status}}{{else}}none{{end}}' "$id")"
    if [ "$state" != running ] || [ "$health" = unhealthy ]; then
      echo "$service: $(docker_cmd inspect -f '{{.Name}}' "$id"): state=$state health=$health" >&2
      failed=1
    fi
  done
  [ "$failed" -eq 0 ] && echo "$service: healthy"
  return "$failed"
}

apply_service() {
  local service="$1"
  validate_service "$service"
  apply_tmpfiles "$service"
  materialize_secrets "$service"
  run_prepare "$service"
  ensure_external_resources "$service"
  compose_run "$service" down --remove-orphans || true
  compose_run "$service" up --detach --remove-orphans
}

stop_service() {
  local service="$1"
  require_service "$service"
  compose_run "$service" down --remove-orphans
}

tailnet() {
  [ -d "$current_root" ] || {
    echo "Compose runtime root does not exist: $current_root" >&2
    return 0
  }
  as_root tailscale serve reset
  local service service_name kind port target
  while IFS= read -r service; do
    [ -n "$service" ] || continue
    while IFS=$'\t' read -r service_name kind port target; do
      [ -n "$service_name" ] || continue
      case "$kind" in
      https) as_root tailscale serve --yes --service="svc:${service_name}" --https="$port" "$target" ;;
      tcp) as_root tailscale serve --yes --service="svc:${service_name}" --tcp="$port" "$target" ;;
      *)
        echo "Unsupported Tailnet endpoint kind for $service: $kind" >&2
        exit 1
        ;;
      esac
    done < <(
      jq -r --arg service "$service" '
        .tailnet[]?
        | [(.serviceName // $service),
           (if has("httpsPort") then "https" else "tcp" end),
           (if has("httpsPort") then .httpsPort else .tcpPort end),
           .target]
        | @tsv
      ' "$(service_file "$service")"
    )
  done < <(services)
}

receive() {
  local revision="$1" target="$2"
  require_name "$revision"
  local release="${compose_root}/releases/${revision}"
  as_root mkdir -p "$release" "$current_root"
  as_root tar -xzf - -C "$release"

  local service current temporary previous_target
  local -a previous_services=()
  local -a previous_targets=()

  restore_previous() {
    local index restore_service restore_target restore_current restore_temporary
    for ((index = ${#previous_services[@]} - 1; index >= 0; index--)); do
      restore_service="${previous_services[$index]}"
      restore_target="${previous_targets[$index]}"
      restore_current="${current_root}/${restore_service}"
      if [ -n "$restore_target" ]; then
        restore_temporary="${current_root}/.${restore_service}.rollback.$$"
        as_root ln -s "$restore_target" "$restore_temporary"
        as_root mv -Tf "$restore_temporary" "$restore_current"
      else
        as_root rm -f "$restore_current"
      fi
    done
  }

  switch_current() {
    local switch_service="$1" switch_release="$2" switch_current switch_temporary
    switch_current="${current_root}/${switch_service}"
    if [ -L "$switch_current" ]; then
      previous_targets+=("$(readlink "$switch_current")")
    elif [ -e "$switch_current" ]; then
      echo "Refusing to replace non-symlink Compose current entry: $switch_current" >&2
      return 1
    else
      previous_targets+=("")
    fi
    previous_services+=("$switch_service")
    switch_temporary="${current_root}/.${switch_service}.next.$$"
    as_root ln -s "$switch_release" "$switch_temporary"
    as_root mv -Tf "$switch_temporary" "$switch_current"
  }

  if [ "$target" = all ]; then
    while IFS= read -r service; do
      [ -n "$service" ] || continue
      if [ ! -f "$release/$service/service.json" ]; then
        echo "Release is missing service metadata: $service" >&2
        exit 1
      fi
      if ! switch_current "$service" "$release/$service"; then
        restore_previous
        return 1
      fi
    done < <(find "$release" -mindepth 1 -maxdepth 1 -type d -printf '%f\n' | sort)
  else
    require_name "$target"
    [ -f "$release/$target/service.json" ] || {
      echo "Release is missing service metadata: $target" >&2
      exit 1
    }
    if ! switch_current "$target" "$release/$target"; then
      restore_previous
      return 1
    fi
  fi

  if [ "$target" = all ]; then
    while IFS= read -r service; do
      [ -n "$service" ] || continue
      if ! apply_service "$service"; then
        echo "Compose activation failed; restoring previous current symlinks." >&2
        restore_previous
        for service in "${previous_services[@]}"; do
          if ! require_service "$service" >/dev/null 2>&1; then
            continue
          fi
          apply_service "$service" || echo "Rollback apply failed for $service" >&2
        done
        tailnet || true
        return 1
      fi
    done < <(find "$release" -mindepth 1 -maxdepth 1 -type d -printf '%f\n' | sort)
  elif ! apply_service "$target"; then
    echo "Compose activation failed; restoring previous current symlink." >&2
    restore_previous
    if require_service "$target" >/dev/null 2>&1; then
      apply_service "$target" || echo "Rollback apply failed for $target" >&2
    fi
    tailnet || true
    return 1
  fi

  if ! tailnet; then
    echo "Tailnet activation failed; restoring previous current symlinks." >&2
    restore_previous
    for service in "${previous_services[@]}"; do
      if ! require_service "$service" >/dev/null 2>&1; then
        continue
      fi
      apply_service "$service" || echo "Rollback apply failed for $service" >&2
    done
    tailnet || true
    return 1
  fi
  echo "Activated Compose release ${revision} (${target})"
}

require_yes() {
  if [ "${1:-}" != "--yes" ]; then
    echo "This command destroys OCI service state. Pass --yes explicitly." >&2
    exit 2
  fi
}

service_paths() {
  jq -r ".${2}[]?" "$(service_file "$1")"
}

print_plan() {
  local service="$1"
  require_service "$service"
  printf 'service: %s\ncompose project: %s\n' "$service" "$service"
  printf 'volumes: %s\nstate paths: %s\nprotected state paths: %s\nnetworks: %s\n' \
    "$(service_paths "$service" volumes | paste -sd ' ' - || true)" \
    "$(service_paths "$service" statePaths | paste -sd ' ' - || true)" \
    "$(service_paths "$service" protectedStatePaths | paste -sd ' ' - || true)" \
    "$(service_paths "$service" networks | paste -sd ' ' - || true)"
}

remove_compose_project() {
  local project="$1"
  local ids
  ids="$(docker_cmd ps -aq --filter "label=com.docker.compose.project=$project" || true)"
  if [ -n "$ids" ]; then
    docker_cmd rm -f $ids >/dev/null || true
  fi
}

reset_service() {
  local service="$1"
  require_service "$service"
  print_plan "$service"
  echo "resetting $service"
  stop_service "$service" || true
  remove_compose_project "$service"

  local volume path network
  while IFS= read -r volume; do
    [ -n "$volume" ] || continue
    if docker_cmd volume inspect "$volume" >/dev/null 2>&1; then
      echo "removing volume $volume"
      docker_cmd volume rm "$volume" >/dev/null || true
    fi
  done < <(service_paths "$service" volumes)

  while IFS= read -r path; do
    [ -n "$path" ] || continue
    if [ -e "$path" ]; then
      echo "removing path $path"
      as_root rm -rf --one-file-system "$path"
    fi
  done < <(service_paths "$service" statePaths)

  while IFS= read -r network; do
    [ -n "$network" ] || continue
    if docker_cmd network inspect "$network" >/dev/null 2>&1; then
      echo "removing network $network"
      docker_cmd network rm "$network" >/dev/null || true
    fi
  done < <(service_paths "$service" networks)

  as_root systemd-tmpfiles --create || true
  apply_service "$service"
}

backup_plan() {
  local service="$1"
  require_service "$service"
  jq -r '"service: \(.name)\nstatus: \(.backup.status // "unconfigured")\nclass: \(.backup.class // "unknown")\nconsistency: \(.backup.consistency // "unverified")\nrestore: \(.backup.restore // "unverified")\nvolumes: \((.volumes // []) | join(" "))\npaths: \((.backup.paths // []) | join(" "))"' "$(service_file "$service")"
}

cleanup_docker() {
  echo "cleaning stopped containers, unused networks, and dangling images"
  docker_cmd container prune --force >/dev/null || true
  docker_cmd network prune --force >/dev/null || true
  docker_cmd image prune --force >/dev/null || true
}

cmd="${1:-}"
shift || true
case "$cmd" in
list)
  [ "$#" -eq 0 ] || {
    usage >&2
    exit 2
  }
  services
  ;;
check)
  target="${1:-all}"
  if [ "$target" = all ]; then
    while IFS= read -r service; do validate_service "$service"; done < <(services)
  else
    validate_service "$target"
  fi
  ;;
receive)
  [ "$#" -eq 2 ] || {
    usage >&2
    exit 2
  }
  receive "$1" "$2"
  ;;
apply)
  [ "$#" -eq 1 ] || {
    usage >&2
    exit 2
  }
  require_service "$1"
  apply_service "$1"
  ;;
stop)
  [ "$#" -eq 1 ] || {
    usage >&2
    exit 2
  }
  stop_service "$1"
  ;;
inventory)
  if [ "$#" -eq 0 ] || [ "${1:-}" = "--json" ]; then
    mapfile -t files < <(services | while IFS= read -r service; do service_file "$service"; done)
    if [ "${#files[@]}" -eq 0 ]; then
      printf '{}\n'
    else
      jq -s 'map({key: .name, value: .}) | from_entries' "${files[@]}"
    fi
  else
    usage >&2
    exit 2
  fi
  ;;
reset)
  if [ "${1:-}" = --plan ]; then
    target="${2:-}"
    if [ "$target" = all ]; then
      while IFS= read -r service; do print_plan "$service"; done < <(services)
    else
      print_plan "$target"
    fi
    exit 0
  fi
  require_yes "${1:-}"
  target="${2:-}"
  if [ "$target" = all ]; then
    while IFS= read -r service; do reset_service "$service"; done < <(services)
    cleanup_docker
  else
    reset_service "$target"
  fi
  ;;
backup)
  [ "${1:-}" = plan ] || {
    usage >&2
    exit 2
  }
  target="${2:-all}"
  if [ "$target" = all ]; then
    while IFS= read -r service; do backup_plan "$service"; done < <(services)
  else
    backup_plan "$target"
  fi
  ;;
cleanup)
  [ "$#" -eq 1 ] || {
    usage >&2
    exit 2
  }
  require_yes "$1"
  cleanup_docker
  ;;
secrets)
  [ "$#" -eq 1 ] || {
    usage >&2
    exit 2
  }
  if [ "$1" = all ]; then
    while IFS= read -r service; do materialize_secrets "$service"; done < <(services)
  else
    require_service "$1"
    materialize_secrets "$1"
  fi
  ;;
health)
  target="${1:-all}"
  if [ "$target" = all ]; then
    failed=0
    while IFS= read -r service; do health_service "$service" || failed=1; done < <(services)
    exit "$failed"
  fi
  health_service "$target"
  ;;
status)
  if [ "$#" -eq 0 ]; then
    docker_cmd compose ls
    docker_cmd ps --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}'
  else
    require_service "$1"
    compose_run "$1" ps
  fi
  ;;
logs)
  [ "$#" -ge 1 ] || {
    usage >&2
    exit 2
  }
  require_service "$1"
  service="$1"
  shift
  if [ "$#" -gt 0 ]; then
    compose_run "$service" logs --follow "$@"
  else
    compose_run "$service" logs --follow
  fi
  ;;
tailnet)
  [ "$#" -eq 0 ] || {
    usage >&2
    exit 2
  }
  tailnet
  ;;
*)
  usage >&2
  exit 2
  ;;
esac
