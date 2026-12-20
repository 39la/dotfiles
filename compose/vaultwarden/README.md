# vaultwarden

## 概要

Bitwarden 互換のパスワードマネージャ。人間が意識するパスワードを
「Google（passkey）＋ Vaultwarden のマスター」に集約するための置き場。

- イメージ： `vaultwarden/server:1.37.5`
- state： `/data/apps/vaultwarden/data`（SQLite＋添付＋鍵）。**これ自体が金庫**なので
  アップグレード前のバックアップ必須

## 公開口とネットワーク

- Tailscale Serve： `svc:vaultwarden` → `https://vaultwarden.example-tailnet.ts.net`（443）
  → `127.0.0.1:8222`
- Web Vault は Web Crypto のため HTTPS 必須（Serve が担う）。
  `DOMAIN` は Serve の URL と完全一致させること
- WebSocket 同期は本ポートに統合済み（追加ポート不要）

## Bootstrap

1. 暗号化 secret `secrets/admin-token.age` を作成し、`ADMIN_TOKEN`（管理画面用トークン。
   Argon2 ハッシュ推奨、生成は `docker run --rm -it vaultwarden/server:1.37.5 /vaultwarden hash`）を入れる
1. 初回だけ config.env の `SIGNUPS_ALLOWED=true` にしてデプロイ → アカウント作成 →
   `false` に戻して再デプロイ（登録は既定で閉じてある）
1. Bitwarden クライアントの接続先を Serve の URL に向ける

## 依存する秘密値

暗号化 secret（bundle 内 `secrets/` に値ごと1ファイル）：

- `ADMIN_TOKEN` — 管理画面用トークン（Argon2 ハッシュ）

## 認証方式

- 利用者： マスターパスワード（＋WebAuthn / passkey を2要素目に設定可能）
- 管理画面： `ADMIN_TOKEN`
