terraform {
  required_version = "= 1.17.2"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "8.8.1"
    }
  }
}

#resource block skaper en rekke service agents see:https://docs.cloud.google.com/iam/docs/create-service-agents og 
#https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/workload_identity_service_agent#nested_service_agents
#En service agent er en service account for google maintained resources. 
resource "google_workload_identity_service_agent" "service_agent" {
  parent   = "projects/617704890496/locations/global/serviceProducers/datastream.googleapis.com"
}

#vi velger ut service agent som kan ha rolle datastream.serviceAgent
locals {
  datastream_service_agent_member = one([
    for agent in google_workload_identity_service_agent.service_agent.service_agents:
    agent.principal if agent.role == "roles/datastream.serviceAgent"
  ])
}

#vi gir service agent som kan ha rolle datastream.serviceAgent faktisk rolle som roles/datastream.serviceAgent
#Google skaper serviceAgent automatisk ved opprettelse av datastream men vi ønsker å ha en service agent før 
#for å gi service account tilgang til secret manager. 
resource "google_project_iam_member" "datastream_service_agent" {
  project = "aap-dev-e48b"
  role      = "roles/datastream.serviceAgent"
  member    = local.datastream_service_agent_member
}