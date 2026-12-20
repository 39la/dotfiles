{ inputs, ... }: [
  # 1. Rust Overlay
  inputs.rust-overlay.overlays.default

  # 2. Project Overlays
  (_final: prev: {
    # toolchain の短縮名
    rustToolchains = {
      stable = prev.rust-bin.stable.latest.default;
      nightly = prev.rust-bin.selectLatestNightlyWith (toolchain: toolchain.default);
    };

    # 3. Crane Lib (Build Optimization)
    craneLib = inputs.crane.mkLib prev;

    # 4. nixpkgsのpaseoはdaemon起動に必要なdist exportsをtraceから漏らす。
    # 生成済みのworkspace distをすべて出力へ戻す。
    paseo = prev.paseo.overrideAttrs (old: {
      installPhase = old.installPhase + ''
        for pkg in packages/*; do
          [ -d "$pkg/dist" ] || continue
          name="$(basename "$pkg")"
          mkdir -p "$out/lib/paseo/packages/$name"
          cp -a "$pkg/dist" "$out/lib/paseo/packages/$name/"
          cp -a "$pkg/package.json" "$out/lib/paseo/packages/$name/"
        done

        for pty in node_modules/node-pty packages/server/node_modules/node-pty; do
          [ -d "$pty" ] || continue
          for artifact in build prebuilds; do
            [ -d "$pty/$artifact" ] || continue
            mkdir -p "$out/lib/paseo/$pty"
            cp -a "$pty/$artifact" "$out/lib/paseo/$pty/"
          done
        done
      '';
    });

    # 5. Disable checkPhase for skim (hangs on macOS Nix sandbox due to PTY/bashrc restrictions)
    skim = prev.skim.overrideAttrs (_oldAttrs: {
      doCheck = false;
    });
  })

  # Darwin向けMozcのローカル開発定義。
  (
    _final: prev:
    prev.lib.optionalAttrs prev.stdenv.hostPlatform.isDarwin {
      mozc = prev.callPackage ../pkgs/mozc/package.nix { };
    }
  )
  (
    _final: prev:
    prev.lib.optionalAttrs (prev.stdenv.hostPlatform.isDarwin && prev ? bazel_9) {
      mozkey = prev.callPackage ../pkgs/mozkey/package.nix { };
    }
  )
]
