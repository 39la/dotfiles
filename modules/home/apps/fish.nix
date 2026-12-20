{
  programs.fish = {
    enable = true;
    generateCompletions = false;
    shellAbbrs = {
      yd = "yt-dlp";
      ydd = "yt-dlp -P ~/Downloads/Clips --cookies-from-browser vivaldi -f \"bv[ext=mp4]+ba[ext=m4a]\" --download-section";
      ls = "eza";
      ll = "eza -la";
      la = "eza -a";
      lt = "eza --tree";
      cat = "bat";
      find = "fd";
      grep = "rg";
      sed = "sd";
      du = "dust";
      df = "duf";
      ps = "procs";
      top = "btm";
      diff = "delta";
      zj = "zellij attach -c main";
      zjr = "zellij attach -c";
    };
    interactiveShellInit = ''
      set -x GPG_TTY (tty)
      fish_add_path "$HOME/.local/bin"
    '';
  };
}
