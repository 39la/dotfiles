# portainer

## 概要

Portainer CE（LTS）。oci-arm 上の全コンテナの状態確認と操作のための管理画面。
`/var/run/docker.sock` を直接マウントしているため、この画面へのログインは
実質ホスト root 相当の権限になる。

- イメージ： `portainer/portainer-ce:lts`（digest 固定）
- state： `/data/apps/portainer/data`（設定 DB はここ。認証設定もこの中）

## 公開口とネットワーク

- Tailscale Serve： `svc:portainer` → `https://portainer.example-tailnet.ts.net`（443）
  → `https+insecure://127.0.0.1:9443`（Portainer 自前の TLS を Serve が中継する形）
- インターネット向け公開はなし

## Bootstrap（初回のみ）

1. 管理者アカウントを作成する
1. **API トークンを1回だけ発行する**（My account → Access tokens、名前は `compose-automation`）。
   これは設定ではなく「鍵の発行」なので仕組み上ここだけ手作業が残る
1. トークンは 暗号化 secret `secrets/portainer-api-key.age` に格納する。
   中身は `PORTAINER_API_KEY` / `POCKET_ID_CLIENT_ID=portainer` / `POCKET_ID_CLIENT_SECRET`

## 依存する秘密値

- `PORTAINER_API_KEY` — prepare.sh が設定適用に使う管理 API トークン
  （暗号化 secret `secrets/portainer-api-key.age`。Portainer 本体が発行するので生成はできない）
- `POCKET_ID_CLIENT_SECRET` — OIDC クライアントシークレット。
  runtime が apply のたびに生成し（ephemeral）、prepare.sh が Pocket ID と Portainer の
  両側へ reconcile するので、どこにも保存されない
- `POCKET_ID_CLIENT_ID` は秘密ではないので config.env に置く

加えて prepare.sh は pocket-id バンドルの `STATIC_API_KEY`（runtime 生成）も使う
（Pocket ID 側クライアントの reconcile 用）。

## 認証方式

- **Pocket ID（pocket-id バンドル）による OIDC**。設定は UI で触らず、ファイルで管理する：
  - `config/oauth-settings.json` — 認証方式（`AuthenticationMethod: 3` = OAuth。2 は LDAP なので注意）と
    OAuthSettings（各 URI・スコープ・ユーザー識別子）
  - `config/oidc-client.json` — Pocket ID 側クライアントの宣言（名前とコールバック URL、ID は `portainer`）
  - `prepare.sh` — デプロイのたびに両 API を叩いて宣言通りへ寄せる（compose-runtime の prepareScript）。
    Pocket ID は呼び出し側が決めた client secret を受け付けるため、secret もファイル側が正本になる
- Portainer には認証設定をファイルや CLI フラグで渡す手段が公式にない（フラグは管理者パスワード・
  TLS・テンプレート等のみ）。設定の正本をファイルに置き、適用だけ API で行うのが取り得る形
- ローカル管理者ログインは緊急用フォールバックとして残す（無効化しない）

## 再発行の手順

クライアントや secret を失ったら： 新しい値を生成して `portainer.env.age` を作り直し、
`secrets/portainer-api-key.age` を差し替えて再デプロイし、Pocket ID 側の旧クライアントを消してから
`dotfiles compose deploy portainer`（prepare が作り直す）。
