{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.dotfiles.darwin.displayOverrides;
  maxU32 = 4294967295;
  positiveU32 = lib.types.addCheck lib.types.ints.u32 (value: value > 0);

  resolutionType = lib.types.submodule {
    options = {
      width = lib.mkOption {
        type = positiveU32;
        description = "解像度の幅/px";
      };
      height = lib.mkOption {
        type = positiveU32;
        description = "解像度の高さ/px";
      };
      hidpi = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = "HiDPIとして2倍のbacking resolutionを使用するか";
      };
    };
  };

  displayType = lib.types.submodule {
    options = {
      vendorId = lib.mkOption {
        type = positiveU32;
        description = "ディスプレイのvendor ID";
      };
      productId = lib.mkOption {
        type = positiveU32;
        description = "ディスプレイのproduct ID";
      };
      resolutions = lib.mkOption {
        type = lib.types.nonEmptyListOf resolutionType;
        description = "このディスプレイで公開する解像度";
      };
    };
  };

  toHex = value: lib.toLower (lib.toHexString value);

  displays = lib.mapAttrsToList (displayName: display: {
    inherit
      displayName
      ;
    inherit (display)
      vendorId
      productId
      resolutions
      ;

    vendorDirectory = "DisplayVendorID-${toHex display.vendorId}";
    productFile = "DisplayProductID-${toHex display.productId}";
  }) cfg.displays;

  configuredDisplays = lib.attrValues cfg.displays;

  targetPaths = map (display: "${display.vendorDirectory}/${display.productFile}") displays;

  resolutionFitsU32 =
    resolution:
    let
      factor = if resolution.hidpi then 2 else 1;
    in
    resolution.width * factor <= maxU32 && resolution.height * factor <= maxU32;

  displaySpec = pkgs.writeText "darwin-display-overrides.json" (
    builtins.toJSON (
      map (display: {
        inherit (display)
          vendorId
          productId
          displayName
          vendorDirectory
          productFile
          resolutions
          ;
      }) displays
    )
  );

  displayFiles =
    pkgs.runCommand "darwin-display-overrides"
      {
        nativeBuildInputs = [ pkgs.python3 ];
        inherit displaySpec;
      }
      ''
        mkdir -p "$out"

        python3 - <<'PY'
        import json
        import os
        import pathlib
        import plistlib
        import struct

        with open(os.environ["displaySpec"]) as file:
            displays = json.load(file)

        root = pathlib.Path(os.environ["out"])

        for display in displays:
            scale_resolutions = []

            for resolution in display["resolutions"]:
                factor = 2 if resolution["hidpi"] else 1

                scale_resolutions.append(
                    struct.pack(
                        ">III",
                        resolution["width"] * factor,
                        resolution["height"] * factor,
                        1,
                    )
                )

            plist = {
                "DisplayVendorID": display["vendorId"],
                "DisplayProductID": display["productId"],
                "DisplayProductName": display["displayName"],
                "scale-resolutions": scale_resolutions,
            }

            path = (
                root
                / display["vendorDirectory"]
                / display["productFile"]
            )

            path.parent.mkdir(parents=True, exist_ok=True)

            path.write_bytes(
                plistlib.dumps(
                    plist,
                    fmt=plistlib.FMT_XML,
                    sort_keys=False,
                )
            )
        PY
      '';
in
{
  options.dotfiles.darwin.displayOverrides.displays = lib.mkOption {
    type = lib.types.attrsOf displayType;
    default = { };
    description = "表示名をキーにしたmacOS display override定義";
  };

  config = {
    assertions = [
      {
        assertion = lib.all (display: lib.all resolutionFitsU32 display.resolutions) configuredDisplays;
        message = ''
          dotfiles.darwin.displayOverridesの解像度は、
          HiDPI倍率を適用した後も32bit符号なし整数の範囲内である必要があります
        '';
      }

      {
        assertion = lib.length targetPaths == lib.length (lib.unique targetPaths);
        message = ''
          dotfiles.darwin.displayOverridesに
          同じvendorId/productIdを持つdisplayが複数定義されています
        '';
      }
    ];

    system.activationScripts.postActivation.text = lib.mkAfter ''
      overrideRoot="/Library/Displays/Contents/Resources/Overrides"
      stateDir="/var/db/dotfiles-display-overrides"
      manifest="$stateDir/managed-paths"
      newManifest="$stateDir/managed-paths.new"

      mkdir -p "$stateDir"
      : > "$newManifest"

      ${lib.concatMapStringsSep "\n" (display: ''
        relative="${display.vendorDirectory}/${display.productFile}"
        target="$overrideRoot/${display.vendorDirectory}"

        mkdir -p "$target"
        rm -f "$target/${display.productFile}"

        /usr/bin/install \
          -m 0644 \
          "${displayFiles}/${display.vendorDirectory}/${display.productFile}" \
          "$target/${display.productFile}"

        printf '%s\n' "$relative" >> "$newManifest"
      '') displays}

      # 前回は管理していたが、現在の設定から消えたoverrideだけ削除する。
      if [ -f "$manifest" ]; then
        while IFS= read -r relative; do
          [ -n "$relative" ] || continue

          if ! /usr/bin/grep -Fqx "$relative" "$newManifest"; then
            rm -f "$overrideRoot/$relative"
          fi
        done < "$manifest"
      fi

      mv "$newManifest" "$manifest"
    '';
  };
}
