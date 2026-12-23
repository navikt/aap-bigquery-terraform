module "behandlingsflyt_postgres_credentials" {
  source = "../../modules/postgres_credentials"
  project                        = "aap-dev-e48b"
  cloud_sql_instance_name        = "behandlingsflyt"
  secret_id = "datastream-behandlingslflyt-password"
  sql_user_name                  = "db_behanldingsflyt_user"
  datastream_service_agent_email = local.datastream_service_agent_member
}