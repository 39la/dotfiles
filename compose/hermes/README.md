# hermes

## 概要

Hermes エージェント本体（Telegram / Discord / API 接続）と、その Tailscale サイドカー。
ダッシュボードと API サーバーを持つ。

- イメージ： `nousresearch/hermes-agent:latest` ＋ `tailscale/tailscale:v1.104.4`（サイドカー）
- state： `/data/apps/hermes`（本体）、`/data/apps/hermes-tailscale`（サイドカーの tailnet 状態）
- prepare.sh がデプロイ前に初期配置を行う

## 公開口とネットワーク

- Serve は使わず、**サイドカーが独自の tailnet ノード `hermes-agent`** として参加する
  （hermes 本体はサイドカーのネットワーク名前空間を共有）
- ダッシュボード： `http://hermes-agent:9119`、API： `8642`。どちらも **tailnet 内のみ**
- インターネット向け公開はなし

## Bootstrap

- 暗号化 secret（bundle 内 `secrets/` に値ごと1ファイル）： サイドカー用の Tailscale auth key、
  メッセージング各サービスや API のトークン類

## 依存する秘密値

暗号化 secret（bundle 内 `secrets/` に値ごと1ファイル）：

- `API_SERVER_KEY` — API サーバーのキー
- `OPENROUTER_API_KEY` — モデル接続用

暗号化 secret（同上。Tailscale 用は env の組立先が分かれている）：

- `TS_AUTHKEY` — 実キーではなく runtime 生成のプレースホルダ。ノード鍵は
  サイドカーの state（`/data/apps/hermes-tailscale`）が保持し、`TS_AUTH_ONCE` のため
  通常起動では auth key を使わない。再参加が必要になったら単発キーを発行して
  一時的に実 secret として差し替える

## 認証方式

- ダッシュボード： loopback bind＋Tailscale Serve
  （`https://hermes-agent.example-tailnet.ts.net` → 127.0.0.1:9119、設定はサイドカーの
  state に保持）経由でのみ到達可能。公開 URL を名乗るため Hermes の認証ゲートが
  必須で、プロバイダは **セッショントークン**（`dashboard-session-token`、
  state 生成・保持。Desktop アプリの remote gateway で Session token として
  一度だけ貼る）。Basic 認証は廃止済み
- API： tailnet 内限定＋API キー
- Mac の Hermes からリモートゲートウェイとして使う場合、ダッシュボードへの
  サインインが別途必要（Settings → Gateways）
