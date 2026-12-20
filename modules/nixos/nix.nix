{
  nix.settings = {
    # ビルド関連
    max-jobs = "auto";
    cores = 1;
  };

  nix.gc = {
    # store の古い世代を定期的に回収する。
    automatic = true;
    dates = "daily";
    options = "--delete-older-than 7d";
  };
}
