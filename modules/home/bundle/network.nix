{ pkgs, ... }: {
  home.packages = with pkgs; [
    bandwhich
    dnsutils
    wget
  ];
}
