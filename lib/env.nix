# `.env` から評価環境へ読み込んだ値を取得する。
# 未設定時は公開スナップショット向けのプレースホルダを返す。
name: default:
let
  value = builtins.getEnv name;
in
if value == "" then default else value
