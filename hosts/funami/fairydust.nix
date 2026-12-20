{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:

let
  linux-fairydust =
    pkgs.callPackage
      (
        {
          stdenv,
          lib,
          buildLinux,
          linuxPackagesFor,
          _kernelPatches ? [ ],
          ...
        }:

        let
          kernel = buildLinux {
            inherit stdenv lib;

            pname = "linux-asahi-fairydust";

            # 2026-10-01 現在の fairydust
            version = "7.1.13";
            modDirVersion = "7.1.13";
            extraMeta.branch = "7.1";

            src = inputs.fairydust;

            kernelPatches = [
              {
                name = "Asahi config";
                patch = null;

                structuredExtraConfig = with lib.kernel; {
                  ARM64_16K_PAGES = yes;
                  ARM64_MEMORY_MODEL_CONTROL = yes;
                  ARM64_ACTLR_STATE = yes;

                  APPLE_WATCHDOG = yes;
                  APPLE_M1_CPU_PMU = yes;

                  HID_APPLE = module;

                  APPLE_PMGR_MISC = yes;
                  APPLE_PMGR_PWRSTATE = yes;

                  BT_BRCMEXT = yes;
                };

                features.rust = true;
              }
            ]
            ++ _kernelPatches;
          };
        in

        lib.recurseIntoAttrs (linuxPackagesFor kernel)
      )
      {
        _kernelPatches = config.boot.kernelPatches;
      };
in
{
  boot.kernelPackages = lib.mkForce linux-fairydust;
}
