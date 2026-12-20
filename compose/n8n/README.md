# n8n

## 概要

n8n 本体と PostgreSQL 17 の2コンテナ。外部サービスの credential を握る性質のもの。

- イメージ： `n8nio/n8n:latest` ＋ `postgres:17-alpine`
- ネットワークとボリュームは **バンドル外で作られた資産**（`sandbox-n8nwithpostgres-aidm5i`
  ネットワークと同名の named volume）を external 参照している

## 公開口とネットワーク

- Tailscale Serve： `svc:n8n` → `https://n8n.example-tailnet.ts.net`（443）→ `127.0.0.1:5678`
- Webhook の公開 URL も同じホスト名（`WEBHOOK_URL`）
- インターネット向け公開はなし

## Bootstrap

- 暗号化 secret（bundle 内 `secrets/` に値ごと1ファイル）： `POSTGRES_DB` / `POSTGRES_USER` / `POSTGRES_PASSWORD` と
  n8n の暗号化キー
- 初回オーナーアカウントを UI で作成する

## 依存する秘密値

秘密値として管理するものはない。

- postgres は compose 内部ネットワーク限定の trust 認証で、パスワードを持たない
- `POSTGRES_USER` / `POSTGRES_DB` は識別子として config.env に置く
- `N8N_ENCRYPTION_KEY` は指定しない。n8n がデータボリューム内に自動生成して保持し、
  鍵は暗号化するデータ（保存 credential）と一緒に生きる

## 認証方式

- **ローカルログインのみ**。CE は SSO 非対応（SAML は Business、OIDC は Enterprise）
- 外部 credential を保持するサービスなので、認証無効化はしない方針。
  パスワードは Vaultwarden に集約する想定
