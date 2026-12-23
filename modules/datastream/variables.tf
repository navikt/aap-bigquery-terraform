variable "cloud_sql_instance_name" {
  type = string
}
variable "project" {
  type = string
}

variable "region" {
  type = string
}

variable "zone" {
  type = string
}

variable "proxy_internal_ip" {
    type = string
}

variable "google_sql_database_name" {
    type = string 
}

variable "db_username" {
  type = string
}

variable "db_password_secret_version" {
  type = string
}

variable "google_datastream_private_connection_id" {
    type = string
}

variable "data_freshness" {
    type = string
    default = "900s"
}

variable "bigquery_dataset_id" {
  type = string
}
variable "replication_slot_name" {
  type = string
  default = "ds_replication"
}
variable "publication_name" {
  type = string
  default = "ds_publication"
}
