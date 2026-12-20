# uptime-kuma

## 概要

各サービスの死活監視ダッシュボード。監視対象の登録・変更はこの画面（DB）が正本。

- イメージ： `louislam/uptime-kuma:2.1.0`
- state： `/data/apps/uptime-kuma/data`（組み込み MariaDB。SQLite ではない）
- `/var/run/docker.sock` をマウント（コンテナ死活の監視用）

## 公開口とネットワーク

- Tailscale Serve： `svc:uptime-kuma` → `https://uptime-kuma.example-tailnet.ts.net`（443）→ `127.0.0.1:3004`
- インターネット向け公開はなし

## Bootstrap

- 初回セットアップで管理者アカウントを作成する
- 続けて下記の認証方針に従い `disableAuth` を設定する
  （DB を作り直した場合はこの2つをやり直す）

## 依存する秘密値

- なし（secret ファイルを持たない）

## 認証方式

- **本体認証は無効化する**（`disableAuth=true`）。
  Uptime Kuma には SSO / OIDC / LDAP が無く、公式の連携手順自体が
  「前段プロキシ＋本体認証オフ」という構成のため、設計判断として正式採用した
- 代わりの境界は tailnet ACL（到達できる人だけが画面を開ける）
