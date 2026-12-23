resource "google_datastream_connection_profile" "postgresql_connection_profile" {
    display_name          = "Connection profile to postgres"
    location              = var.region
    connection_profile_id = "aap-postgres-datastream-profile"

    postgresql_profile {
        hostname = var.proxy_internal_ip
        username = google_sql_user.user.name
        secret_manager_stored_password = google_secret_manager_secret_version.db_password_version.id
        database = var.google_sql_database_name
        port = 5432
    }

    private_connectivity {
        private_connection = var.google_datastream_private_connection_id
    }

    lifecycle {
      ignore_changes = [create_without_validation]
    }
}

resource "google_datastream_connection_profile" "bigquery_connection_profile" {
    display_name          = "Connection profile to bigquery"
    location              = var.region
    connection_profile_id = "aap-bigquery-datastream-profile"
    #Datastream burker sin egen service account som kalles service agent. Dette skjer automatisk. 
    bigquery_profile {}
}