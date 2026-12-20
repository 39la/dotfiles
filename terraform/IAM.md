# IAM design

Terraform / OpenTofu 全体の IAM 設計判断。resource の一覧はコードを正とし、ここには
「誰が何を変更できるか」と「なぜそう分けているか」だけを書く。

## 原則

- operator と runtime を分ける。
- IAM を変更できる identity を限定する。workload operator は IAM を変更できない。
- 長命な鍵を減らす。GCP operator は impersonation、AWS operator は SSO、OCI は
  用途別 API key。
- 管理者 credential は IAM / access root だけ。workload の日常 plan / apply では使わない。
- 外部で発行・保管する secret 値は Terraform で管理しない。provider 生成の
  key / token は state に残る例外として rotation 対象にする。OCI Vault の
  `secret_content` は `ignore_changes`。

## コード配置

| root / file | 内容 |
| --- | --- |
| `oci/` | workload（network / instance / volume / DNS / Bastion / Logging / Events） |
| `oci-iam/` | compartment / user / group / policy / dynamic group / budget / Vault |
| `aws/sso.tf` | Identity Center の permission set / assignment |
| `aws/iam_runtime.tf` | runtime permissions boundary |
| `gcp/` | 主 project の workload |
| `gcp-iam/` | 主 project の operator / runtime / custom role / Grafana SA |
| `observability/gcp/` | observability project の workload |
| `observability/gcp-iam/` | observability project の operator / runtime / project IAM |
| `observability/oci/identity.tf` | Connector Hub 用 dynamic group / policy |
| `observability/grafana-cloud/` | Grafana Cloud dashboard / folder |
| `observability/grafana-cloud-access/` | Grafana Cloud access policy / service account / token |
| `observability/datadog/` | Datadog dashboard |
| `observability/datadog-access/` | Datadog API key / application key |

## OCI

- `TerraformInfra`: workload。IAM は inspect のみで、`oci-iam` が作った
  compartment OCID を `always_free_compartment_ocid` で受け取る。
- `TerraformIam`: IAM / budget / Vault。tenancy 全体の user / group / policy を
  変更できるため、`oci-iam` root 専用。
- `TerraformObservability`: Streaming / Connector / APM。user / group は名前で限定。
- `TerraformStateBackend`: `tofu-state` の object のみ。
- `compose-runtime`: instance principal。GCP credentials と AWS access key の Vault
  secret 3件、metrics、log、audit の read。dynamic group は `instance_id` output を
  `oci-iam` の `compose_runtime_instance_ocid` に写した1台だけに一致する。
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

- `gcp-iam` と `observability/gcp-iam` だけが管理者 user session の default provider
  で IAM / SA key を扱う。
- workload root は default / alias provider の両方で operator SA を impersonate する。
  operator SA は鍵を持たない。
- operator SA の custom role に project IAM の変更権限は含めない。
- runtime SA は log / metric / trace の write のみ。runtime SA key は IAM root に置く。
- GCP operator の tokenCreator は、各 IAM root の `bootstrap_admin_member` で指定する。

## SaaS

- Cloudflare は token を分ける。`dns` は DNS 日常運用用、`cloudflare` は zone
  setting / security / Email Routing / Logpush 用。credential file は
  `cloudflare-dns.env` と `cloudflare-zone.env`。
- Grafana Cloud は access / dashboard / ingest / break-glass の4系統。access root
  だけが org access policy token を使い、dashboard root は stack service account
  token だけを使う。ingest は write-only。
- Datadog は access root が ingest / dashboard / operator の key を管理する。
  dashboard root は dashboard 用の API key + dashboard scope だけの application key を使う。
- New Relic は dashboard だけを Terraform 管理し、USER key は管理しない。

## state

- bucket `tofu-state` は versioning 有効、public access なし。
- state には GCP SA key、Datadog / Grafana / New Relic の一部の鍵、Logpush の
  R2 secret が載る。backend の access policy と versioning を防御線にする。
- OCI Vault の secret 値は state に入れない。

## root 分割 migration

root 分割は state をまたぐ resource 移動。workload root 側には `destroy = false` の
`removed` block を置き、移動済み resource を誤って削除しないようにしている。一方で、
新しい IAM / access root は既存 resource を自動では adopt しない。順序を変えずに行う。

1. 対象 root の `state pull` backup を取る。
2. 新しい root の `backend.hcl`、tfvars、credential env を作る。
3. key / token 以外の既存 resource を新しい root へ `tofu.sh <root> import` で adopt する。
   ID は旧 state backup か cloud console から確認する。
4. 新しい root を apply する。GCP SA key、Grafana token、Datadog key は secret 値を
   import できないため、新しい値が発行される。Grafana token は pre-split の同名 token と
   衝突しないよう `*-v2` 名で発行される。必要な値を ragenix / credential env へ写す。
5. workload / dashboard root を plan / apply する前に、旧 state に残っている moved resource を外す。
   `state_migration.tf` の候補と `tofu.sh <root> state list` を突き合わせ、存在する
   resource だけ `tofu.sh <root> state rm` する。for_each resource は instance なしの
   resource address を渡せば全 instance が外れる。`removed` block でも OpenTofu は
   forget 前に refresh するため、旧 provider alias や IAM read 権限がない root では
   この手順を省略すると plan 自体が失敗する。`state rm` は refresh しない。
6. workload / dashboard root を apply し、残った resource を reconcile する。
   `observability/gcp` では `google_project_iam_member.sink_writer` も手順5で state から外し、
   topic-level binding を作成した後、管理者 session で旧 project-level binding を削除する。
   writer identity は `tofu.sh observability/gcp state show google_logging_project_sink.logs`
   で確認できる。
7. 新しい key / token への切り替えを確認してから、旧 key / token を cloud console / CLI で revoke する。

live migration を済ませるまでは、IAM / access root と workload root の apply 順序を
運用対象として扱う。自動化した一括 apply はしない。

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
