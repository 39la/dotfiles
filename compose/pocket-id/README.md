# pocket-id

## 概要

passkey 専用の OIDC プロバイダー Pocket ID。ホームラボの SSO 基盤で、
利用先は Portainer の OIDC ログイン。単一コンテナ＋SQLite で、
DB サービスや Redis は持たない。

- イメージ： `ghcr.io/pocket-id/pocket-id:v2.19.1`
- state： `/data/apps/auth/data`（SQLite・アップロード）。これが本体なので喪失＝全アカウント喪失
- サービス名は `auth`（Serve 名・ホスト名）。バンドル名・コンテナ名は pocket-id

## 公開口とネットワーク

- Tailscale Serve： `svc:auth` → `https://auth.example-tailnet.ts.net`（443）→ `127.0.0.1:1411`
- ホスト外への直接公開はなし。コンテナは loopback のみに bind
- **APP_URL（=ホスト名）は WebAuthn の RP ID なので変更不可**。変えると登録済み passkey が全部無効になる

## Bootstrap（初回のみ）

1. 秘密値の用意は不要（`ENCRYPTION_KEY` と `STATIC_API_KEY` は runtime が生成する。
   `ENCRYPTION_KEY` は state に保持され、**state ごと喪失すると署名鍵とクライアント secret が読めなくなる**）
1. デプロイ後、`https://auth.example-tailnet.ts.net/setup` で最初の管理者を作成し passkey を登録する
   （`/setup` は初回ユーザーができると閉じる）
1. passkey は複数デバイス分を登録しておくこと。パスワードのフォールバックは存在しない

## 依存する秘密値

git に置く秘密値はない。どちらも compose-runtime が生成する。

- `ENCRYPTION_KEY` — DB の保存時暗号化鍵（署名鍵とクライアント secret の暗号化用）。
  runtime が state 内 `/data/apps/auth/encryption-key` に生成して保持する。
  守っている署名鍵は再生成可能、クライアント secret は prepare が再投入できるため、
  鍵はデータと同じ場所に置く
- `STATIC_API_KEY` — REST API 用の静的キー。runtime が apply のたびに生成する（ephemeral）

## 認証方式

- このサービス自体が IdP。ログインは **passkey のみ**（管理すべきパスワードが増えないのが採用理由）
- ゲスト招待＝Pocket ID にユーザーを追加し、本人が passkey を登録する。共有パスワードは作らない
- ただし Pocket ID のアカウントがあるだけでは何にも入れない。実際に到達できるかは
  tailnet ACL の grants が決める（両方を意図して配ること）
- OIDC クライアントの許可グループが空＝全ユーザー許可（単一ユーザー運用のためそうしている）
