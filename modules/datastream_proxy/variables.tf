variable "project" {
  type = string
}

variable "region" {
  type = string
}

variable "zone" {
  type = string
}

variable "proxy_service_account_email" {
  type = string
}

variable "cloud_sql_instance_name" {
  type = string
}

variable "cloud_sql_proxy_image_family" {
  type = string
}

variable "cloud_sql_proxy_image" {
  type = string
}

variable "cloud_sql_proxy_use_private_ip" {
  type = bool
}

variable "cloud_sql_proxy_startup_delay" {
  type = string
}
