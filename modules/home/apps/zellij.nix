{ pkgs, ... }: {
  programs.zellij = {
    enable = true;
    enableFishIntegration = false;
    settings = {
      default_shell = "${pkgs.fish}/bin/fish";
      default_mode = "normal";
      pane_frames = false;
      session_serialization = false;
      show_startup_tips = false;
    };
    extraConfig = builtins.readFile ./zellij/extra.kdl;
  };
}
