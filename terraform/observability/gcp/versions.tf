terraform {
  required_version = ">= 1.12.0, < 2.0.0"

  backend "s3" {}

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "8.3.0"
    }
  }
}
