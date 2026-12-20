# archiveteam-warrior

## 概要

Archive Team の保存プロジェクトに参加する Warrior 公式イメージ。
参加プロジェクトは tracker の自動割り当て（`auto`）。

- イメージ： `atdr.meo.ws/archiveteam/warrior-dockerfile:latest`（linux/amd64、qemu 経由）
- state： `/data/apps/archiveteam-warrior/projects`（作業データ）
- 設定（ニックネーム・同時数など）は config.env

## 公開口とネットワーク

- Tailscale Serve： `svc:archiveteam-warrior` → `https://archiveteam-warrior.example-tailnet.ts.net`
  → `127.0.0.1:8001`（進捗を見る Web UI のみ）
- ネットワークは専用ブリッジ `br-warrior`（172.26.0.0/24、masquerade 無効）
  - egress はホスト側で **crawler プール #1（公開 203.0.113.11）へ SNAT** する。
    プライマリ IP は絶対に使わない（クロール共通のルール）
  - 帯域は双方向 **10Mbps** 上限。Docker / Warrior 本体に機能がないため、
    ホストの native tc で当て、compose.yaml のラベルに上限値を記録している

## Bootstrap

- なし。アカウントやトークンは不要（ニックネーム `example` は config.env）

## 依存する秘密値

- なし（secret ファイルを持たない）

## 認証方式

- Warrior の Web UI に認証機能はない。到達制御は tailnet ACL のみ
