# Host 台帳

> 役割: reference
> 正本コード: `flake.nix` の `hostDefinitions`、`hosts/<host>/vars.nix`

この repo が管理する host の一覧です。host の事実（IP・機器固有値）の
正本は各 host の `vars.nix` で、この台帳は入口と対照表に徹します。

## 一覧

| Host | flake 属性 | System | 実体 | 主な役割 |
|---|---|---|---|---|
| `macbook` | `darwinConfigurations.macbook` | `aarch64-darwin` | MacBook (Apple Silicon) | 日常の作業機。Terraform の実行元 |
| `oci-nixcloud` | `nixosConfigurations.oci-nixcloud` | `aarch64-linux` | OCI A1.Flex VM | サーバー。Compose workload の実行基盤 |
| `funami` | `nixosConfigurations.funami` | `aarch64-linux` | Apple Silicon 機（Asahi Linux） | デスクトップ |

全 host でユーザーは `example`、タイムゾーンは `Asia/Tokyo` です
（正本は各 `vars.nix`）。

## 適用方法

| Host | 反映 | 備考 |
|---|---|---|
| `macbook` | `sudo darwin-rebuild switch --flake .#macbook` | 初回構築は `bootstrap.sh` |
| `oci-nixcloud` | deploy-rs（`deploy.nodes.oci-nixcloud`、接続先は `vars.nix` の `deployHost` = `oci-arm.example-tailnet.ts.net`、user は root） | workload の変更は Nix deploy ではなく `compose-runtime` で行う |
| `funami` | その機上で `nixos-rebuild switch --flake .#funami` | Asahi 固有の事情は [docs/hosts/funami.md](../docs/hosts/funami.md) |

## host ディレクトリの構成

```text
hosts/<host>/
  vars.nix                  # host facts（username / hostname / IP / 機器固有値）
  default.nix               # system 側の入口。機能を imports で選ぶ
  home.nix                  # Home Manager 側の入口
  hardware-configuration.nix  # 生成物として扱う（手で整形しない）
  ...                       # host 固有の module や設定ファイル
```

- 共有できる実装は host に書かず `modules/` へ置きます
- 機種固有の例外手順が要る host は、このディレクトリに
  `hosts/<host>/README.md` を置いてよい（台帳へ複製しない）

## host を追加する

1. `hosts/_template/` を `hosts/<name>/` に複写し、`vars.nix` と
   `default.nix`、`disk-config.nix`（NixOS の場合）を実機に合わせる
2. `flake.nix` の `hostDefinitions` に、種別（darwin / nixos）・
   `system`・`hostPath`・`homeImports` を登録する
3. 評価が通ることを確認する。NixOS の場合は `deploy.nodes` が
   自動で生えるので、`vars.nix` の `deployHost` を先に決める
4. この台帳に1行足す
