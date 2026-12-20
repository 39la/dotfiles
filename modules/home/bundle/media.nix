{ pkgs, ... }: {
  home.packages = with pkgs; [
    pandoc
    ffmpeg
    yt-dlp
  ];
}
