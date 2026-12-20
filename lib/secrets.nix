# Secret 定義 helper
#
# age secret の配置と所有権を統一する helper 関数を提供する。
#
# 使い方:
#   # モジュール内 (inputs.self を root に)
#   system module 引数の secrets を使う
#
{
  root,
  username,
  homeDir,
}:
let
  secretsDir = "${root}/secrets";
  sshDir = "${homeDir}/.ssh";
in
{
  # mkSecret - 汎用 secret helper
  # 使い方:
  #   age.secrets.my-secret = secrets.mkSecret {
  #     name = "my-secret";        # Required: filename without .age
  #     path = "/dest/path";       # Optional: destination path
  #     owner = "user";            # Optional: default = username
  #     mode = "600";              # Optional: default = "600"
  #   };
  mkSecret =
    {
      name,
      path ? null,
      owner ? username,
      mode ? "600",
    }:
    {
      file = "${secretsDir}/${name}.age";
      inherit owner mode;
    }
    // (if path != null then { inherit path; } else { });

  # Export
  inherit
    secretsDir
    homeDir
    sshDir
    username
    ;
}
