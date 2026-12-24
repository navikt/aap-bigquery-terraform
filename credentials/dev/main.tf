terraform {
  required_version = "= 1.17.2"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "8.8.1"
    }
    github = {
      source  = "integrations/github"
      version = "~> 6.0"
    }
  }
}

provider "github" {
  owner = "navikt"
}

resource "google_project_service" "workload_identity" {
  project            = "aap-dev-e48b"
  service            = "workloadidentity.googleapis.com"
  disable_on_destroy = false
}

#resource block skaper en rekke service agents see:https://docs.cloud.google.com/iam/docs/create-service-agents og 
#https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/workload_identity_service_agent#nested_service_agents
#En service agent er en service account for google maintained resources. 
resource "google_workload_identity_service_agent" "service_agent" {
  parent = "projects/617704890496/locations/global/serviceProducers/datastream.googleapis.com"
  depends_on = [google_project_service.workload_identity]
}

#vi velger ut service agent som kan ha rolle datastream.serviceAgent
locals {
  datastream_service_agent_member = one([
    for agent in google_workload_identity_service_agent.service_agent.service_agents :
    agent.principal if agent.role == "roles/datastream.serviceAgent"
  ])
}

#vi gir service agent som kan ha rolle datastream.serviceAgent faktisk rolle som roles/datastream.serviceAgent
#Google skaper serviceAgent automatisk ved opprettelse av datastream men vi ønsker å ha en service agent før 
#for å gi service account tilgang til secret manager. 
resource "google_project_iam_member" "datastream_service_agent" {
  project = "aap-dev-e48b"
  role    = "roles/datastream.serviceAgent"
  member  = local.datastream_service_agent_member
}

locals {
  databases = {
    behandlingsflyt = local.behandlingsflyt
  }
}

module "postgres_credentials" {
  source                         = "../../modules/postgres_credentials"
  for_each                       = local.databases
  project                        = each.value.project
  cloud_sql_instance_name        = each.value.cloud_sql_instance_name
  secret_id                      = each.value.secret_id
  sql_user_name                  = each.value.sql_user_name
  region                         = each.value.region
  datastream_service_agent_email = local.datastream_service_agent_member
}

locals {
  postgres_sources = {
    for name, credentials in module.postgres_credentials : name => {
      username                   = credentials.sql_user_name
      db_password_secret_version = credentials.google_secret_version_id
    }
  }
}

resource "github_actions_variable" "db" {
  repository    = "aap-bigquery-terraform"
  variable_name = "POSTGRES_SOURCES"
  value         = jsonencode(local.postgres_sources)
}