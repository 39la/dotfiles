# authentik

## 概要

IdP の重量級候補として用意した authentik。比較検討の記録として残してある
（IdP の採用判断は Pocket ID に決定済み）。

- 構成： server / worker / PostgreSQL 16 の3コンテナ（現行 upstream は Redis 不要。
  古いガイドの Redis コンテナを足してはいけない）
- イメージ： `ghcr.io/goauthentik/server:2026.8.5`、`postgres:16-alpine`
- state： `/data/apps/authentik/`（postgres・data・certs・custom-templates）
- 最小要件は 2 CPU / 2GB RAM とされ、この環境では一番重い選択肢

## 公開口とネットワーク

- Tailscale Serve： `svc:authentik` → `https://authentik.example-tailnet.ts.net`（443）
  → `127.0.0.1:9000`（HTTP のみ。内部 HTTPS 9443 は公開しない）
- worker への docker.sock マウントは意図的に省略している（root 相当。
  authentik 管理の outpost が必要になったら足す）

## Bootstrap

1. 値ごとの暗号化 secret を `secrets/` に作成（PG パスワードは3箇所すべて同値）：
   `POSTGRES_PASSWORD` / `AUTHENTIK_POSTGRESQL__PASSWORD` / `PG_PASS`、
   `AUTHENTIK_SECRET_KEY`（60文字以上の乱数）、
   初回のみ `AUTHENTIK_BOOTSTRAP_PASSWORD` / `AUTHENTIK_BOOTSTRAP_EMAIL`
1. デプロイ後、`https://authentik.example-tailnet.ts.net/if/flow/initial-setup/` で
   `akadmin` を設定する
1. 終わったら secret から `AUTHENTIK_BOOTSTRAP_*` を取り除く

## 依存する秘密値

暗号化 secret（bundle 内 `secrets/` に値ごと1ファイル。PG パスワードは1ファイルを3つの env 名で共有）：

- `POSTGRES_PASSWORD` / `AUTHENTIK_POSTGRESQL__PASSWORD` / `PG_PASS` — PG パスワード（3箇所すべて同値）
- `AUTHENTIK_SECRET_KEY`
- `AUTHENTIK_BOOTSTRAP_PASSWORD` / `AUTHENTIK_BOOTSTRAP_EMAIL`（初回のみ。用が済んだら除く）

## 認証方式

- フル IdP： OIDC / SAML / LDAP / プロキシ（forward-auth）すべて対応。
  だからこそ単一ユーザーには過剰、というのが見送りの理由
