variable "project" {
    type = string
    default = "aap-dev-e48b"
}
variable "region" {
    type = string
    default = "europe-north1"
}
variable "cloud_sql_instance_name" {
    type = string 
}
variable "secret_id" {
    type = string 
}
variable "sql_user_name" {
  type = string
}

variable "datastream_service_agent_email" {
  description = "Google-managed service agent for the project that runs Datastream."
  type        = string
}