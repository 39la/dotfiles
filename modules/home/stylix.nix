{ inputs, pkgs, ... }:
let
  # Select one palette, then rebuild Home Manager to apply it.
  selectedScheme = "rose-pine-moon";
  schemes = {
    rose-pine-moon = "${inputs.self}/modules/home/stylix/rose-pine-moon.yaml";
    # Nixpkgs has no Iceberg Base16 file, so keep its dark palette here.
    iceberg-dark = {
      scheme = "Iceberg Dark";
      author = "cocopon (Base16 mapping)";
      base00 = "161821";
      base01 = "1e2132";
      base02 = "272c42";
      base03 = "6b7089";
      base04 = "818596";
      base05 = "c6c8d1";
      base06 = "d2d4de";
      base07 = "ffffff";
      base08 = "e27878";
      base09 = "e2a478";
      base0A = "e9b189";
      base0B = "b4be82";
      base0C = "89b8c2";
      base0D = "84a0c6";
      base0E = "a093c7";
      base0F = "e4aa80";
    };
    catppuccin-mocha = "${pkgs.base16-schemes}/share/themes/catppuccin-mocha.yaml";
  };
in
{
  stylix = {
    enable = true;
    autoEnable = false;
    base16Scheme = schemes.${selectedScheme};
    polarity = "dark";

    targets = {
      gtk.enable = true;
      qt.enable = pkgs.stdenv.hostPlatform.isLinux;
      alacritty = {
        enable = true;
        fonts.enable = false;
        opacity.enable = false;
      };
      fish.enable = true;
      tmux.enable = true;
      zellij.enable = true;
    };
  };
}
