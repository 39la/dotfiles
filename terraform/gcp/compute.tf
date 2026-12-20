resource "google_compute_disk" "always_free" {
  provider = google.operator
  project  = var.project_id
  name     = "free-tier"
  zone     = var.zone
  type     = "pd-standard"
  size     = 30
  image    = "https://www.googleapis.com/compute/v1/projects/debian-cloud/global/images/debian-13-trixie-v20251111"

  lifecycle {
    prevent_destroy = true
  }
}

resource "google_compute_instance" "always_free" {
  provider                   = google.operator
  project                    = var.project_id
  name                       = "always-free"
  zone                       = var.zone
  machine_type               = "e2-micro"
  allow_stopping_for_update  = true
  key_revocation_action_type = "NONE"
  tags                       = ["dotfiles-managed", "tailscale"]

  boot_disk {
    source      = google_compute_disk.always_free.self_link
    auto_delete = true
  }

  network_interface {
    network    = data.google_compute_network.default.self_link
    subnetwork = data.google_compute_subnetwork.default.self_link

    access_config {
      network_tier = "STANDARD"
    }
  }

  service_account {
    email  = google_service_account.runtime.email
    scopes = ["cloud-platform"]
  }

  scheduling {
    automatic_restart   = true
    on_host_maintenance = "MIGRATE"
    preemptible         = false
    provisioning_model  = "STANDARD"
  }

  depends_on = [google_project_service.managed]

  lifecycle {
    prevent_destroy = true
  }
}
