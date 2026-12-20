# authelia

## 概要

IdP / forward-auth の軽量候補として用意した Authelia。設定ファイル駆動で管理画面を持たない。
IdP の採用判断は Pocket ID（pocket-id バンドル）に決まっており、本バンドルは候補の記録。

- イメージ： `authelia/authelia:4.39.28`、単一コンテナ＋SQLite
- 設定の正本はバンドル内 `config/configuration.yml`。セッションは Redis なしの
  インメモリ（再起動で全員ログアウト。単一ユーザー前提で許容する設計）
- state： `/data/apps/authelia/data`（SQLite）、秘密類は `/data/apps/authelia/secrets`

## 公開口とネットワーク

- Tailscale Serve： `svc:authelia` → `https://authelia.example-tailnet.ts.net`（443）→ `127.0.0.1:9091`

## Bootstrap

1. 値ごとの暗号化 secret を `secrets/` に作成： `AUTHELIA_SESSION_SECRET` /
   `AUTHELIA_STORAGE_ENCRYPTION_KEY` / `AUTHELIA_IDENTITY_VALIDATION_RESET_PASSWORD_JWT_SECRET`
   （OIDC を使うなら `AUTHELIA_IDENTITY_PROVIDERS_OIDC_HMAC_SECRET` も）
1. ユーザー DB をホスト state に作成： `/data/apps/authelia/secrets/users_database.yml`
   （パスワードハッシュは秘密なので git に入れない。ハッシュ生成は
   `docker run --rm authelia/authelia:4.39.28 authelia crypto hash generate argon2`）
1. OIDC を使う場合は発行鍵（RSA）を `/data/apps/authelia/secrets/oidc-issuer.pem` に生成し、
   configuration.yml の OIDC ブロックを有効化する

## 依存する秘密値

暗号化 secret（bundle 内 `secrets/` に値ごと1ファイル）：

- `AUTHELIA_SESSION_SECRET`
- `AUTHELIA_STORAGE_ENCRYPTION_KEY`
- `AUTHELIA_IDENTITY_VALIDATION_RESET_PASSWORD_JWT_SECRET`
- `AUTHELIA_IDENTITY_PROVIDERS_OIDC_HMAC_SECRET`（OIDC を使う場合）

このほかに、ユーザーのパスワードハッシュを持つ `users_database.yml` が
ホスト state（`/data/apps/authelia/secrets/`）にある（git 管理外）。

## 認証方式

- ファイルバックエンドのユーザー＋パスワード / TOTP / passkey（2要素前提の設計）
- forward-auth は Tailscale Serve 単独ではできない（authz エンドポイントを呼ぶ
  リバースプロキシ、Caddy の `forward_auth` 等が別途必要）
- 準備済み config のアクセス制御： ポータルは bypass、それ以外の
  `*.example-tailnet.ts.net` は two_factor、既定は deny
- 通知は SMTP がないため filesystem（`/data/notification.txt`）宛て
