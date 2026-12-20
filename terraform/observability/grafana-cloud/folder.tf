resource "grafana_folder" "platform" {
  provider = grafana.stack
  uid      = var.folder_uid
  title    = "Platform"
}
