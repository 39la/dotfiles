# observability

## 概要

oci-arm の監視一式。Grafana（画面とアラートの正本）、VictoriaMetrics / VictoriaLogs /
VictoriaTraces（メトリクス・ログ・トレースの保存）、Pyroscope（プロファイル）、
Alloy（収集・転送）、node-exporter / cAdvisor / docker-socket-proxy（ホストとコンテナの採取）、
vmauth（Victoria 系の単一入口）、vmalert（ルール評価。通知は blackhole で
Grafana のアラート正本とは並走）。

- state： `/data/apps/observability/<各コンポーネント>`。Grafana の DB は
  prepare.sh がデプロイ時にオンラインバックアップを取る（`/data/backups/observability/grafana`）
- 外部 canary への転送（Grafana Cloud / New Relic / Datadog / GCP）は Alloy から。
  有効・無効は config.env のフラグで切り替える

## 公開口とネットワーク

Tailscale Serve（すべて `https://<名前>.example-tailnet.ts.net` → loopback）：

| サービス                    | Serve 名            | 転送先          |
| --------------------------- | ------------------- | --------------- |
| Grafana                     | svc:grafana         | 127.0.0.1:3002  |
| VictoriaMetrics             | svc:victoriametrics | 127.0.0.1:8428  |
| VictoriaLogs                | svc:victorialogs    | 127.0.0.1:9428  |
| VictoriaTraces              | svc:victoriatraces  | 127.0.0.1:10428 |
| Pyroscope                   | svc:pyroscope       | 127.0.0.1:4040  |
| Alloy                       | svc:alloy           | 127.0.0.1:12345 |
| VictoriaStack 入口 (vmauth) | svc:victoriastack   | 127.0.0.1:8427  |

- OTLP 受付（4317 / 4318）は loopback のみで Serve には出していない
- コンテナ間は外部ネットワーク `observability`（minecraft スタックも参加する）
- インターネット向け公開はなし

## Bootstrap

- Grafana の初回管理者を作成する
- secret の実体化は compose-runtime が apply 時に行う（下記「依存する秘密値」）

## 依存する秘密値

暗号化 secret（bundle 内 `secrets/` に値ごと1ファイル。SaaS の API キー類は
認証手段が API キーしかないため age のまま）：

- `GRAFANA_CLOUD_API_KEY`（username 2件は識別子として config.env に置く）
- `NEW_RELIC_LICENSE_KEY`
- `DATADOG_API_KEY`
- `CF_API_TOKEN`（exporter 用。Zone Analytics: Read + Zone: Read に限定した user token）
- `CF_WORKERS_API_TOKEN`（cf-workers-poller 用。Workers Observability Read のみに限定した account token）
- `TAILSCALE_OAUTH_CLIENT_ID` / `TAILSCALE_OAUTH_CLIENT_SECRET`（exporter 用。読み取り専用9スコープの OAuth クライアント）
- GCP Monitoring Viewer SA の鍵 PEM（ファイルとして Grafana に渡される。`grafana-monitoring@saqula-479720`）

Vault 配送の secret（OCI Vault `compose-secrets` に置き、compose-runtime が
apply 時に instance principal で取得して age と同じ配置先に実体化する。
service.json では `source: "vault"` + `vaultSecretId` で宣言する）：

- `AWS_ACCESS_KEY_ID` / `AWS_SECRET_ACCESS_KEY`（Vault 名
  `observability-aws-access-key-id` / `observability-aws-secret-access-key`）
- GCP のサービスアカウント鍵（Vault 名 `observability-gcp-credentials`。
  env 形式ではなく JSON ファイルそのものとして Alloy に渡される）

### ローテーション手順（Vault 配送分）

値の発行元は Terraform（`terraform/observability/aws` の
`aws_iam_access_key.runtime`、`terraform/observability/gcp` の
`google_service_account_key.runtime`）で、git への再暗号化・コミットは不要。

1. 対象 root で `tofu apply` し、新しい output を得る
1. output を OCI Vault の該当 secret の新バージョンとして投入する
   （`oci vault secret update-base64`。値はパイプで直接渡し、ファイルや
   ログに残さない）
1. bundle を再 apply する（compose-runtime が Vault から引き直す）

### OCI の認証情報は持たない

oci-arm は OCI の VM 自身なので、OCI 向けの長期トークンや APM data key は
保持しない（旧 `OCI_APM_DATA_KEY` / `OCI_STREAM_AUTH_TOKEN` は削除済みで、
再導入しない）。将来 OCI の経路を有効化する場合は instance principal
前提で設計し直すこと。現時点の裏付け：

- 読み取り（見るだけ）は Alloy 経由が不要。Grafana の OCI Metrics
  datasource は `OCI Instance`（instance principal）で直接引いている
- APM / Monitoring の OTLP intake は `Authorization: dataKey` が唯一の
  認証で、instance principal の受け口はない。OTel Collector contrib の
  `oracleobservabilityexporter`（OCI Logging Analytics 向け logs 専用、
  `auth_type: instance_principal` 対応）は未マージで Alloy にも含まれない
- OCI Streaming の Kafka 経路（SASL/PLAIN）は auth token が必須。
  instance principal が使えるのは OCI SDK の Java 用 SASL 拡張だけで、
  Alloy の Go 実装では使えない。ログ読み取りが要る場合は Streaming /
  Logging の API を instance principal で叩く経路に置換する。
  Kafka 経路のために token を再導入はしない

### OCI Audit の取り込み（oci-audit-poller）

OCI Audit イベントは `oci-audit-poller` が Audit API（ListEvents）を
instance principal で10分間隔ポーリングし、VictoriaLogs へ入れる
（2026-11-24 追加。判断の経緯は当初「取り込まない」だったものを管理人が変更）。

- 認証は instance principal のみ。policy `instance-observability-read`
  の `read audit-events in tenancy` が根拠で、認証情報は保持しない
- イベントの raw JSON をそのまま `_msg` にし、検索フィールド
  （event_type / principal_name / ip_address 等）は派生として付与。
  raw は `/data/apps/observability/oci-audit-poller/data/raw/` にも
  日次 JSONL で残す（VictoriaLogs の保持336hより長く手元に残すため）
- 冪等性は watermark + event-id の seen 集合（重なり1時間）で担保。
  初回は直近7日をバックフィルする
- OCI SDK は初回起動時に固定バージョンを永続 vendor volume へ
  pip install する（`oci-audit/entrypoint.sh`）

## 認証方式

- **Grafana： auth.proxy**（Tailscale Serve の identity header で自動ログイン。
  新規ユーザーは自動作成され、自動付与ロールは Viewer。サインアップは無効）
  - tag 付きノード（macbook 等）からは header が付かないため、その経路では通常ログインになる
- **Victoria 系 / Pyroscope / Alloy の UI： 本体に認証機能がない**ため無認証。
  境界は tailnet ACL のみ（設計として正式採用）
- **vmauth： 単一入口として前面に置くが、現行は認証を課さない**
  （`unauthorized_user` で経路振り分けのみ。Grafana の datasource と
  vmalert はこの経由に統一）。利用者ごとの token やブラウザ SSO
  （v1.153 以降の機能）は将来課題で、その時点で secret が増える
