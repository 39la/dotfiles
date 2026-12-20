#!/usr/bin/env bash
# OCI stage-0 bootstrap. Idempotent; safe to re-run.
#
# Creates:
#   - tofu-state bucket (versioning enabled)
#   - TerraformStateBackend group / terraform-backend user / policy
#   - Customer Secret Key for the S3-compatible backend
#   - TerraformIam group / terraform-iam user / policy / API key
#   - ~/.config/dotfiles-terraform/oci-backend.env (mode 600)
#   - ~/.config/dotfiles-terraform/oci-iam.env (mode 600)
#   - backend.hcl from backend.hcl.example
#
# Requires the administrator profile DEFAULT for this stage only.
set -euo pipefail

umask 077

TERRAFORM_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export TERRAFORM_DIR
# shellcheck source=../scripts/credentials.sh
. "${TERRAFORM_DIR}/scripts/credentials.sh"

CHECK_ONLY=0
[ "${1:-}" = "--check" ] && CHECK_ONLY=1
export CHECK_ONLY

command -v oci >/dev/null 2>&1 || tf_fail "oci CLI is not in PATH"
command -v python3 >/dev/null 2>&1 || tf_fail "python3 is not in PATH"

if [ "$CHECK_ONLY" = 0 ]; then
  mkdir -p "$TF_CRED_DIR"
  chmod 700 "$TF_CRED_DIR"
fi

python3 - <<'PY'
import json
import os
import re
import subprocess
import sys

TERRAFORM_DIR = os.environ["TERRAFORM_DIR"]
CRED_DIR = os.environ["TF_CRED_DIR"]
CHECK = os.environ.get("CHECK_ONLY") == "1"
BACKEND_ENV = os.path.join(CRED_DIR, "oci-backend.env")
IAM_ENV = os.path.join(CRED_DIR, "oci-iam.env")
IAM_KEY = os.path.join(CRED_DIR, "terraform-iam.pem")
BACKEND_EXAMPLES = {
    root: os.path.join(TERRAFORM_DIR, root, "backend.hcl.example")
    for root in ("oci", "oci-iam")
}


def run(args, profile="DEFAULT", allow_fail=False):
    proc = subprocess.run(
        ["oci", *args, "--profile", profile],
        capture_output=True,
        text=True,
    )
    if proc.returncode != 0:
        if allow_fail:
            return None
        print("oci failed:", " ".join(args[:4]), file=sys.stderr)
        print(proc.stderr[-400:], file=sys.stderr)
        sys.exit(1)
    if not proc.stdout.strip():
        return []
    return json.loads(proc.stdout)["data"]


def find(args, name):
    data = run(args)
    for item in data if isinstance(data, list) else [data]:
        if item.get("name") == name:
            return item["id"]
    return None


