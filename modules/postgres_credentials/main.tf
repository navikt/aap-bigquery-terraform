#ephemeral unngår å lagre passord i state
ephemeral "random_password" "pwd" {
    length = 16
    special = false
}

resource "google_secret_manager_secret" "db_password" {
  project = var.project
  secret_id = var.secret_id
  
  replication {
    # Google-managed default encryption er brukt. 
    user_managed {
      replicas {
        location = var.region
      }
    }
  }
}

resource "google_secret_manager_secret_version" "db_password_version" {
  secret = google_secret_manager_secret.db_password.id
  secret_data_wo_version = 1
  secret_data_wo = ephemeral.random_password.pwd.result
}

resource "google_sql_user" "user" {
  project             = var.project
  name                = var.sql_user_name
  instance            = var.cloud_sql_instance_name
  password_wo         = ephemeral.random_password.pwd.result
  password_wo_version = 1
}

resource "google_secret_manager_secret_iam_member" "datastream_password_access" {
  secret_id = google_secret_manager_secret.db_password.id
  role      = "roles/secretmanager.secretAccessor"
  member    = var.datastream_service_agent_email
}