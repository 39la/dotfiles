{ pkgs, ... }: {
  home.packages = with pkgs; [
    awscli2 # AWS
    google-cloud-sdk # Google Cloud (gcloud)
    oci-cli # Oracle Cloud Infrastructure
    azure-cli # Azure
    heroku # Heroku

    opentofu # OpenTofu (tofu)
    terraform # HashiCorp Terraform
    # pulumi

    railway # Railway
    supabase-cli # Supabase

    gcx # Grafana Cloud統合CLI
    grizzly # Grafana API経由のダッシュボード管理
    datadog-pup # Datadog CLI

    # cloudflared
  ];

  # nixpkgs未収載のため未対応: Neon (neonctl), Vercel, Render, New Relic CLI。

  # プロファイル既定値。認証情報はagenix側で扱う。
  home.file.".aws/config".text = ''
    [default]
    region = ap-northeast-1
    output = json
  '';
}
