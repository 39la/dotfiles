{
  config,
  lib,
  ...
}:
{
  options.dotfiles.home.impermanence.enable = lib.mkEnableOption "Home Manager の impermanence";

  config = lib.mkIf config.dotfiles.home.impermanence.enable {
    home.persistence."/persist" = {
      directories = [
        "Downloads"
        "Documents"
        "Pictures"
        "Videos"
        "Music"
        "projects"
        "dotfiles"
        ".ssh"
        ".gnupg"
        ".kube"
        ".docker"
        ".local/share/fish"
        ".local/share/zoxide"
        ".local/share/direnv"
        ".cargo"
        ".rustup"
        ".local/share/mise"
        ".cache/mise"
        ".local/share/nvim"
        ".vscode-server"
      ];
      files = [
        ".bash_history"
        ".zsh_history"
      ];
    };
  };
}
