# Observability roots

provider ごとに独立 root。Alloy の runtime credential と OpenTofu operator は
別 identity にする。

- GCP: Logging sink / Pub/Sub / runtime SA / dashboard。operator は impersonation。
- AWS: Alloy 用 CloudWatch read IAM user。operator は SSO `aws-iam-tf`。
- OCI: private Streaming / Connector Hub / APM。operator は
  `terraform-observability`。
- Grafana Cloud / New Relic / Datadog: token と dashboard。

## credential の境界

- runtime の secret は OCI Vault の `compose-secrets` から配送する。cloud log 本文は
  VictoriaLogs の local-only branch にだけ接続する。
- operator token を OCI host へ置かない。Terraform 実行環境だけで使う。
- 生成した runtime secret は ragenix に投入し、画面やログへ出さない。

## dashboard

provider-native dashboard は作るが、alert / notification channel は作らない。
alerting の正はローカル Grafana（`compose/observability/grafana/dashboards/`）。

## コマンド

```sh
cd terraform
./bootstrap.sh gcp observability/gcp --check
./tofu.sh observability/oci plan
./tofu.sh validate-all
```
