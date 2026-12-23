output "postgres_sources" {
  value = {
    behandlingsflyt = {
        username = module.behandlingsflyt_postgres_credentials.sql_user_name
        db_password_secret_version = module.behandlingsflyt_postgres_credentials.google_secret_version_id
    }
  }
}