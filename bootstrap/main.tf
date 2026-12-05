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
  region  = var.gpc_region
}

resource "google_storage_bucket" "terraform_state" {
  name                        = "aap-terraform-state-dev"
  location                    = var.gpc_region
  storage_class               = "STANDARD"
  force_destroy               = false
  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"

  versioning {
    enabled = true
  }
}

resource "google_iam_workload_identity_pool" "wip" {
  workload_identity_pool_id = "example-pool-replace-with-var-id"
}

resource "google_iam_workload_identity_pool_provider" "wipp" {
  workload_identity_pool_provider_id = "example-replace-with-var"
  workload_identity_pool_id          = google_iam_workload_identity_pool.wip.workload_identity_pool_id
  display_name                       = "WIF AAP datastream"
  disabled                           = true #hvorfor true i eksempel?
  attribute_condition                = <<EOT
    assertion.repository_owner_id == '${var.repository_owner_id}' &&
    assertion.repository_id == '${var.repository_id}' &&
    assertion.ref == 'refs/heads/main' &&
    assertion.event_name in ['push', 'workflow_dispatch']
    EOT
  attribute_mapping = {
    "google.subject"          = "assertion.sub"
    "attribute.repository_id" = "assertion.repository_id"
  }
  oidc {
    issuer_uri = "https://token.actions.githubusercontent.com"
  }

}