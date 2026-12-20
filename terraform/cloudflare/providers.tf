provider "cloudflare" {
  # Zone-scoped API token issued for this root only.
  # Supplied by tofu.sh from ~/.config/dotfiles-terraform/cloudflare-zone.env
  # as TF_VAR_api_token. Never commit the token value.
  api_token = var.api_token
}
