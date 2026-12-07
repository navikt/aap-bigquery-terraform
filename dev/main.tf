terraform {
  required_version = "= 1.17.2"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "8.8.1"
    }
  }
}

removed {
  from = google_storage_bucket.terraform_state
  lifecycle {
    destroy = false
  }
}

provider "google" {
  project = "aap-dev-e48b"
  region  = "europe-north1"
}
