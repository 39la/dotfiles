# gitea

## 概要

自前リポジトリ用の Gitea。dotfiles などの置き場。

- イメージ： `docker.gitea.com/gitea:1.24.4`
- state： `/data/apps/gitea/data`

## 公開口とネットワーク

- Tailscale Serve： `svc:gitea` → `https://gitea.example-tailnet.ts.net`（443）→ `127.0.0.1:3003`
- コンテナは loopback のみに bind。インターネット向け公開はなし

## Bootstrap

- 初回セットアップで管理者アカウントを作成する
- 新規登録は無効化している（`DISABLE_REGISTRATION=true`）
- ゲストにアカウントが要る場合は管理者が手動で作成し、**メールアドレスをその人の
  tailnet ログイン（メール形式）と一致させる**こと（下記の認証がメール照合のため）

## 依存する秘密値

- なし（secret ファイルを持たない）

## 認証方式

- **リバースプロキシ header 認証**： Tailscale Serve が付ける `Tailscale-User-Login` を
  メールアドレスとして照合し、一致するアカウントでログインする
  - `ENABLE_REVERSE_PROXY_EMAIL=true` が必須（既定では無効）
  - ユーザー名ヘッダは意図的に無効化している（tailnet ログインはメール形式で
    Gitea のユーザー名に使えないため、照合はメールのみ）
  - 信頼する送信元は loopback と Docker ブリッジ範囲のみ
- ローカルログイン（パスワード）も残っている
- 注意： tag 付きノード（macbook 等）からのアクセスには identity header が付かないため、
  その経路では header 認証が効かずローカルログインになる
