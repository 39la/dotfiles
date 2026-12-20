# Grafana dashboards

2026-11-24 の第2次整理で、全ダッシュボードを **単一フォルダ `Platform`** に集約し、
10枚に統合した。`grafana/dashboards.yaml` の provider は1つだけ
（folder `Platform` / folderUid `platform`）で、`grafana/dashboards/` 直下の
JSON をそのまま読む。Platform は `grafana/alert-rules.json` の5グループの
格納フォルダと同一であり、アラートルール側は変更していない。

| ダッシュボード | uid | 内容 |
|---|---|---|
| Overview | `platform-overview` | 全体を1枚で把握する。Golden Signals / ホスト USE 詳細 / コンテナ上位と異常 / サービスとログ / 監視基盤の健全性 / クラウド要約 / ネットワーク要約 |
| Host & Containers | `host-containers` | Node Exporter Full を土台に Host Capability & Capacity、Service Fleet、Container Detail、cAdvisor 19908 を統合。変数駆動（$node / $project / $service / $container） |
| Observability | `observability` | Observability Health、External Destinations Matrix、VM 公式5枚（VictoriaMetrics / vmalert / vmauth / VictoriaLogs / VictoriaTraces）をコンポーネントごとの行で統合。変数は $job / $instance 共通 |
| Observability Internals | `observability-internals` | 監視スタック内部の詳細 (2026-11-24 追加)。scrape 健全性 / Alloy パイプライン (processor・exporter 宛先別) / VictoriaMetrics 内部 (カーディナリティ・slow query) / VL・VT・Pyroscope / vmauth・vmalert / Grafana 自身 / ストレージ / アラート。概観は Observability、内部はこちら。Grafana 自身の系列のため scrape job `grafana` (grafana:3000/metrics) を追加 |
| OCI - Compute, Network & FinOps | `oci-vm-metrics` | OCI 独立。2026-11-24 に残り9パネルを実在メトリクスへ修正し、Network / Storage & services / FinOps の3行を追加（詳細は下記） |
| GCP - GCE Overview | `gcp-gce-overview` | GCP 独立。GCM datasource（SA grafana-monitoring）。network sent / disk / uptime を追加 |
| CloudFlare Zone Analytics | `mWxtnz5Mz` | 13133 + アカウント/R2 セクション。ゾーン系列は Free プラン制約で取得不可（下記） |
| Tailnet | `tailnet` | textfile 由来（$peer）+ exporter 24177 + Machine 24178（未配線）を統合 |
| Tor Relay and Bridge | `tor` | Tor 独立（変更なし、フォルダのみ移動） |
| Minecraft Server | `minecraft` | Minecraft 独立（変更なし、フォルダのみ移動） |
| Logs | `logs` | Logs & Errors + Cloud Logs Overview を統合 |

統合で消えたダッシュボードの元JSONは Muse VM の
`~/workspace/servers/grafana-dashboard-backup-2026-11-24/` に保管。
第1次整理のバックアップは `grafana-dashboard-backup-2026-11-23/`。

## OCI ダッシュボードの修正（2026-11-24）

oci-metrics-datasource は builder フィールドから MQL を組み立てず target の
`queryText` をそのまま実行する。旧9パネルは queryText 欠落に加え、
namespace 変数の regex が実在しない `oci_computeagent` を指していた。
実測（oci CLI の metric list + Grafana /api/ds/query）に基づき:

- CPU 2パネル: `oci_vmi_resource_utilization` / CpuUtilization（実在する唯一の
  compute 系メトリクス。同 namespace のメトリクスはこれ1つだけ）
- LoadAverage → oci_vcn / VnicConntrackUtilPercent（LoadAverage は
  computeagent 専用で agent の無いこのホストには存在しない）
- MemoryUtilization 2パネル → oci_blockstore の VolumeThrottledIOs /
  VolumeRead・WriteThroughput（MemoryUtilization は全 namespace に存在しない）
- DiskIopsRead/Written → oci_blockstore の VolumeReadOps / VolumeWriteOps
- NetworksBytesIn/Out → oci_vcn の VnicFromNetworkBytes / VnicToNetworkBytes
- 全 target に queryText / interval 5m / resourcegroup NoResourceGroup /
  tenancy を設定。namespace 変数の regex も実在 namespace へ修正。
  既定の表示範囲は now-5m から now-3h へ変更。

### 拡張（2026-11-24、無料枠 observability）

- Network 行: `oci_internet_gateway`（Bytes / Packets / PacketDrops）、
  `oci_vcn` の Security List drops、`oci_vcnip` の SubnetIpUtilization
- Storage & platform services 行: `oci_objectstorage`（StoredBytes /
  ObjectCount / AllRequests / ClientErrors）、`oci_compute_instance_health`、
  `oci_secrets`（GetSecretBundle）、`oci_bastion`（activeSessions）
