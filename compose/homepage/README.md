# homepage

## 概要

gethomepage のダッシュボード。全スタックへのリンクと ping 状態を1画面に集める。
ステートレスで DB を持たず、設定はすべてバンドル内 `config/` の YAML が正本
（デプロイのたびに git から再構築される）。

- イメージ： `ghcr.io/gethomepage/homepage:v2.8.0`
- config 構成： `settings.yaml`（タイトル・テーマ・言語 ja）、`services.yaml`（タイル定義）、
  `widgets.yaml`（日時・大阪の天気・検索）、`bookmarks.yaml`（外部コンソール）、
  `docker.yaml`（Docker 連携、無効化中）、他は読み取り専用マウント用のスタブ

## 公開口とネットワーク

- Tailscale Serve： `svc:homepage` → `https://homepage.example-tailnet.ts.net`（443）→ `127.0.0.1:3005`
- タイルの状態確認はサーバー側からの ping のみ。各スタックはホストの loopback に
  出ているため、ping 先は `host.docker.internal:<ポート>`、リンク先（href）は Serve の URL
- docker.sock はマウントしない（ホスト root 相当のため）

## Bootstrap

- なし。secret ファイル自体がない（タイルは ping のみで、各サービスの API キーを未設定）

## 依存する秘密値

- なし（secret ファイルを持たない）

## 認証方式

- なし（tailnet ACL のみ）。Homepage v2 には任意のパスワード / OIDC ログインがあるが未設定。
  将来 OIDC を使う場合は client secret を暗号化 secret `secrets/homepage-env.age` に置く（config.env には書かない）

## 運用メモ

- `HOMEPAGE_ALLOWED_HOSTS` に Serve のホスト名が必須（v1 以降、API プロキシが Host を検証し、
  欠けると画面は出るのに ping / ウィジェットだけ静かに失敗する）
- Docker の自動検出を有効化する場合は、observability スタックの docker-socket-proxy
  （読み取り専用）へ `observability` ネットワーク経由で繋ぐ手順を取る（sock 直付けはしない）
- サービスウィジェット（Uptime Kuma の件数表示など）に各サービスの API キーが要る場合は、
  1つずつ secret 経由で追加する。`config/services.yaml` に平文で書かない
