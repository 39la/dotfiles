# ============================================================================
# ホスト変数 - このファイルを編集する
# ============================================================================
# このテンプレートをコピーして、新しい host 用に調整する。
#
# クイックスタート:
#   1. hostname を希望の値に変える
#   2. username は `.env` の `DOTFILES_USERNAME` で変更する
#   3. sshKey を自分の SSH 公開鍵に更新する
# ============================================================================
let
  env = import ../../lib/env.nix;
in
{
  # TODO: hostname を変更する
  hostname = "nixos-bootstrap";

  # TODO: username を変更する（home-*.nix のファイル名と一致させる）
  username = env "DOTFILES_USERNAME" "example";

  # authorized_keys 用のブートストラップ鍵。
  # ホスト起動後の通常のリモート管理は Tailscale を想定する。
  # 以下の値はテンプレート用のプレースホルダ。実際の SSH 公開鍵に置き換える。
  sshKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIExamplePlaceholderKeyReplaceMe example@example.com";

  # 任意: locale / timezone を調整する
  locale = "en_US.UTF-8";
  timezone = "Asia/Tokyo";
  # platform = "aarch64-linux";

  /*
       version = {
      home = "26.11";
      nixos = "26.11";
    }
  */
}
