output "google_datastream_private_connection_id" {
    description = "value"
    value = google_datastream_private_connection.aap_datastream_private_connection.id
}

output "proxy_internal_ip" {
  value = google_compute_address.aap_cloud_sql_proxy_internal_ip.address
  //Erstatter depends_on i datastream connection profile. 
  //Terraform venter med å opprette datastream/datastream_connection_profile til time_sleep.wait_for_cloud_sql_proxy er ferdig
  depends_on = [time_sleep.wait_for_cloud_sql_proxy]
}
