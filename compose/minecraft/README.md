# minecraft

## 概要

Minecraft 1.21.1 / NeoForge のサンドボックスサーバー。mod の正は `pack/` の
packwiz 定義で、mc-router が接続に応じてサーバーを自動起動・停止する
（scale-to-zero）。詳細な pack / ワールド運用は下記の本文を参照。

- state： `/data/apps/minecraft/server`（world / config / mods は保護パス）

## 公開口とネットワーク

- **ゲーム本体： 公開 TCP 25565**（この環境で唯一インターネットに開いている口）。
  所有者は mc-router で、接続先ホスト名は config.env の `MINECRAFT_ROUTER_HOST`
  （`minecraft.saqu.la`）。未マップのホスト名や IP 直打ちは拒否される
- BlueMap（地図）： Tailscale Serve `svc:minecraft-map` → `127.0.0.1:8100`。tailnet 内のみ
- Prometheus exporter（19565）と router metrics（9182）は `observability`
  ネットワーク内のみ
- コンテナ間は外部ネットワーク `minecraft` と `observability` を共有

## Bootstrap

- なし（EULA 同意やサーバー設定は compose.yaml の環境変数で宣言済み）。
  友人はクライアントに接続先ホスト名を入れるだけ

## 依存する秘密値

- なし（secret ファイルを持たない）

## 認証方式

- ゲーム： Minecraft 公式アカウント認証（オンラインサーバー）
- BlueMap： 認証なし（読み取り専用の地図、tailnet 内のみ）
- RCON や spark の管理エンドポイントは公開しない

______________________________________________________________________

このstackはMinecraft 1.21.1 / NeoForge 21.1.248をDocker Composeで起動します。
modの正は`pack/`のpackwiz定義です。ComposeのMinecraft imageは起動時に
`packwiz-installer-bootstrap`経由でserver側modだけをインストールします。

## 現在のpack

`Createwith2`のPrismLauncher instanceを元に、クライアント専用の描画・地図modを除外し、
Create系とserver/both側のmodをpackwiz metadataへ変換しています。BlueMap、Discord Integration、
spark、Prometheus exporterもserver側modとして追加しています。

一部のローカルjar（個人ビルドのmod）は公開配布元を特定できないため、packへ自動追加していません。
これらを本番サーバーで使う場合は`/data/apps/minecraft/local-mods`へ配置します。
packwiz管理外modを残すため、`PACKWIZ_REMOVE_OLD_MODS`は`false`にしています。

CCBRとSophisticated Backpacks Create Integrationは公開配布元からmetadata化済みです。
Create Aeronautics、CBC Aeronautics Missiles、Shield Generatorsも公開配布元の固定ファイルを
packwiz metadataへ追加しています。
CurseForge APIから自動取得できない一部modは、`local-mods`へ置いたjarをサーバー起動時に
serverの`mods/`へ同期します。現在ここにはCreate Aeronautics / Egg Delight系の
ローカル取得済みjarが該当します。これらはGitへjar本体を含めません。

`ccontfix`は所有者了承済みの専用OCI Object Storage bucketからpackwiz経由で配布します。
このbucketはTerraform state bucketとは分離し、jar本体はGitやTerraform stateへ置きません。

## World

サンドボックス用に、ワールドはスーパーフラット・クリエイティブで新規生成します。
以前のワールドは、必要に応じて復旧できるよう`world.previous-*`として退避します。

## 管理

- Minecraft: public TCP 25565は`router`(mc-router)が所有する。public接続先は
  `config.env`の`MINECRAFT_ROUTER_HOST`。未マップのhost名は拒否されるため、
  IP直打ちでの接続はできない。
- BlueMap: hostのloopback TCP 8100をTailscale Service経由で公開。サーバー休止中はBlueMapも停止する
- Prometheus exporter: Dockerの`observability` network内のTCP 19565
- router metrics: Dockerの`observability` network内のTCP 9182。VictoriaMetricsの`mc-router` jobがscrapeする
- RCONやsparkの管理endpointはpublic公開しない

## Scale-to-zero

`router`(mc-router)がDocker discoveryでminecraftコンテナのlife cycleを追い、
scale-to-zero / scale-from-zeroを行う。

- クライアントが`MINECRAFT_ROUTER_HOST`へ接続すると、停止中のminecraftコンテナを起動する
- 全員切断後30分無活動でgraceful stopする（`AUTO_SCALE_DOWN_AFTER`）
- 休止中のpingにはMOTDで誘導する。Javaクライアントの接続timeoutは30秒で、
  NeoForge + packwizの起動はそれより長いため、起床直後の初回joinはタイムアウトして
  再接続で入る。
- sleep中はworldへの書き込みがなくなるため、backup前提の`server-stop-required`が
  満たしやすくなる
- Docker socketは`docker-socket-proxy`を使わずrouterへ直付けする（ro mount +
  `group_add`のdocker gid）。既存proxyは`POST: 0`でstart/stopが許可されていない

BlueMapはMojangのクライアントリソースを自動取得する設定です。リソース取得後、
`minecraft-map`のTailnet Serviceから確認できます。

packの配布URLは、state bucketとは別のpublic-read専用artifact bucketです。
クライアントは`https://objectstorage.ap-osaka-1.oraclecloud.com/n/axkzmjeteyt9/b/oci-nixcloud-minecraft-pack-2026/o/pack.toml`
をpackwiz-installerへ渡します。Terraform state bucketを再利用してはいけません。
