# IAM design

Terraform / OpenTofu 全体の IAM 設計判断。resource の一覧はコードを正とし、ここには
「誰が何を変更できるか」と「なぜそう分けているか」だけを書く。

## 原則

- operator と runtime を分ける。
- IAM を変更できる identity を限定する。workload operator は IAM を変更できない。
- 長命な鍵を減らす。GCP operator は impersonation、AWS operator は SSO、OCI は
  用途別 API key。
- 管理者 credential は bootstrap だけ。日常の plan / apply では使わない。
- secret 値は Terraform で管理しない。OCI Vault の `secret_content` は
  `ignore_changes`。

## コード配置

| file | 内容 |
| --- | --- |
| `oci/iam_identity.tf` | compartment / user / group / membership |
| `oci/iam_policies.tf` | OCI policy |
| `oci/iam_runtime.tf` | instance principal の dynamic group と policy |
| `aws/sso.tf` | Identity Center の permission set / assignment |
| `aws/iam_runtime.tf` | runtime permissions boundary |
| `gcp/iam.tf` | GCP workload の operator / runtime / custom role |
| `observability/gcp/iam.tf` | observability project の operator / runtime |
| `observability/oci/identity.tf` | Connector Hub 用 dynamic group / policy |

## OCI

- `TerraformInfra`: workload（network / instance / volume / DNS / Bastion /
  Logging / Events）。IAM は inspect のみ。
- `TerraformIam`: IAM / budget / Vault。tenancy 全体の user / group / policy を
  変更できるため、この root 専用。
- `TerraformObservability`: Streaming / Connector / APM。user / group は名前で限定。
- `TerraformStateBackend`: `tofu-state` の object のみ。
- `compose-runtime`: instance principal。GCP credentials と AWS access key の Vault
  secret 3件、metrics、log、audit の read。
- 管理者 `Administrators` は break-glass。`DEFAULT` profile は stage 0 だけ。

state bucket と Customer Secret Key は Terraform 管理外。backend group / user /
policy は Terraform 管理なので、新規 state では stage 0 の後に import する。

## AWS

- `PersonalAdmin`: 人間の管理者。break-glass は root user。
- `DotfilesIamTerraform`: `dotfiles-*` の IAM user / policy のみ。runtime boundary の
  作成・版変更は Deny し、user には固定 boundary だけを付けられる。boundary の
  削除は許可しない。
- `ObservabilityTerraform`: assignment のみで inline policy なし。将来の workload
  operator 枠。
- `dotfiles-observability-runtime-boundary`: Alloy runtime user の上限。CloudWatch
  Logs の先頭 `/` の log group だけを許可する。

Identity Center の有効化と identity source は stage 0 の手作業。Terraform 外。

## GCP

- 管理者 credential（default provider）は IAM 部だけを実行する。
- operator SA は鍵を持たず、`roles/iam.serviceAccountTokenCreator` で
  impersonate する。workload 部は `google.operator` alias で実行する。
- operator SA の custom role に IAM 権限は含めない。
- runtime SA は log / metric / trace の write のみ。
- GCP operator の tokenCreator は `user+admin@example.com` に統一済み。

## SaaS

- Cloudflare は zone-scoped token 1本。`cloudflare` と `dns` で共有する。
- Grafana Cloud は operator / dashboard / ingest / break-glass の4 identity。
  ingest は write-only。
- Datadog は ingest API key と dashboard 用 app key を分ける。
- New Relic は dashboard だけを Terraform 管理し、USER key は管理しない。

## state

- bucket `tofu-state` は versioning 有効、public access なし。
- state には GCP SA key、Datadog / Grafana / New Relic の一部の鍵、Logpush の
  R2 secret が載る。backend の access policy と versioning を防御線にする。
- OCI Vault の secret 値は state に入れない。

## 運用

- bootstrap: OCI は `bootstrap.sh oci`、GCP は `bootstrap.sh gcp`。AWS Identity
  Center は手作業。
- break-glass: OCI `Administrators`、AWS root、GCP 管理者、Grafana の user token。
- rotation: 対象 identity を1つずつ更新し、`tofu.sh doctor` と `plan` で確認する。
  operator と runtime を同時に rotation しない。

## 既知のギャップ

- `ObservabilityTerraform` は assignment だけ。使わないなら削除候補。
- `TerraformInfra` の `cloudevents-rules in tenancy` は tenancy 全体。Events rule を
  tenancy に置くための例外。
- IAM の drift を自動検出する仕組みはない。`plan` とこの文書を定期的に確認する。
- OCI の PSM policy は service-owned。statement は Terraform で追わない。
