terraform {
  required_version = ">= 1.12.0, < 2.0.0"

  backend "s3" {}

  required_providers {
    datadog = {
      source  = "DataDog/datadog"
      version = "4.21.0"
    }
  }
}
