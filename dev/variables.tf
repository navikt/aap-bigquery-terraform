variable "cloud_sql_proxy_image_family" {
  description = "The Container-Optimized OS image family used for the Cloud SQL Auth Proxy VM."
  type        = string
  default     = "cos-stable"
}

variable "cloud_sql_proxy_image" {
  description = "The Cloud SQL Auth Proxy container image run on the proxy VM."
  type        = string
  default     = "gcr.io/cloud-sql-connectors/cloud-sql-proxy:2.25.0"
}

variable "cloud_sql_instance_name" {
  type    = string
  default = "behandlingsflyt"
}

variable "cloud_sql_proxy_use_private_ip" {
  description = "Bool flag om cloud sql proxy bør bruker privat eller public ip til cloud sql instans"
  type        = bool
  default     = false
}

variable "cloud_sql_proxy_startup_delay" {
  description = "How long to wait after the proxy VM is created before Datastream validates the connection, giving cloud-init time to start the proxy."
  type        = string
  default     = "60s"
}

variable "project" {
  type    = string
  default = "aap-dev-e48b"
}

variable "region" {
  type    = string
  default = "europe-north1"
}
variable "zone" {
  type    = string
  default = "europe-north1-a"
}
variable "postgres_sources" {
    type = map(object(
        {
            username = string
            db_password_secret_version = string
        }
    ))
}
