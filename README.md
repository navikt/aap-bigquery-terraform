# aap-bigquery-terraform

Terraform-konfigurasjon for å strømme data fra Cloud SQL til BigQuery med
[terraform-google-bigquery-datastream](https://github.com/navikt/terraform-google-bigquery-datastream).

## Arkitektur

Dataflyten går fra PostgreSQL i Cloud SQL via Cloud SQL Auth Proxy
og Datastream til BigQuery. Oppsettet bygger på modulen og mønstrene fra
[Flex](https://github.com/navikt/flex-bigquery-terraform) og
[AMT](https://github.com/navikt/amt-bigquery-terraform).

TODO: Dokumenter nettverket og Datastream-konfigurasjonen.

## Miljøer

Bootstrap og applikasjonsressurser har hvert sitt Terraform-oppsett og separat state.

| Mappe | Ansvar | GCP-prosjekt | State i GCS |
|-------|--------|-------------|--------------|
| `bootstrap/dev/` | State-bucket, WIF og IAM for GitHub Actions | `aap-dev-e48b` | `aap-terraform-state-dev`, prefix `bootstrap` |
| `dev/` | Datastream og øvrige applikasjonsressurser | `aap-dev-e48b` | `aap-terraform-state-dev`, uten eksplisitt prefix |

Begge oppsettene bruker regionen `europe-north1`.

## Databaseforutsetninger

Databasebruker, publikasjon og replikeringsslot må finnes før Datastream starter.
Databasebrukeren trenger replikerings- og leserettigheter, og logisk dekoding
må være aktivert på Cloud SQL-instansen.
Modulen oppretter ikke databasebrukeren, publikasjonen eller slotten.
Se [modulens forberedelser](https://github.com/navikt/terraform-google-bigquery-datastream#forberedelser).

En ubrukt replikeringsslot kan holde igjen WAL og fylle databasedisken.
Opprett derfor slotten tett opp mot oppstart av Datastream.

TODO: Dokumenter databasekonfigurasjonen.

## Lokal arbeidsflyt

Installer Terraform-versjonen i [`.terraform-version`](.terraform-version).
Se [HashiCorps installasjonsveiledning](https://developer.hashicorp.com/terraform/install)
for installasjon. Verktøy som `tfenv` kan lese versjonen fra filen.

### Kontrollere konfigurasjonen

Disse kontrollene krever ikke GCP-innlogging. Kjør fra repo-roten:

```sh
terraform version
cd dev
terraform fmt -check -recursive
terraform init -backend=false -lockfile=readonly
terraform validate
```

Hvis formateringskontrollen feiler, kjør `terraform fmt -recursive`
fra `dev/` og se gjennom endringene.

`validate` kontrollerer syntaks og intern sammenheng, ikke tilganger eller
tilkoblinger i GCP. `init -backend=false` er for validering, ikke for
å klargjøre kjøring mot felles state.

### Planlegge og utføre endringer

Logg inn:

```sh
gcloud auth login --update-adc
```

Kjør fra `dev/` for applikasjonsressurser, eller `bootstrap/dev/` for
state-bucket, WIF og IAM:

```sh
terraform init -lockfile=readonly
terraform validate
terraform plan
```

`init` kobler opp GCS-backenden. Prosjektet for ressursene er angitt i
provider-konfigurasjonen i `main.tf`, uavhengig av standardprosjektet i `gcloud`.

Se gjennom hele planen før `apply`. Avklar uventede slettinger og erstatninger
før du godkjenner.

For avtalt lokal kjøring:

```sh
terraform apply
```

Kommandoen lager en ny plan og ber om godkjenning. Den utfører ikke automatisk
planen fra forrige `terraform plan`.

### Legge til nye ressurser

Vurder om workflowen trenger flere IAM-rettigheter når du legger til eller
endrer ressurser. Avgrens tilgangen til enkeltressurser der det er mulig.
Prosjektroller for GitHub-identiteten forvaltes gjennom `ci_roles` i
[`bootstrap/dev/main.tf`](bootstrap/dev/main.tf). Listen er foreløpig tom.
Tilgang til enkeltressurser defineres som egne IAM-ressurser i Terraform.

Kjør plan og kontrollert apply i `bootstrap/dev/` før workflowen skal bruke
nye rettigheter. Å fjerne en rolle fra `ci_roles` trekker tilbake bindingen
Terraform forvalter. En lokal kjøring bruker dine egne rettigheter, ikke
GitHub-identitetens.

## GitHub Actions

[Workflowen](.github/workflows/terraform.yml) kjører `fmt`, `init -backend=false -lockfile=readonly` og `validate` på
pull requests og push til `main`. Den kan også startes manuelt fra Actions-fanen.
Valideringsjobben har bare lesetilgang til repoet og ingen GCP-autentisering.

`-backend=false` lar CI validere uten tilgang til state-bucketen.
`-lockfile=readonly` bruker provider-versjonene og kontrollsummene i den
innsjekkede låsefilen uten å endre den.

Jobben `Plan dev` kjører etter validering ved push til `main` og manuell kjøring
fra `main`. Den autentiserer mot GCP med Workload Identity Federation (WIF).
Bare denne jobben har `id-token: write`.
Den kobler til GCS-backenden og kjører `terraform plan`, men ikke `apply`.

### Konfigurasjon

GCP-prosjektet og WIF-providerens fulle ressursnavn er angitt direkte i workflowen.
WIF-provider og IAM-bindinger forvaltes i `bootstrap/dev/`, se
[førstegangsoppsett med Terraform](#førstegangsoppsett-med-terraform).
`terraform -chdir=bootstrap/dev output -raw workload_identity_provider`
viser ressursnavnet som skal brukes i workflowen.

Provideren godtar bare tokens fra dette repoets numeriske eier- og repository-ID,
fra `main`, ved push eller manuell kjøring. GitHub-identiteten får
`roles/storage.objectAdmin` på state-bucketen for å lese og skrive state og
låseobjekter. Dette gir ikke rettigheter til å administrere selve bucketen,
WIF eller andre prosjektressurser. Bootstrap kjøres derfor lokalt med egne
rettigheter; workflowen kjører bare `dev/`.

TODO: Konfigurer godkjenning og `apply` av lagret plan.

## Versjoner og state

Oppdater `.terraform-version` og `required_version` i både `dev/main.tf` og
`bootstrap/dev/main.tf` sammen ved oppgradering.
Workflowen leser versjonen fra `.terraform-version`.

Sjekk provider-låsefilene i både `dev/` og `bootstrap/dev/` inn i Git.
Oppgrader providere i egne endringer, og se gjennom låsefilen og nye planer.
Ikke bruk `init -upgrade` i vanlige CI-kjøringer.

### Legge til eller oppgradere providere

Logg inn med `gcloud auth login --update-adc` før du følger stegene under.
De avsluttes med `plan` mot GCP, som i
[den vanlige lokale arbeidsflyten](#planlegge-og-utføre-endringer).

Ved oppgradering, oppdater providerens versjonskrav i `main.tf`.
Kjør deretter fra miljømappen:

```sh
terraform init -upgrade
terraform providers lock \
  -platform=darwin_arm64 \
  -platform=linux_amd64
terraform validate
terraform plan
```

Ved tillegg av en ny provider bruker du `terraform init` uten `-upgrade`,
og følger deretter de samme stegene for kontrollsummer og validering.

`init` oppdaterer låsefilen for valgte provider-versjoner og plattformen du
kjører på. Den sikrer ikke at alle plattformer fra en tidligere provider-versjon
får nye kontrollsummer. `providers lock` registrerer kontrollsummer for både
Mac med Apple Silicon og Linux-runneren i CI. Kjør den ved tillegg og oppgradering
av providere, og legg til flere `-platform`-valg hvis teamet bruker andre plattformer.

Se gjennom versjons- og kontrollsumendringene i `.terraform.lock.hcl` og
ressursendringene i planen før du sjekker inn. CI bruker fortsatt `-lockfile=readonly`.
Se [HashiCorps dokumentasjon om plattformvalg](https://developer.hashicorp.com/terraform/cli/commands/providers/lock#specifying-target-platforms).

### Lagring av state

Begge oppsettene lagrer state i `aap-terraform-state-dev`, med separate
state-stier angitt i hver sin `backend.tf`. Bootstrap bruker prefix `bootstrap`;
`dev/` beholder sin eksisterende backend uten eksplisitt prefix.
Ikke bruk samme state-sti for begge oppsettene.

Bucketen forvaltes av `module.bootstrap.google_storage_bucket.terraform_state`
i `bootstrap/dev/`, gjennom [`modules/bootstrap`](modules/bootstrap/main.tf).
Versjonering er aktivert, uniform bucket-level access er på og offentlig tilgang
er blokkert. `force_destroy = false` hindrer Terraform i å slette bucketen
mens den inneholder objekter.

State og lagrede planer kan inneholde databasepassord og andre sensitive verdier,
selv om Terraform skjuler dem i terminalutskriften. Begrens tilgangen.
Ikke legg state, planfiler eller credentials i Git.

## Førstegangsoppsett med Terraform

State-bucket, Workload Identity Pool, OIDC-provider og IAM-bindinger for GitHub
Actions forvaltes av Terraform gjennom `bootstrap/dev/`. De skal ikke opprettes
med manuelle `gcloud`-kommandoer. `gcloud` brukes fortsatt til lokal innlogging:

```sh
gcloud auth login --update-adc
```

Brukeren som kjører bootstrap trenger rettigheter til å administrere bucketen,
WIF og de aktuelle IAM-bindingene. Nødvendige GCP-API-er må være aktivert.
Ved tilgangsfeil, avklar manglende tillatelser før du fortsetter.

### Overgangen for dev

Dette er engangsprosedyren som er gjennomført for dev, ikke steg som skal
gjentas ved vanlig lokal kjøring.

Bucketen fantes allerede og ble tidligere forvaltet i `dev/`.
[`bootstrap/dev/import.tf`](bootstrap/dev/import.tf) importerer den til
`module.bootstrap.google_storage_bucket.terraform_state`.
`removed`-blokken i [`dev/main.tf`](dev/main.tf) med `destroy = false`
fjerner den gamle ressursadressen fra dev-state uten å slette bucketen.
Dette flytter forvaltningen av ressursen; selve bucketen og state-objektene
i den beholdes.

Med de daværende backendene initialisert ble endringene først utført i bootstrap,
deretter i dev. Kommandoene ble kjørt fra repo-roten, med gjennomgang av hver plan
før godkjenning:

```sh
terraform -chdir=bootstrap/dev apply
terraform -chdir=dev apply
```

Bootstrap tok over state-bucketen og opprettet WIF og IAM-bindingene.
Apply i `dev/` fjernet bucket-ressursen fra den gamle staten uten å slette den.

Bootstrap-modulen genererer `bootstrap/dev/backend.tf` med GCS-backend og
prefix `bootstrap`. Backend-konfigurasjonen må være på plass før migrering.
Deretter ble `init -migrate-state` kjørt i begge oppsettene:

```sh
terraform -chdir=bootstrap/dev init -migrate-state
terraform -chdir=dev init -migrate-state
```

`init -migrate-state` flytter state ved endring av backend, for eksempel fra lokal
state til GCS. Godkjenn kopiering når Terraform spør. Hvis backenden er uendret,
er det ingen state å flytte. Kommandoen flytter ikke ressursadresser mellom
bootstrap- og dev-state; det håndteres av `import`- og `removed`-blokkene over.

Etter migrering kontrolleres begge oppsettene:

```sh
terraform -chdir=bootstrap/dev state list
terraform -chdir=bootstrap/dev plan
terraform -chdir=dev state list
terraform -chdir=dev plan
```

Bucket-ressursen skal bare finnes i bootstrap-state, og planene skal ikke vise
utilsiktede endringer. Når migreringen er bekreftet, slettes eventuelle lokale
`terraform.tfstate`- og `terraform.tfstate.backup`-filer i begge mapper.
Behold `.terraform/`, som inneholder lokal backend-konfigurasjon og providere.
Ikke legg state eller sikkerhetskopier i Git.

### Nye miljøer

Opprett egne mapper for bootstrap og applikasjonsressurser, for eksempel
`bootstrap/prod/` og `prod/`. Tilpass prosjekt, prosjektnummer, GitHub-ID-er,
WIF-navn og et globalt unikt bucket-navn i bootstrap-konfigurasjonen.
Bruk separate state-prefix for de to oppsettene.

Ved en helt ny bucket starter bootstrap uten `backend.tf`, med lokal state.
Ikke kopier devs `import`-blokk for en bucket som ikke finnes, eller
`removed`-blokken for en ressurs miljøet aldri har forvaltet.
Kjør `terraform init`, gjennomgå planen og kjør `terraform apply` i den nye
bootstrap-mappen. Modulen oppretter bucketen, WIF og IAM, og genererer
`backend.tf`. Kjør så `terraform init -migrate-state` i samme mappe for å
flytte bootstrap-state til GCS.

Konfigurer deretter applikasjonsmappens backend mot den nye bucketen med en annen
state-sti, og kjør `terraform init`, `terraform plan` og kontrollert
`terraform apply` der. Sjekk inn konfigurasjon og låsefiler.
Et nytt miljø trenger også egne jobber i workflowen med riktig Terraform-mappe,
GCP-prosjekt og `workload_identity_provider` fra bootstrap-output.

### Kontrollere GitHub Actions etter oppsett

La WIF- og IAM-endringer få tid til å tre i kraft. Start deretter
Actions > Terraform > Run workflow fra `main`.
Kontroller at autentisering, `terraform init` og `Plan dev` lykkes.
En vellykket plan bekrefter ikke at workflowen kan opprette eller endre ressursene.

TODO: Verifiser skriverettighetene ved første kontrollerte `apply` fra workflowen.

## Manuelt eller eksternt oppsett

TODO: Dokumenter databaseoppsettet.
