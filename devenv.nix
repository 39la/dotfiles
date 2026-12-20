{
  pkgs,
  lib,
  ...
}:
{
  devenv.root = lib.mkForce (builtins.getEnv "PWD");

  # textlint 用に Bun を使う（root の package.json で textlint 一式を固定）。
  languages.javascript.enable = true;
  languages.javascript.bun.enable = true;

  # 日本語文章 lint は warn 運用: 失敗しても shell や commit を止めない。
  # 対象は ignore されていない *.md 全部 (git ls-files が .gitignore を尊重)。
  # 自 repo の文章でないものは .textlintignore でも明示除外する。
  scripts.lint-text.exec = ''
    if [ ! -d node_modules/textlint ]; then
      bun install --frozen-lockfile 2>/dev/null || bun install
    fi
    files=$(git ls-files --cached --others --exclude-standard -- '*.md')
    if [ -n "$files" ]; then
      echo "$files" | xargs ./node_modules/.bin/textlint --format stylish 2>&1 || true
    fi
  '';

  # 全 hook を一括実行する入口（CI も同じ入口を使う）。
  scripts.lint.exec = ''
    prek run --all-files
  '';

  # OpenTofu の全 root を backend / credential なしで検証する。
  scripts.tf-check.exec = ''
    ./terraform/tofu.sh validate-all
  '';

  # 整形は treefmt に一本化し、定義もこのファイルに置く (devenv の treefmt 連携)。
  # 除外は .gitignore に寄せ、ここではファイル列挙をしない。
  treefmt.enable = true;
  treefmt.config = {
    programs = {
      nixfmt.enable = true;
      shfmt = {
        enable = true;
        indent_size = 2;
      };
      yamlfmt.enable = true;
      # Markdown は rumdl に寄せる (rumdl fmt = check --fix で整形と
      # lint 修正を兼ねる)。ルール調整は repo root の rumdl.toml。
      rumdl-format.enable = true;
      terraform = {
        enable = true;
        package = pkgs.opentofu;
      };
    };
    settings.formatter = {
      # TOML は tombi に寄せる。treefmt-nix に program が無いため
      # カスタム formatter として定義する (設定は repo root の tombi.toml)。
      tombi = {
        command = pkgs.tombi;
        options = [ "format" ];
        includes = [ "*.toml" ];
      };
    };
  };

  # Git hooksはdevenvが生成するため、.pre-commit-config.yamlは追跡しない。
  git-hooks.hooks =
    let
      # gitleaks は git-hooks.nix の catalog に無いためカスタム hook として自作する。
      # staged な変更だけを走査し、平文秘密の commit を止める (.age は .gitleaks.toml で除外)。
      gitleaksHook = pkgs.writeShellApplication {
        name = "gitleaks-hook";
        runtimeInputs = [ pkgs.gitleaks ];
        text = ''
          exec gitleaks protect --staged --redact --no-banner
        '';
      };
    in
    {
      # 整形は treefmt に一本化する (定義はこのファイルの treefmt.config)。
      # 個別の formatter hook (nixfmt / shfmt) は重複するため置かない。
      # package は devenv の treefmt 連携が差し込む。
      treefmt = {
        enable = true;
        priority = 0;
      };
      deadnix = {
        enable = true;
        # 生成ファイルは未使用引数を残すため対象外にする。
        excludes = [ "hardware-configuration.nix" ];
      };
      statix = {
        enable = true;
        stages = [ "pre-push" ];
      };

      shellcheck.enable = true;
      yamllint = {
        enable = true;
        settings.configData = "{extends: relaxed, rules: {document-start: disable, line-length: disable, truthy: disable}}";
        excludes = [ "compose/.*/compose.yaml" ];
      };
      actionlint = {
        enable = true;
        stages = [ "pre-push" ];
      };
      typos = {
        enable = true;
        settings.configPath = "typos.toml";
        excludes = [
          "flake.lock"
          "bun.lock"
        ];
      };
      tflint = {
        enable = true;
        stages = [ "pre-push" ];
      };
      trim-trailing-whitespace.enable = true;
      end-of-file-fixer.enable = true;
      gitleaks = {
        enable = true;
        name = "gitleaks";
        description = "Detect plaintext secrets in staged changes";
        entry = "${gitleaksHook}/bin/gitleaks-hook";
        language = "system";
        pass_filenames = false;
      };
    };

  # flake統合のshell hookは`enterShell --mode all`を使うため、既定の
  # `devenv:git-hooks:run`までshell入場時に実行される。全体lintのwarningで
  # direnv入場を壊さないよう、実行taskはshell/testの依存グラフから分離する。
  tasks = {
    # nix-health は shell 入場時ではなく明示 task として実行する。
    "dotfiles:nix-health" = {
      exec = ''
        if [ "$(uname)" = Linux ]; then
          nix-health
        else
          echo "nix-health は Linux のみ対応のためスキップします"
        fi
      '';
    };

    "devenv:git-hooks:run" = {
      after = lib.mkForce [ ];
      before = lib.mkForce [ ];
    };

    # treefmt も同様に、shell 入場時の自動整形は切り離す。
    # 整形の実行は pre-commit hook / CI / 明示的な treefmt 実行に限る。
    "devenv:treefmt:run" = {
      after = lib.mkForce [ ];
      before = lib.mkForce [ ];
    };
  };

  packages = [
    pkgs.ragenix
    pkgs.docker-compose

    pkgs.nixfmt
    pkgs.statix
    pkgs.deadnix
    pkgs.nixd

    pkgs.nh
    pkgs.nix-output-monitor
    pkgs.nix-diff
    pkgs.nix-tree

    pkgs.google-cloud-sdk
    pkgs.oci-cli
    pkgs.opentofu
  ];

  enterShell = ''
    echo "❄️ dotfiles dev shell"
    echo "  fmt: treefmt / lint: lint, lint-text"
  '';
}