def write_private(path, content):
    os.makedirs(os.path.dirname(path), mode=0o700, exist_ok=True)
    fd = os.open(path, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
    with os.fdopen(fd, "w") as handle:
        handle.write(content)
    os.chmod(path, 0o600)


def status(ok, label):
    print(("  OK   " if ok else "  MISS ") + label)


def env_value(path, key):
    if not os.path.exists(path):
        return None
    with open(path) as handle:
        for line in handle:
            if line.startswith(key + "="):
                return line.split("=", 1)[1].strip()
    return None


tenancy = None
tfvars = os.path.join(TERRAFORM_DIR, "oci-iam", "terraform.tfvars")
if os.path.exists(tfvars):
    match = re.search(r'tenancy_ocid\s*=\s*"([^"]+)"', open(tfvars).read())
    if match:
        tenancy = match.group(1)

if not tenancy:
    print("  MISS tenancy_ocid in terraform/oci-iam/terraform.tfvars", file=sys.stderr)
    sys.exit(1)

compartment = find(
    ["iam", "compartment", "list", "--compartment-id", tenancy],
    "AlwaysFreeCompaerment",
) or tenancy

namespace = run(["os", "ns", "get"])
buckets = run(["os", "bucket", "list", "--compartment-id", compartment])
has_bucket = any(bucket.get("name") == "tofu-state" for bucket in buckets)
status(has_bucket, "bucket tofu-state")
if not has_bucket and not CHECK:
    run(
        [
            "os",
            "bucket",
            "create",
            "--namespace-name",
            namespace,
            "--compartment-id",
            compartment,
            "--name",
            "tofu-state",
            "--public-access-type",
            "NoPublicAccess",
            "--versioning",
            "Enabled",
        ]
    )
    print("  -> created bucket tofu-state")

backend_group = find(
    ["iam", "group", "list", "--compartment-id", tenancy], "TerraformStateBackend"
)
backend_user = find(
    ["iam", "user", "list", "--compartment-id", tenancy], "terraform-backend"
)
status(bool(backend_group), "group TerraformStateBackend")
status(bool(backend_user), "user terraform-backend")

if not CHECK and not backend_group:
    backend_group = run(
        [
            "iam",
            "group",
            "create",
            "--compartment-id",
            tenancy,
            "--name",
            "TerraformStateBackend",
            "--description",
            "OpenTofu Object Storage backend access",
        ]
    )["id"]
    print("  -> created group TerraformStateBackend")

if not CHECK and not backend_user:
    backend_user = run(
        [
            "iam",
            "user",
            "create",
            "--compartment-id",
            tenancy,
            "--name",
            "terraform-backend",
            "--description",
            "OpenTofu Object Storage backend user",
            "--email",
            "terraform-backend@example.com",
        ]
    )["id"]
    print("  -> created user terraform-backend")

if not CHECK and backend_group and backend_user:
    members = run(
        ["iam", "user", "list-groups", "--user-id", backend_user, "--compartment-id", tenancy]
    )
    if not any(member.get("id") == backend_group for member in members):
        run(
            [
                "iam",
                "group",
                "add-user",
                "--group-id",
                backend_group,
                "--user-id",
                backend_user,
            ]
        )
        print("  -> added terraform-backend to TerraformStateBackend")

backend_policy = find(
    ["iam", "policy", "list", "--compartment-id", tenancy], "opentofu-state-backend"
)
if not CHECK and not backend_policy:
    run(
        [
            "iam",
            "policy",
            "create",
            "--compartment-id",
            tenancy,
            "--name",
            "opentofu-state-backend",
            "--description",
            "Least-privilege access for the OpenTofu S3 backend bucket",
            "--statements",
            json.dumps(
                [
                    "Allow group TerraformStateBackend to read buckets in compartment AlwaysFreeCompaerment",
                    "Allow group TerraformStateBackend to manage objects in compartment AlwaysFreeCompaerment where all {target.bucket.name='tofu-state'}",
                ]
            ),
        ]
    )
    print("  -> created policy opentofu-state-backend")
status(bool(backend_policy), "policy opentofu-state-backend")

has_backend_env = os.path.exists(BACKEND_ENV) and os.path.getsize(BACKEND_ENV) > 0
status(has_backend_env, "oci-backend.env")
if not CHECK and not has_backend_env and backend_user:
    secret = run(
        [
            "iam",
            "customer-secret-key",
            "create",
            "--display-name",
            "opentofu-state-backend",
            "--user-id",
            backend_user,
        ]
    )
    write_private(
        BACKEND_ENV,
        "AWS_ACCESS_KEY_ID=%s\nAWS_SECRET_ACCESS_KEY=%s\n"
        % (secret["id"], secret["key"]),
    )
    print("  -> wrote %s (secret value not displayed)" % BACKEND_ENV)

iam_group = find(["iam", "group", "list", "--compartment-id", tenancy], "TerraformIam")
iam_user = find(["iam", "user", "list", "--compartment-id", tenancy], "terraform-iam")
iam_policy = find(["iam", "policy", "list", "--compartment-id", tenancy], "terraform-iam")
status(bool(iam_group), "group TerraformIam")
status(bool(iam_user), "user terraform-iam")
status(bool(iam_policy), "policy terraform-iam")

if not CHECK and not iam_group:
    iam_group = run(
        [
            "iam",
            "group",
            "create",
            "--compartment-id",
            tenancy,
            "--name",
            "TerraformIam",
            "--description",
            "OpenTofu IAM/budget operator for the oci-iam root",
        ]
    )["id"]
    print("  -> created group TerraformIam")

if not CHECK and not iam_user:
    iam_user = run(
        [
            "iam",
            "user",
            "create",
            "--compartment-id",
            tenancy,
            "--name",
            "terraform-iam",
            "--description",
            "OpenTofu IAM/budget operator for the oci-iam root",
            "--email",
            "terraform-iam@example.com",
        ]
    )["id"]
    print("  -> created user terraform-iam")

if not CHECK and iam_group and iam_user:
    members = run(
        ["iam", "user", "list-groups", "--user-id", iam_user, "--compartment-id", tenancy]
    )
    if not any(member.get("id") == iam_group for member in members):
        run(
            [
                "iam",
                "group",
                "add-user",
                "--group-id",
                iam_group,
                "--user-id",
                iam_user,
            ]
        )
        print("  -> added terraform-iam to TerraformIam")

if not CHECK and not iam_policy:
    run(
        [
            "iam",
            "policy",
            "create",
            "--compartment-id",
            tenancy,
            "--name",
            "terraform-iam",
            "--description",
            "Least-privilege IAM and budget management for the oci-iam Terraform root",
            "--statements",
            json.dumps(
                [
                    "Allow group TerraformIam to manage compartments in tenancy",
                    "Allow group TerraformIam to manage users in tenancy",
                    "Allow group TerraformIam to manage groups in tenancy",
                    "Allow group TerraformIam to manage policies in tenancy",
                    "Allow group TerraformIam to manage usage-budgets in tenancy",
                    "Allow group TerraformIam to manage dynamic-groups in tenancy",
                    "Allow group TerraformIam to manage vaults in compartment AlwaysFreeCompaerment",
                    "Allow group TerraformIam to manage keys in compartment AlwaysFreeCompaerment",
                    "Allow group TerraformIam to manage secrets in compartment AlwaysFreeCompaerment",
                ]
            ),
        ]
    )
    print("  -> created policy terraform-iam")

if iam_user:
    keys = run(["iam", "user", "api-key", "list", "--user-id", iam_user])
    if not keys and not CHECK:
        os.makedirs(CRED_DIR, mode=0o700, exist_ok=True)
        subprocess.run(
            ["openssl", "genrsa", "-out", IAM_KEY, "2048"],
            check=True,
            capture_output=True,
        )
        os.chmod(IAM_KEY, 0o600)
        public_key = IAM_KEY + ".pub"
        subprocess.run(
            ["openssl", "rsa", "-pubout", "-in", IAM_KEY, "-out", public_key],
            check=True,
            capture_output=True,
        )
        run(
            [
                "iam",
                "user",
                "api-key",
                "upload",
                "--user-id",
                iam_user,
                "--key-file",
                public_key,
            ]
        )
        os.unlink(public_key)
        keys = run(["iam", "user", "api-key", "list", "--user-id", iam_user])
        print("  -> created terraform-iam API key")

    if keys:
        fingerprint = keys[0].get("fingerprint")
        if fingerprint:
            current = env_value(IAM_ENV, "TF_VAR_iam_fingerprint")
            if not CHECK and not os.path.exists(IAM_ENV):
                write_private(
                    IAM_ENV,
                    'TF_VAR_iam_user_ocid="%s"\n'
                    'TF_VAR_iam_fingerprint="%s"\n'
                    'TF_VAR_iam_private_key_path="%s"\n'
                    'TF_VAR_iam_private_key_password=""\n'
                    % (iam_user, fingerprint, IAM_KEY),
                )
                print("  -> wrote %s" % IAM_ENV)
            elif current and current.strip('"') != fingerprint:
                print(
                    "  WARN %s has a different fingerprint than the live API key"
                    % IAM_ENV
                )
            status(os.path.exists(IAM_ENV), "oci-iam.env")
        else:
            status(False, "terraform-iam API key fingerprint")
    else:
        status(False, "terraform-iam API key")

if not os.path.exists(IAM_KEY):
    print("  WARN %s is missing; re-upload or recreate the API key" % IAM_KEY)

for backend_root in ("oci", "oci-iam"):
    backend_hcl = os.path.join(TERRAFORM_DIR, backend_root, "backend.hcl")
    if not os.path.exists(backend_hcl):
        if not CHECK:
            template = open(BACKEND_EXAMPLES[backend_root]).read()
            write_private(backend_hcl, template.replace("<namespace>", namespace))
            print("  -> wrote %s" % backend_hcl)
        else:
            status(False, "%s backend.hcl" % backend_root)
    else:
        status(True, "%s backend.hcl" % backend_root)
PY

if [ "$CHECK_ONLY" = 1 ]; then
  exit 0
fi

"${TERRAFORM_DIR}/tofu.sh" oci-iam plan
