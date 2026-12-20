data "google_compute_network" "default" {
  provider = google.operator
  project  = var.project_id
  name     = var.network_name
}

data "google_compute_subnetwork" "default" {
  provider = google.operator
  project  = var.project_id
  name     = var.subnetwork_name
  region   = var.region
}

resource "google_compute_firewall" "default_allow_internal" {
  provider    = google.operator
  project     = var.project_id
  name        = "default-allow-internal"
  description = "既存default VPCの内部通信ルール。"
  network     = data.google_compute_network.default.self_link
  direction   = "INGRESS"
  priority    = 65534
  source_ranges = [
    "10.128.0.0/9",
  ]

  allow {
    protocol = "tcp"
    ports    = ["0-65535"]
  }

  allow {
    protocol = "udp"
    ports    = ["0-65535"]
  }

  allow {
    protocol = "icmp"
  }
}

resource "google_compute_firewall" "default_allow_icmp" {
  provider    = google.operator
  project     = var.project_id
  name        = "default-allow-icmp"
  description = "ICMPを使うVMだけに付けるtagで制御する。"
  network     = data.google_compute_network.default.self_link
  direction   = "INGRESS"
  priority    = 65534
  source_ranges = [
    "0.0.0.0/0",
  ]
  target_tags = ["public-icmp"]

  allow {
    protocol = "icmp"
  }
}

resource "google_compute_firewall" "default_allow_rdp" {
  provider    = google.operator
  project     = var.project_id
  name        = "default-allow-rdp"
  description = "RDPを公開するVMだけに付けるtagで制御する。"
  network     = data.google_compute_network.default.self_link
  direction   = "INGRESS"
  priority    = 65534
  source_ranges = [
    "0.0.0.0/0",
  ]
  target_tags = ["public-rdp"]

  allow {
    protocol = "tcp"
    ports    = ["3389"]
  }
}

resource "google_compute_firewall" "default_allow_ssh" {
  provider    = google.operator
  project     = var.project_id
  name        = "default-allow-ssh"
  description = "SSHをVPC ingressで公開するVMだけに付けるtagで制御する。"
  network     = data.google_compute_network.default.self_link
  direction   = "INGRESS"
  priority    = 65534
  source_ranges = [
    "0.0.0.0/0",
  ]
  target_tags = ["public-ssh"]

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }
}

resource "google_compute_firewall" "tailscale" {
  provider    = google.operator
  project     = var.project_id
  name        = "tailscale-ipv4"
  description = "Tailscaleの直接接続を管理対象VMに限定する。"
  network     = data.google_compute_network.default.self_link
  direction   = "INGRESS"
  priority    = 1000
  source_ranges = [
    "0.0.0.0/0",
  ]
  target_tags = ["tailscale"]

  allow {
    protocol = "udp"
    ports    = ["41641"]
  }
}
