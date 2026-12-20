#!/usr/bin/env bash
# File-managed OIDC wiring for Portainer (design memo section 11).
# Runs on every `compose-runtime apply portainer` (prepareScript).
# Two reconciles, both idempotent:
#   1. The Pocket ID client declared in config/oidc-client.json exists,
#      with the client secret from this bundle's pocket-id-client-secret
#      (caller-supplied secrets are accepted by the Pocket ID API).
#   2. Portainer's own settings match config/oauth-settings.json
#      (AuthenticationMethod + OAuthSettings), with ClientID/ClientSecret
#      injected from the same values.
# Secret values are read as individual files from /run/compose-secrets
# (decrypted by compose-runtime from bundle-local secrets/*.age; the
# Pocket ID static API key belongs to the pocket-id bundle). The client
# ID is not a secret and lives in config.env. If a value file is absent
# the script skips without failing the deploy, so the stack itself
# never depends on them.
set -euo pipefail
cd "$(dirname "$0")"

PORTAINER_API_KEY_FILE=/run/compose-secrets/portainer/portainer-api-key
CLIENT_SECRET_FILE=/run/compose-secrets/portainer/pocket-id-client-secret
STATIC_API_KEY_FILE=/run/compose-secrets/pocket-id/static-api-key
if [ ! -r "$PORTAINER_API_KEY_FILE" ] || [ ! -r "$CLIENT_SECRET_FILE" ] || [ ! -r "$STATIC_API_KEY_FILE" ]; then
  echo "portainer prepare: secret files missing; skipping OIDC apply" >&2
  exit 0
fi
PORTAINER_API_KEY="$(cat "$PORTAINER_API_KEY_FILE")"
POCKET_ID_CLIENT_SECRET="$(cat "$CLIENT_SECRET_FILE")"
STATIC_API_KEY="$(cat "$STATIC_API_KEY_FILE")"
POCKET_ID_CLIENT_ID="$(sed -n 's/^POCKET_ID_CLIENT_ID=//p' config.env)"

POCKET_API=http://127.0.0.1:1411/api
PORTAINER_API=https://127.0.0.1:9443/api

# --- 1. Pocket ID client -------------------------------------------------
CLIENT_ID="${POCKET_ID_CLIENT_ID:?}"
client_name="$(jq -r .name config/oidc-client.json)"
callbacks="$(jq -c .callbackURLs config/oidc-client.json)"

if ! curl -sf -H "X-API-KEY: $STATIC_API_KEY" \
  "$POCKET_API/oidc/clients/$CLIENT_ID" >/dev/null 2>&1; then
  curl -sf -X POST -H "X-API-KEY: $STATIC_API_KEY" \
    -H "Content-Type: application/json" \
    -d "{\"id\":\"$CLIENT_ID\",\"name\":\"$client_name\",\"callbackURLs\":$callbacks}" \
    "$POCKET_API/oidc/clients" >/dev/null
  curl -sf -X POST -H "X-API-KEY: $STATIC_API_KEY" \
    -H "Content-Type: application/json" \
    -d "{\"secret\":\"${POCKET_ID_CLIENT_SECRET:?}\"}" \
    "$POCKET_API/oidc/clients/$CLIENT_ID/secrets" >/dev/null
  echo "portainer prepare: created Pocket ID client $CLIENT_ID"
else
  curl -sf -X PUT -H "X-API-KEY: $STATIC_API_KEY" \
    -H "Content-Type: application/json" \
    -d "{\"name\":\"$client_name\",\"callbackURLs\":$callbacks}" \
    "$POCKET_API/oidc/clients/$CLIENT_ID" >/dev/null
  echo "portainer prepare: Pocket ID client $CLIENT_ID present"
fi

# --- 2. Portainer settings ----------------------------------------------
# Wait for the (already running) Portainer API.
for _ in $(seq 1 30); do
  curl -sk -o /dev/null "$PORTAINER_API/status" && break
  sleep 2
done

current="$(curl -sk -H "X-API-Key: ${PORTAINER_API_KEY:?}" "$PORTAINER_API/settings")"
merged="$(printf '%s' "$current" | jq \
  --slurpfile desired config/oauth-settings.json \
  --arg cid "$CLIENT_ID" --arg csecret "$POCKET_ID_CLIENT_SECRET" '
  .AuthenticationMethod = $desired[0].AuthenticationMethod
  | .OAuthSettings = ((.OAuthSettings // {}) + $desired[0].OAuthSettings
      + {ClientID: $cid, ClientSecret: $csecret})
')"
printf '%s' "$merged" | curl -sfk -X PUT \
  -H "X-API-Key: $PORTAINER_API_KEY" -H "Content-Type: application/json" \
  -d @- "$PORTAINER_API/settings" >/dev/null

check="$(curl -sk -H "X-API-Key: $PORTAINER_API_KEY" "$PORTAINER_API/settings")"
printf '%s' "$check" | jq -e \
  '.AuthenticationMethod == 3 and .OAuthSettings.ClientID == "portainer"' \
  >/dev/null
echo "portainer prepare: OAuth settings applied (AuthenticationMethod=3)"
