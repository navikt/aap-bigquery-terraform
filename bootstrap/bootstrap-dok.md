# Førstegangsoppsett av WIF for GitHub Actions og state bucket 

Målet er å gi GitHub Actions tilgang til GCP med Workload Identity Federation (WIF),
satt opp med Terraform. WIF erstatter langlevde nøkler: workflowen får et kortlivet
token fra GitHub, og GCP godtar det bare hvis det kommer fra dette repoet.

## Struktur

Oppsettet som må finnes før CI kan autentisere, holdes adskilt fra vanlig kode.
Det kjøres lokalt med egen bruker, og CI skal ikke kunne endre sine egne tilganger.

```
modules/bootstrap/   Modul: state-bucket, WIF-pool, WIF-provider og IAM for CI
bootstrap/dev/       Kaller modulen for dev. Kjøres lokalt.
bootstrap/prod/      Kaller modulen for prod. Kjøres lokalt. (kommer)
dev/                 Vanlige ressurser for dev. Kjøres av GitHub Actions.
prod/                Vanlige ressurser for prod. Kjøres av GitHub Actions. (kommer)
```

Hvert miljø har én state-bucket med to state-filer:

| Mappe | State-fil i `aap-terraform-state-dev` |
|-------|----------------------------------------|
| `bootstrap/dev/` | `bootstrap/default.tfstate` (`prefix = "bootstrap"`) |
| `dev/` | `default.tfstate` (ingen prefix) |

To mapper må aldri dele samme state-fil. Da vil hver av dem prøve å slette den andres ressurser.

## Hva modulen oppretter

1. **State-bucket** for Terraform-state.
2. **Workload Identity Pool** (`github-actions`) som tar imot tokens fra GitHub.
3. **Workload Identity Provider** (`github-oidc`) med en betingelse som bare slipper inn
   kjøringer fra dette repoet (numerisk repo- og eier-ID), fra `main`, utløst av `push`
   eller `workflow_dispatch`.
4. **IAM-bindinger** til en *principalSet*, som representerer alle godkjente kjøringer fra repoet:
   - `roles/storage.objectAdmin` på state-bucketen
   - prosjektroller fra `ci_roles` (foreløpig tom)

Pool- og provider-ID kan ikke endres etter opprettelse. En slettet pool eller provider
blokkerer ID-en i 30 dager.

Providerens fulle navn skrives ut som output og brukes som `workload_identity_provider`
i workflowen:

```sh
cd bootstrap/dev
terraform output -raw workload_identity_provider
```

## Migrering av eksisterende state-bucket (dev)

State-bucketen ble opprettet fra `dev/` før bootstrap fantes, og ligger derfor i
`dev/` sin state. Den må flyttes til bootstrap. Uten migrering vil `apply` i bootstrap
feile fordi bucketen finnes, og `dev/` vil prøve å slette bucketen fordi den er fjernet
fra koden.

1. **Bootstrap overtar bucketen** med en `import`-blokk i `bootstrap/dev/`:

   ```hcl
   import {
     to = module.bootstrap.google_storage_bucket.terraform_state
     id = "aap-terraform-state-dev"
   }
   ```

   Kjør `terraform plan` og kontroller: 1 to import, 0 to destroy. Kjør deretter `terraform apply`.

2. **`dev/` slipper bucketen uten å slette den** med en `removed`-blokk i `dev/main.tf`:

   ```hcl
   removed {
     from = google_storage_bucket.terraform_state
     lifecycle {
       destroy = false
     }
   }
   ```

   Kjør `terraform plan` og kontroller: 0 to destroy. Kjør deretter `terraform apply`.

3. **Kontroller:**

   ```sh
   cd dev && terraform state list            # tom
   cd ../bootstrap/dev && terraform state list  # inneholder bucketen og WIF-ressursene
   ```

   Begge mappene skal vise *No changes* ved `terraform plan`.

`import`- og `removed`-blokkene kan fjernes etter vellykket apply.
