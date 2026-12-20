# globalping-probe

## 概要

Globalping（jsdelivr の計測ネットワーク）のプローブとして oci-arm を提供する。
世界各地からの ping / traceroute 等の計測ノードになる側で、自分が画面を持つものではない。

- イメージ： `ghcr.io/jsdelivr/globalping-probe:latest`
- state： なし（ステートレス）

## 公開口とネットワーク

- 公開口なし（Serve なし、待ち受けポートなし）。Globalping 側への外向き接続のみ
- ネットワークは専用サブネット 172.25.0.0/24、masquerade 無効
  （egress の素性をホスト側ルーティングで制御する型。archiveteam-warrior と同系統）

## Bootstrap

- 暗号化 secret `secrets/globalping-probe-env.age` に Globalping のトークンを入れる
  （プローブをアカウントに紐付けるためのもの）

## 依存する秘密値

暗号化 secret（bundle 内 `secrets/` に値ごと1ファイル）：

- `GP_ADOPTION_TOKEN` — プローブを Globalping アカウントに紐付けるトークン

## 認証方式

- なし（受付口がない）
