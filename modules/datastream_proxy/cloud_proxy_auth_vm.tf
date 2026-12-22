data "google_sql_database_instance" "database_instance" {
  project = var.project
  name    = var.cloud_sql_instance_name
}

locals {
  cloud_sql_proxy_port = 5432
  cloud_sql_proxy_args = join(" ", ["--port ${local.cloud_sql_proxy_port}",
    "--address 0.0.0.0",
    "--structured-logs",
    #for nå bruker vi public ip til cloud sql instans. flag betyr bruk privat hvis variable true 
    var.cloud_sql_proxy_use_private_ip ? "--private-ip" : "",
  data.google_sql_database_instance.database_instance.connection_name])
}

resource "google_compute_instance" "proxy_auth_vm" {
  name         = "proxy-auth-vm"
  machine_type = "n2-standard-2"
  zone         = var.zone

  boot_disk {
    initialize_params {
      image = "projects/cos-cloud/global/images/family/${var.cloud_sql_proxy_image_family}"
    }
  }

  network_interface {
    network    = google_compute_network.aap_vpc_network.name
    subnetwork = google_compute_subnetwork.aap_vm_auth_proxy_subnetwork.self_link
    network_ip = google_compute_address.aap_cloud_sql_proxy_internal_ip.address

    // Tildeler VM-en en ekstern IP. Dette er kun nødvendig hvis VPC-en mangler Private Google
    // Access og hvis proxyen kobler til Cloud SQL over offentlig IP.
    access_config {}
  }

  service_account {
    email  = var.proxy_service_account_email
    scopes = ["cloud-platform"]
  }
  metadata = {
    // vi bruker cloud-init for å installere cloud auth proxy på VM.
    user-data = templatefile("${path.module}/cloud-init.yaml.tftpl", {
      // https://github.com/GoogleCloudPlatform/cloud-sql-proxy/releases
      image = var.cloud_sql_proxy_image
      args  = local.cloud_sql_proxy_args
      port  = local.cloud_sql_proxy_port
    })
    purpose = "datastream"
    use     = "cloud-sql-proxy"
  }
}

resource "time_sleep" "wait_for_cloud_sql_proxy" {
  depends_on      = [google_compute_instance.proxy_auth_vm]
  create_duration = var.cloud_sql_proxy_startup_delay

  triggers = {
    compute_instance_id = google_compute_instance.proxy_auth_vm.id
  }
}