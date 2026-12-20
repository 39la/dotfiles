{
  inputs,
  pkgs,
  ...
}:
let
  system = pkgs.stdenv.hostPlatform.system;
  useVesktop = system == "aarch64-linux";
in
{
  imports = [ inputs.nixcord.homeModules.nixcord ];

  programs.nixcord = {
    enable = true;
    vencord.package = inputs.nixcord.packages.${system}.vencord;
    discord.electron = {
      enable = !useVesktop;
      clientMod = if useVesktop then null else "vencord";
    };
    vesktop.enable = useVesktop;
  };
}
