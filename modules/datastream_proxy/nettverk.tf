# Oppretter et privat VPC-nettverk i Google Cloud.
# Nettverket skal inneholde VM-en som kjører Cloud SQL Auth Proxy.
resource "google_compute_network" "aap_vpc_network" {
  name                    = "aap-vpc-network"
  project                 = var.project
  auto_create_subnetworks = false
}

# Oppretter et subnett INNE I vårt eget VPC-nettverk.
# Dette subnettet brukes av Cloud SQL Auth Proxy VM.
#
# IP-området 10.2.0.0/24 gir VM-en en privat intern IP-adresse.
resource "google_compute_subnetwork" "aap_vm_auth_proxy_subnetwork" {
  name          = "aap-vm-auth-proxy-subnetwork"
  ip_cidr_range = "10.2.0.0/24"
  region        = var.region
  network       = google_compute_network.aap_vpc_network.id
}

# Reserverer et IP-adresseområde i vårt VPC-nettverk
# for Cloud Proxy Auth VM.
# Dette området kan brukes av Cloud Proxy Auth VM.
resource "google_compute_address" "aap_cloud_sql_proxy_internal_ip" {
  name         = "aap-cloud-sql-proxy-ip"
  project      = var.project
  region       = var.region
  address_type = "INTERNAL"
  subnetwork   = google_compute_subnetwork.aap_vm_auth_proxy_subnetwork.id
}
# Reserverer et IP-adresseområde i vårt VPC-nettverk
# for Private Services Access.
# Dette området kan brukes av Cloud SQL med privat IP.
# prefix_length = 20 betyr at det reserveres et /20-nettverk.
# Dette oppretter IKKE selve Private Services Access-tilkoblingen.
#Trengs bare for Private Services Access: men usikker hvordan man kobler seg mot CloudSQL på nais
#private eller public IP kobling?
#resource "google_compute_global_address" "aap_vpc_ip_range" {
#    name = "aap-vpc-ip-range"
#    project = var.project
#    address_type = "INTERNAL"
#    purpose = "VPC_PEERING"
#    network = google_compute_network.aap_vpc_network.id
#    prefix_length = 20
#}

# Oppretter VPC Network Peering
# mellom vårt VPC-nettverk og Datastream sitt Google-administrerte datastream nettverk.
# subnet = 10.0.0.0/29 er IP-området Datastream bruker til å
# opprette sitt eget subnett på sin side av peering-forbindelsen.
##
# IP-området må være ledig i vårt VPC-adresseområde og må ikke
# overlappe med eksisterende subnett eller reserverte IP-områder.
resource "google_datastream_private_connection" "aap_datastream_private_connection" {
  private_connection_id = "aap-datastream-private-connection"
  display_name          = "AAP Datastream private connection"
  location              = var.region

  vpc_peering_config {
    vpc    = google_compute_network.aap_vpc_network.id
    subnet = "10.0.0.0/29"
  }
}

resource "google_compute_firewall" "allow_datastream_to_cloud_sql" {
  project = var.project
  name    = "allow-datastream-to-cloud-sql"
  network = google_compute_network.aap_vpc_network.name

  allow {
    protocol = "tcp"
    #gir tilgang til postgres-porten
    ports = ["5432"]
  }
  #Tillat trafikk fra følgende IP-adresser
  source_ranges = [google_datastream_private_connection.aap_datastream_private_connection.vpc_peering_config[0].subnet]
}