- FinOps 行: Budget `example-budget`（1 JPY / 0.01 アラート）の導線と
  Always Free 枠の対比表（テキスト）+ StoredBytes / ObjectCount の stat。
  Usage API の日次 poller は設計済み・未実装（土台 policy は TF 付与済み）
- OCI 側の実体: Flow Logs（public は拒否全件 + 許可 1/100 サンプル、
  lab は全件）と Object Storage アクセスログ（read / write）を
  terraform/oci の logging.tf で有効化済み。詳細は
  `~/workspace/servers/oci-observability-free-tier-2026-11-24.md`

## exporter 配線

### Cloudflare — exporter 有効化済み。ゾーン系列は Free プラン制約で未取得

- トークン: user token `observability-cloudflare-exporter`
  （id d2d0b6d23a49fd38d033de19a642f9e7）。ポリシー: Zone Analytics Read +
  Zone Read（saqu.la / example.org）、Account Analytics Read / Workers Scripts
  Read / Account Settings Read。
- exporter は lablabs/cloudflare-exporter（digest pin）。secret は
  `cloudflare-api-token` → env ファイル経由 `CF_API_TOKEN`。
  `CF_ZONES` はゾーン ID、`FREE_TIER: "true"`。
- VictoriaMetrics に流れているのはアカウント系のみ:
  `cloudflare_r2_operation_count` / `cloudflare_r2_storage_bytes` /
  `cloudflare_r2_storage_total_bytes`。ダッシュボード上段に R2 セクションを
  追加済み（2026-11-24）。
- **ゾーン系列（cloudflare_zone_*）が取れない理由（実測で確定）**:
  exporter のゾーン集計は `httpRequests1mGroups` /
  `firewallEventsAdaptiveGroups` / `httpRequestsAdaptiveGroups` を使うが、
  Free プランのゾーンでは GraphQL が authz エラーを返す。exporter 本体も
  `FREE_TIER=true` では fetchZoneAnalytics が即 return、`false` では
  filterNonFreePlanZones が Free ゾーンを除外するため、どちらの設定でも
  Free ゾーンの系列は構造的に生成されない。13133 のゾーンパネルは
  ゾーンが有料プランになるか exporter が Free 向けデータセット
  （httpRequests1hGroups 等）に対応するまで空のまま。

### Tailscale exporter（有効化済み）

読み取り専用 OAuth クライアントを Tailscale API で作成（9スコープ）。
値は `secrets/tailscale-oauth-client-id.age` /
`secrets/tailscale-oauth-client-secret.age` に age 暗号化し、env
`TAILSCALE_OAUTH_CLIENT_ID` / `TAILSCALE_OAUTH_CLIENT_SECRET` として渡す。
TAILSCALE_TAILNET=example-tailnet.ts.net。image は Docker Hub の
`adinhodovic/tailscale-exporter` を digest pin。
統合時の注意: 24177 の mixin 式にあった cluster / namespace / job / tailnet の
空マッチャはこの exporter の系列に存在しないラベルで、付けたままだと
全パネルが空になるため統合時に除去した。Keys パネルは exporter が
`tailscale_keys_info` を出力しないため空のまま（既知）。
24178 (Machine) は tailscaled client metrics の scrape が未配線:
oci-arm の tailscaled は tailnet インターフェース経由の接続しか受けず、
VictoriaMetrics コンテナから到達できない。ホスト側 textfile 連携が残作業。

### GCP（有効化済み）

Service Account `grafana-monitoring@saqula-479720` を作成し、
saqula-479720 / observability-509319 の両方に roles/monitoring.viewer を付与。
鍵の PEM を `secrets/gcp-monitoring-sa-key.age` に age 暗号化し、
pathEnv `GCP_MONITORING_SA_KEY_FILE` で Grafana コンテナに mount、
datasources.yaml の `gcp-monitoring` datasource が `$__file{}` で読む
（datasource type はこの Grafana build では `stackdriver`）。

### AWS（未配線）

2026-11-23 に原因を確定した: Vault の AWS ペアは有効（STS で
`dotfiles-observability-alloy` が返る）が、CloudWatch Logs のロググループは
主要リージョン全てで **0件** — 対象自体が存在しないため流入が無く正常動作。
ロググループが ap-northeast-1 に作られれば自動で流入が始まる。
表示する AWS リソース自体が無いため CloudWatch datasource / YACE は入れていない。

## Observability Internals の素材制約 (2026-11-24 実測)

- Alloy の OTel receiver 系 (`otelcol_receiver_*`) は Alloy 自身の /metrics に存在しない (exporter / processor 系のみ)。入口側は processor incoming/outgoing と filter / tail-sampling のドロップで代替。exporter の traces sent 系列も無く、宛先別送信は metric points と log records のみで見る。
- VictoriaTraces は traces 0 件が実態 (データ量は stat で常時表示)。
