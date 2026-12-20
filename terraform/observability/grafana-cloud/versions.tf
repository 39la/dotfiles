terraform {
  required_version = ">= 1.12.0, < 2.0.0"

  backend "s3" {}

  required_providers {
    grafana = {
      source  = "grafana/grafana"
      version = "4.46.0"
    }
  }
}
