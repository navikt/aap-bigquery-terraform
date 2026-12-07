variable "gpc_region" {
  description = "GPC region"
  type        = string
  default     = "europe-north1"
}
variable "repository_id" {
  description = "Id of github repository"
  type        = string
}
variable "repository_owner_id" {
  description = "Owner id of github repository"
  type        = string
}
variable "project_id" {
  type = string
}
variable "project_number" {
  type = string
}
variable "repository" {
  description = "Github repo for AAP datastream terrform"
  type        = string
}
variable "provider_id" {
  description = "Owner id of github repository"
  type        = string
}
variable "pool_id" {
  description = "Id of the workload identity pool"
  type        = string
}