locals {
  ci_principal = "principalSet://iam.googleapis.com/${google_iam_workload_identity_pool.wip.name}/attribute.repository_id/${var.repository_id}"
}

provider "google" {
  project = var.project_id
  region  = var.gcp_region
}

resource "google_storage_bucket" "terraform_state" {
  name                        = var.state_bucket
  location                    = var.gcp_region
  storage_class               = "STANDARD"
  force_destroy               = false
  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"

  versioning {
    enabled = true
  }
}


resource "local_file" "default" {
  file_permission = "0644"
  filename        = "${path.root}/backend.tf"
  content         = <<-EOT
  terraform {
    backend "gcs" {
      bucket = "${google_storage_bucket.terraform_state.name}"
      prefix = "bootstrap"
    }
  }
  EOT
}

resource "google_iam_workload_identity_pool" "wip" {
  workload_identity_pool_id = var.pool_id
}

resource "google_iam_workload_identity_pool_provider" "wipp" {
  workload_identity_pool_provider_id = var.provider_id
  workload_identity_pool_id          = google_iam_workload_identity_pool.wip.workload_identity_pool_id
  display_name                       = "WIF AAP datastream"
  disabled                           = false
  attribute_condition                = <<-EOT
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

resource "google_storage_bucket_iam_member" "ci_state" {
  bucket = google_storage_bucket.terraform_state.name
  role   = "roles/storage.objectAdmin"
  member = local.ci_principal
}

resource "google_project_iam_member" "ci" {
  for_each = toset(var.ci_roles)
  project  = var.project_id
  role     = each.value
  member   = local.ci_principal
}

resource "google_service_account" "proxy_auth_vm_sa" {
  account_id   = "proxy-auth-vm-sa"
  display_name = "SA for datastream Cloud Proxy Auth VM"
}

resource "google_project_iam_member" "permissions" {
  project = var.project_id
  role    = "roles/cloudsql.editor"
  member  = "serviceAccount:${google_service_account.proxy_auth_vm_sa.email}"
}

resource "google_service_account_iam_member" "ci_proxy_act_as" {
  service_account_id = google_service_account.proxy_auth_vm_sa.name
  role               = "roles/iam.serviceAccountUser"
  member             = local.ci_principal
}