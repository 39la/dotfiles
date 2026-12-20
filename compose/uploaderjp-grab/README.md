# uploaderjp-grab

## 概要

Archive Team の uploader.jp 保存プロジェクト専用のグラバー（バッチ型）。
Web UI はなく、起動すると tracker からアイテムを受けて保存作業を続ける。

- イメージ： `atdr.meo.ws/archiveteam/uploaderjp-grab:latest`（linux/amd64）
- state： `/data/apps/uploaderjp-grab/data`
- 同時数は config.env の `UPLOADERJP_CONCURRENT`（現在 16）

## 公開口とネットワーク

- 公開口なし（Serve なし、ポート公開なし）。外向き接続のみ

## Bootstrap

- なし（ニックネーム `example` は config.env）

## 依存する秘密値

- なし（secret ファイルを持たない）

## 認証方式

- なし（受付口自体がない）
