terraform {
  required_version = "= 1.17.2"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "8.8.1"
    }
  }
}

provider "google" {
  project = var.project_id
  region  = var.gcp_region
}

# Create CI WIP
module "bootstrap" {
  source              = "../../modules/bootstrap"
  project_id          = "aap-dev-e48b"
  project_number      = "617704890496"
  gcp_region          = "europe-north1"
  pool_id             = "github-actions"
  provider_id         = "github-oidc"
  repository_owner_id = "11848947"
  repository_id       = "1464042546"
  ci_roles            = []
  state_bucket        = "aap-terraform-state-dev"
}