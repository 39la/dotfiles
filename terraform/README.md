# Terraform / OpenTofu

OpenTofu の root 群。module / workspace は使わない。state はすべて OCI Object
Storage の S3 互換 backend（bucket `tofu-state`）に root 別 key で置く。

```sh
./terraform/tofu.sh list
./terraform/tofu.sh doctor
./terraform/tofu.sh validate-all
./terraform/tofu.sh <root> plan
./terraform/tofu.sh <root> apply
```

root の一覧と credential profile は [scripts/roots.sh](scripts/roots.sh) と
[scripts/credentials.sh](scripts/credentials.sh) が正本。`tofu.sh` が provider
環境変数を一度クリアしてから、その root に必要なファイルだけを読む。

## credential

秘密値は `~/.config/dotfiles-terraform/`（`TF_CRED_DIR`）に置く。`cloudflare.env`
は `cloudflare` と `dns` で共有する。`~/.oci/config` の `TERRAFORM_INFRA` と
`~/.aws-tofu` の SSO profile は provider / CLI が直接読む。

repo の `.env` は Terraform から読まない。

## bootstrap

`bootstrap.sh` は stage 0 専用。日常の plan / apply では IAM を作らない。

```sh
./terraform/bootstrap.sh oci --check
./terraform/bootstrap.sh gcp --check
./terraform/bootstrap.sh aws --check
```

OCI の `tofu-state` bucket と Customer Secret Key は Terraform 管理外。
新規 state では stage 0 が作った backend / operator identity を import してから
plan する。手順は [oci/README.md](oci/README.md)。

## 規約

- 既存 resource は `prevent_destroy` を基本とし、`ignore_changes` は対象を絞る。
- 観測系の alert は provider-native に作らず、ローカル Grafana を正とする。
- CI は `validate` と `tflint` のみ。credential を CI に置かない。
- IAM の設計判断は [IAM.md](IAM.md)。
