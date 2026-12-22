terraform {
  required_version = "= 1.17.2"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "8.8.1"
    }
    time = {
      source = "hashicorp/time"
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
  project = var.project
  region  = var.region
}

module "datastream_proxy" {
  source = "../modules/datastream_proxy"

  project                        = var.project
  region                         = var.region
  zone                           = var.zone
  proxy_service_account_email    = "proxy-auth-vm-sa@${var.project}.iam.gserviceaccount.com"
  cloud_sql_instance_name        = var.cloud_sql_instance_name
  cloud_sql_proxy_image_family   = var.cloud_sql_proxy_image_family
  cloud_sql_proxy_image          = var.cloud_sql_proxy_image
  cloud_sql_proxy_use_private_ip = var.cloud_sql_proxy_use_private_ip
  cloud_sql_proxy_startup_delay  = var.cloud_sql_proxy_startup_delay
}
