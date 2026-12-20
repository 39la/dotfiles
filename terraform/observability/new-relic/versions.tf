terraform {
  required_version = ">= 1.12.0, < 2.0.0"

  backend "s3" {}

  required_providers {
    newrelic = {
      source  = "newrelic/newrelic"
      version = "3.98.0"
    }
  }
}
