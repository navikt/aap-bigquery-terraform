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
  project = "aap-dev-e48b"
  region  = "europe-north1"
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
  ci_roles            = ["roles/iam.serviceAccountUser", 
                       "roles/compute.networkAdmin", 
                       "roles/compute.securityAdmin",
                       "roles/datastream.admin",
                       "roles/cloudsql.viewer",
                       "roles/compute.instanceAdmin.v1",
                       "roles/iam.serviceAccountUser"]
  state_bucket        = "aap-terraform-state-dev"
}