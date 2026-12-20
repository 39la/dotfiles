#!/usr/bin/env bash
# Validate every OpenTofu root without credentials or a remote backend.
# Used by CI and by `tofu.sh validate-all`.
set -euo pipefail

TERRAFORM_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
exec "${TERRAFORM_DIR}/tofu.sh" validate-all
