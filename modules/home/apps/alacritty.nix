{ pkgs, ... }: {
  programs.alacritty = {
    enable = true;
    settings = {
      terminal.shell.program = "${pkgs.fish}/bin/fish";

      window = {
        decorations = "Transparent";
        padding = {
          x = 10;
          y = 25;
        };
        opacity = 0.6;
        blur = true;
        option_as_alt = "Both";
      };

      font = {
        normal = {
          family = "Maple Mono NF CN";
          style = "Regular";
        };
        size = 14;
      };
    };
  };
}
