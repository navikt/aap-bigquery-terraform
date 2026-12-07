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
  project_id          = var.project_id
  project_number      = var.project_number
  gcp_region          = var.gcp_region
  pool_id             = var.pool_id
  provider_id         = var.provider_id
  repository_owner_id = var.repository_owner_id
  repository_id       = var.repository_id
  ci_roles            = var.ci_roles
  state_bucket        = "aap-terraform-state-dev"
}