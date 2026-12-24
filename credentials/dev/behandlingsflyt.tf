locals {
  behandlingsflyt = {
    project                        = "aap-dev-e48b"
    cloud_sql_instance_name        = "behandlingsflyt"
    secret_id                      = "datastream-behandlingsflyt-password"
    sql_user_name                  = "db_behandlingsflyt_user"
    region                         = "europe-north1"
    datastream_service_agent_email = local.datastream_service_agent_member
  }
}