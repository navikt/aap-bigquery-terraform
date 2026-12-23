resource "google_datastream_stream" "datastream"  {
    display_name = "Postgres to BigQuery"
    location     = var.region
    stream_id    = "datastream-pgres-bq"

    source_config {
        source_connection_profile = google_datastream_connection_profile.postgresql_connection_profile.id
        postgresql_source_config {
            #bruk default med 0
            max_concurrent_backfill_tasks = 0
            #må settes med riktig postgres publication navn
            publication      = var.publication_name
            replication_slot = var.replication_slot_name
            #Her kan vi filtrere mye med tanke på etterlevelse
            #include_objects {}
            #exclude_objects {}
        }
    }

    destination_config {
        destination_connection_profile = google_datastream_connection_profile.bigquery_connection_profile.id
        bigquery_destination_config {
            data_freshness = var.data_freshness
          single_target_dataset {
            dataset_id = "${var.project}:${var.bigquery_dataset_id}"
          }
        }
    }
    backfill_all {}
    timeouts {}
    # Bruk argumentet `ignore_changes` når du oppretter en ressurs som refererer til data som kan endres i fremtiden, 
    #men som ikke skal påvirke ressursen etter at den er opprettet.
    lifecycle {
      #skape datastream ressurs før den er klar for kobling, ikke sikker om vi trenger det, men i dataplatform template
      ignore_changes = [create_without_validation]
    }
}