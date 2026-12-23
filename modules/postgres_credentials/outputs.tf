output "google_secret_version_id" {
  value = google_secret_manager_secret_version.db_password_version.id
}

output "sql_user_name" {
  value = google_sql_user.user.name
}