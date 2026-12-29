> The design document for LiraSpaces-Infra. This copy is the one to update; the copy in the Lira repository was its starting point (1 Dec 2026).

# Liraspaces on Terraform: architecture and working agreement

**Status:** Accepted (1 Dec 2026). Items still marked **Decide** need the owner's answer before that part is built.

**Goal:** every Azure resource that Liraspaces uses is created by Terraform only, from one GitHub repository. Each service has a reusable module; each environment (dev, prod) has its own folder that puts the modules together, its own `.tfvars` and its own state file. Everything runs in the owner's own Azure subscription, in Central India.

---

## 0. Owner's rules (confirmed 1 Dec 2026)

Every change, by anyone or any AI assistant, follows these. `AGENTS.md` and `CONTRIBUTING.md` are built from them; the sections below give the detail and the reasons.

**Tools and accounts**
1. Terraform CLI v1.16.7 and azurerm v5.15.0, pinned exactly; `hashicorp/random` 3.9.1, pinned exactly, in a module that needs it.
2. Azure CLI and Terraform CLI installed.
3. One Azure account, the owner's, made with a personal email. Friends are invited into it.
4. Region: Central India (`cin`). Front Door, its WAF policy and Communication Services are global Azure services with no region (Communication Services keeps its data in India); their names still end in `cin`.

**Structure**
5. `infra-modules/` holds one folder per service with `main.tf`, `providers.tf`, `variables.tf`, `outputs.tf`, `locals.tf`, `README.md` and `env/terraform.tfvars`.
6. A module with a provider block can be run on its own, from its own folder. The root-only modules have no provider block and are used from a root only (decided 8 and 9 Dec 2026, section 3): `resource-group`, `virtual-network`, `network-security-group`, `storage-account` (8 Dec 2026), and `key-vault`, `container-registry`, `identity`, `postgresql-flexible`, `container-apps`, `private-dns-zone`, `private-endpoint`, `monitor-diagnostics`, `virtual-machine`, `alerts`, `event-grid`, `defender-storage`, `function-app`, `log-analytics` and `app-insights` (9 Dec 2026), and `automation-account` (17 Dec 2026). The modules not in that list (the rest, not used by `liraspaces-dev`) keep their provider block until a root needs them.
7. `lira-state-bootstrap` creates only the state resource group, the storage account and its containers, plus the one data-plane role that lets the owner use that account (shared keys are off, so without it the state cannot be read or written).
8. `liraspaces-foundation` creates each environment's resource group, VNet and subnets.
9. `liraspaces-dev` and `liraspaces-prod` are separate folders, each with its own code, calling the modules. There is no QA environment (owner's decision, 1 Dec 2026).

**Code**
10. Data blocks go only in the environment folders (current client config, resource group, VNet, subnets). Never in modules.
11. Pre or post conditions on resources where they protect something.
12. A validation block, with a condition and an error message, on every variable that has rules.
13. Tags use `merge` with a created date, and carry the author's name (section 3, "Tags").
14. Reusable code: built-in functions and `for_each`, no repeated blocks.
15. Comments wherever possible.
16. Naming: `<type>-lira-[role]-<env>-<region>`, hyphens only where Azure allows them; `rg`, `sa`, `acr` and the other types in section 3. No author name in resource names.

**Secrets and the public repository**
17. Secrets are `sensitive` and never appear in logs or output.
18. `terraform.tfvars` is committed: names and ids only, no secrets.
19. The subscription id is the variable `subscription_id`, read by every `provider` block, with its value in the committed `env/*.tfvars` (an identifier, not a credential). `ARM_SUBSCRIPTION_ID` is not used. (Changed 1 Dec 2026 on the owner's request.)
20. The repository is public on GitHub Free.

**State**
21. State lives in its own resource group; each environment has its own container in the state account.

**Workflow**
22. `terraform fmt` and `terraform validate` pass before every PR.
23. One module per PR, reviewed before merge. The one exception is the owner's starting code for all modules, which goes in one PR (decided 5 Dec 2026). Code in GitHub; pipelines in Azure DevOps.
24. Friends test only in `rg-lira-dev-cin` and never create resource groups, VNets or subnets.

**Later**
25. Everything moves to private networking in a few weeks (section 4, "Going private later").

**Enterprise plans, private by default (decided 8 Dec 2026, public test switch added the same day)**
27. New service modules use enterprise plans that support VNet integration and private networking, never the cheapest tier: Azure Firewall Premium (Standard by variable), Premium v3 for App Service, Elastic Premium or Premium v3 for Function App, Workflow Standard for Logic App, the Standard tier of AKS, three zones and 4-core nodes. Private is the default and the secure setting: no public access on App Service, Function App and Logic App (private endpoint plus a VNet integration subnet), a private AKS API, a Container Instances group with a private address. Until the later rework (8 Dec 2026), public access can be switched on by an explicit variable for module testing only, so friends can deploy-test from a laptop without the foundation subnets: `public_network_access_enabled` (app-service, function-app, logic-app), `ip_address_type` Public or None (container-instances) and `private_cluster_enabled = false` with `authorized_ip_ranges` (aks). The default stays private, a precondition requires the subnet while the module is private, the enterprise plans and SKUs do not change, and production never sets these variables. Edge services that exist to face the internet (Front Door, Application Gateway, the firewall's outbound address) stay. The cost is higher, and a private test needs the foundation subnets (decision 3 in section 11); a test with the switch on does not. One agreed exception (8 Dec 2026): the attachment malware-scan Function runs on Flex Consumption (module `function-app` with `sku_name` FC1), which is pay-per-run but private by default and VNet-integrated.

**Keeping the documents true**
26. A change to any rule, name, structure, version or step is made everywhere it appears, in the same change, during the initial build and after it. DESIGN.md owns the decisions; the other files repeat what their reader needs:

| File | Owns or repeats | Updated when |
|---|---|---|
| `DESIGN.md` | Owns every decision: rules, structure, naming, tags, state, workflow | Any decision changes (first) |
| `AGENTS.md` | Repeats the rules an AI session must follow, for any AI tool | A rule, name, structure or check changes |
| `CLAUDE.md` | Imports `AGENTS.md` (Claude Code reads this file); holds only Claude-specific notes | A Claude-specific note changes |
| `docs/STATUS.md` | The short current state: done, pending, next step | A step is finished or a decision is made |
| `docs/session-log.md` | The detailed history by date; read only when needed | At the end of a working session |
| `CONTRIBUTING.md` | Repeats what an author does, step by step | Setup, rules, testing steps or the PR checklist change |
| `README.md` | Repeats the overview: structure, layers, naming and tags tables, module table | Structure, naming, tags or a module's status changes |
| `PROMPT-*.md` | Task briefs; they point to DESIGN.md and repeat only task details | The task or a decision it names changes |
| `infra-modules/<module>/README.md` | The module's inputs, outputs and usage | Its variables, outputs or behaviour change |

Before ending a change, search all of these for the old wording (`git grep`) and fix every hit, then say in the summary which files were updated.

---

## 1. Azure services Liraspaces needs

Each service is one module in `infra-modules/` and one ticket in the Liraspaces TF space in Lira.

| # | Service | What Liraspaces uses it for | Module | Ticket |
|---|---|---|---|---|
| 1 | Resource group | One per environment, one for Terraform state | `resource-group` | LTF-8 |
| 2 | Virtual network and subnets | Private endpoints, the Container Apps environment, VMs and (later) the deployment agent | `virtual-network` | LTF-9 |
| 2a | Network security groups | One NSG per subnet key (`pe`, `cae`, `vm`, `agents`); rules come from tfvars as services need them | `network-security-group` | to be assigned |
| 3 | Storage account (Blob) | Ticket attachments (private `attachments` container, CORS for the site address only); also the Terraform state account | `storage-account` | LTF-10 |
| 4 | Private DNS zones | Name resolution for private endpoints (`privatelink.*` zones linked to the VNet) | `private-dns-zone` | LTF-24 |
| 5 | Private endpoints | Storage, Key Vault, PostgreSQL and the registry reachable only from the VNet | `private-endpoint` | LTF-25 |
| 6 | Key Vault | Database passwords, the Google client secret, the token encryption key, the mail connection string | `key-vault` | LTF-11 |
| 7 | Container Registry | The web and API images | `container-registry` | LTF-12 |
| 8 | Managed identities and role assignments | The apps pull images and read blobs and secrets with their identity: no registry password or storage key | `identity` | LTF-13 |
| 9 | Virtual machine | The self-hosted deployment agent when resources go private | `virtual-machine` | LTF-14 |
| 10 | PostgreSQL Flexible Server | The Liraspaces database (PostgreSQL 16) | `postgresql-flexible` | LTF-15 |
| 11 | Container Apps environment and apps | `ca-lira-web` (the site, public ingress) and `ca-lira-api` (NestJS, internal ingress) | `container-apps` | LTF-16 |
| 12 | Log Analytics workspace | Logs from the apps and diagnostic settings | `log-analytics` | LTF-18 |
| 13 | Application Insights | Traces, requests and metrics from the API | `app-insights` | LTF-19 |
| 14 | Diagnostic settings | Resource logs and metrics sent to Log Analytics | `monitor-diagnostics` | LTF-20 |
| 15 | Alerts and action group | Paging on `/ready` failures, 5xx and error rates | `alerts` | LTF-21 |
| 16 | Communication Services (Email) | Confirm-your-email and password-reset mail | `communication-services` | to be assigned |
| 17 | Front Door | TLS and one entry point for the site | `front-door` | to be assigned |
| 18 | Web application firewall (WAF) policy | The rules Front Door applies to requests | `waf-policy` | to be assigned |
| 19 | Azure Load Balancer | Spreads TCP/UDP traffic over virtual machines. The Liraspaces apps run on Container Apps and do not need it; the module is there for VM workloads (added 5 Dec 2026) | `load-balancer` | to be assigned |
| 20 | Azure Firewall | Filters outbound and inbound traffic of the VNet with a firewall policy (network and application rules). Default SKU Premium; Standard by variable; Basic is not offered. Not needed by the apps today: the module is there for later hub or egress control (added 7 Dec 2026) | `azure-firewall` | to be assigned |
| 21 | Application Gateway with WAF | A regional web entry point (WAF_v2) with its own WAF policy (OWASP rule set), listeners, backend pools and routing rules. Separate from Front Door and its `waf-policy` (added 7 Dec 2026) | `application-gateway` | to be assigned |
| 22 | Container Instances | Runs a container group without a cluster: one-off jobs and small services. Private address in a delegated subnet by default (`ip_address_type` Public or None for tests only; added 7 Dec 2026, changed 8 Dec 2026) | `container-instances` | to be assigned |
| 23 | Function App | Event-driven code on a Linux Elastic Premium plan (default EP1; Premium v3 or `FC1` Flex Consumption by `sku_name`: one module, the plan chosen by the variable). `FC1` is a pay-per-run app with the `snet-lira-func` subnet (delegated to `Microsoft.App/environments`) and identity-based storage, used for the attachment malware-scan Function: an agreed exception to rule 27. Storage through its managed identity; private by default (added 7 Dec 2026, changed 8 Dec 2026) | `function-app` | to be assigned |
| 24 | Logic App | A Logic App Standard on a Workflow Standard plan (WS1), private by default with VNet integration and a managed identity; the workflows are deployed later (added 7 Dec 2026, changed to Standard 8 Dec 2026) | `logic-app` | to be assigned |
| 25 | App Service | A Linux web app (container or language runtime) on its own or a shared Premium v3 plan (default P1v3). Private by default (added 7 Dec 2026, changed 8 Dec 2026) | `app-service` | to be assigned |
| 26 | AKS | A Kubernetes cluster: Azure CNI overlay, Entra sign-in with Azure RBAC, Standard tier, three zones, private API by default (`private_cluster_enabled = false` for tests only), no local accounts. The apps run on Container Apps; the module is there for workloads that need Kubernetes (added 7 Dec 2026) | `aks` | to be assigned |
| 27 | Defender for Storage | Malware scanning on upload for the attachments storage account only (never subscription-wide), with a monthly GB cap; scan results go to Event Grid (ADR-0016 in the app repo, added 8 Dec 2026) | `defender-storage` | to be assigned |
| 28 | Event Grid | A custom topic that receives Defender scan results, delivered by managed identity to a storage queue (`scan-results`, poison queue `scan-results-poison`) with a dead-letter container (added 8 Dec 2026). In dev the API app keeps one replica always running (`min_replicas = 1`, 16 Dec 2026): a cold start of the scaled-to-zero API took longer than the web proxy's 60 s timeout and sign-ups got a 504; the web app still scales to zero. In dev the topic accepts public publishing (`public_network_access_enabled = true`): the first scan test (15 Dec 2026) showed Defender's publish refused with `ClientIPRejected` while it was off, so no event reached the queue; local auth stays off. Whether a private topic can receive Defender's results is open for prod and must be decided before prod (the "prod all private" rule). The Function sends telemetry to `appi-lira-dev-cin` through a Key Vault reference (its identity has Key Vault Secrets User), so the connection string stays out of state. Its identity gets both storage roles at the Function storage account scope, because the same roles at queue and container scope failed Event Grid's delivery check (15 Dec 2026) | `event-grid` | to be assigned |
| 29 | Automation account | Stops the dev PostgreSQL server every evening, by schedule, so the database compute is not billed overnight (the owner starts it by hand when needed; changed 28 Dec 2026). PostgreSQL Flexible Server has no autoscale and no scale to zero; stopping is the only way to stop the compute charge. An Automation account (`Basic`, the only paid SKU: an agreed exception to rule 27) with a system-assigned identity, PowerShell 7.2 runbooks, schedules and role assignments; the first 500 job minutes a month are free (added 17 Dec 2026) | `automation-account` | to be assigned |

Outside Azure, and not managed by Terraform: DNS for the site domain, the Google OAuth client, and GitHub.

---

## 2. Repository

A GitHub repository, `LiraSpaces-Infra`, under the owner's account. Friends are invited as **collaborators**: personal repositories have only that one role, which can push branches and open pull requests. Branch rules (section 6) stop anyone, including collaborators, from pushing to `main`.

**Decided (30 Nov 2026):** GitHub Free, so the repository is **public**: on Free, branch protection and rulesets work only on public repositories.

**Decided (1 Dec 2026):** each `env/*.tfvars` is **committed**. It holds names, regions, SKUs, address ranges and resource ids, none of them secret (a subscription id is an identifier, not a credential). The subscription for the provider is the variable `subscription_id`, whose value is in every `env/*.tfvars` file (decided 1 Dec 2026; it goes away with the module provider blocks). Passwords, keys, connection strings, SAS tokens, state and plan files are never committed; a password comes from `random_password` stored in Key Vault, or a `sensitive` variable set through `TF_VAR_...`.

**Decided (1 Dec 2026), the owner's layout:**

```
LiraSpaces-Infra/
├── README.md  CONTRIBUTING.md  AGENTS.md  CLAUDE.md  .gitignore
├── docs/                                # STATUS.md (current state), session-log.md (history), module-readme-template.md
├── infra-modules/                       # one folder per service; NO data blocks; each can run on its own
│   ├── resource-group/
│   │   ├── main.tf  providers.tf  variables.tf  outputs.tf  locals.tf  README.md
│   │   └── env/terraform.tfvars         # committed test values: names and ids of the dev resource group, VNet, subnets
│   ├── virtual-network/                 # VNet + subnets (+ NSG association)
│   ├── network-security-group/          # NSGs and their rules, one NSG per subnet key
│   ├── storage-account/  private-dns-zone/  private-endpoint/  virtual-machine/
│   └── identity/  key-vault/  container-registry/  postgresql-flexible/  container-apps/  log-analytics/
│       app-insights/  monitor-diagnostics/  alerts/  communication-services/  front-door/  waf-policy/  load-balancer/
│       azure-firewall/  application-gateway/
│       container-instances/  function-app/  logic-app/  app-service/  aks/
│       defender-storage/  event-grid/  automation-account/
├── lira-state-bootstrap/                # run once: rg-lira-tfstate-shared-cin, the state account, containers tfstate-bootstrap/-dev/-prod
│   ├── main.tf  providers.tf  variables.tf  outputs.tf  locals.tf  README.md
│   └── env/terraform.tfvars
├── liraspaces-foundation/               # ONE set of code, one state per environment
│   ├── main.tf  providers.tf  backend.tf  variables.tf  outputs.tf  locals.tf  README.md
│   └── env/dev.tfvars  prod.tfvars
│                                        # per environment: rg-lira-<env>-cin, VNet, subnets; later the agent VM and DNS zones
├── liraspaces-dev/                      # its own code; data.tf reads the dev foundation; calls the service modules
│   ├── main.tf  providers.tf  backend.tf  data.tf  variables.tf  outputs.tf  locals.tf  README.md
│   └── env/terraform.tfvars
└── liraspaces-prod/                     # same files, its own code
```

**Three separate environment folders, not one root with per-environment tfvars.** The owner chose this so that environments can differ on purpose as they grow (prod gets a feature before or after dev) without `count` switches in shared code. The cost is that a change is copied to each folder; the modules keep that small. The one shared root is `liraspaces-foundation`, which holds only the network, so its code rarely changes.

**Running a module on its own:** a module that still has a provider block holds in its `providers.tf` the `terraform` block and a `provider "azurerm" { subscription_id = var.subscription_id, features {} }` block, so an author runs `terraform apply -var-file=env/terraform.tfvars` inside the module folder with local state. **Root-only modules (owner, 8 and 9 Dec 2026):** `resource-group`, `virtual-network`, `network-security-group`, `storage-account` (8 Dec 2026), and `key-vault`, `container-registry`, `identity`, `postgresql-flexible`, `container-apps`, `private-dns-zone`, `private-endpoint`, `monitor-diagnostics`, `virtual-machine`, `alerts`, `event-grid`, `defender-storage`, `function-app`, `log-analytics` and `app-insights` (9 Dec 2026), and `automation-account` (17 Dec 2026) have no `provider` block and no `subscription_id` variable and are not run on their own; they are tested through the roots (`lira-state-bootstrap`, `liraspaces-foundation`, `liraspaces-dev`), whose provider block holds the subscription, and the calls have an active `depends_on`. The 9 Dec 2026 change was made on the branch `feat/dev-environment` so `liraspaces-dev` can wire every module it needs; friends' standalone tests for these modules stop (they test through a root or a copy of the call). The cost of a provider block inside a module: a caller may not use `count`, `for_each` or `depends_on` on that module call (loops go inside the module, over maps), and a module call is removed by destroying its resources first (`terraform destroy -target=module.<name>`), then deleting the block. **`depends_on` (owner's decision, 1 Dec 2026):** every module call in a root lists `depends_on` for the blocks it relies on, even where a reference already orders the work, so no dependency is left to inference. It goes in the calling root's module block, never inside the module's own `main.tf`, and it is always the first attribute of the block, above `source` (owner's decision, 8 Dec 2026), except that `count` or `for_each`, when the call uses one, comes before it (15 Dec 2026). Terraform forbids it while a module has its own provider block: it is active on the calls of the root-only modules; every other module call carries the line commented out until its provider block is removed (`# depends_on = [module.x]`) with a note, and resources inside a module or root (not module calls) already use an active `depends_on`.

We do not use Terraform CLI workspaces for environments. They share one backend and one set of credentials, so a mistyped `workspace select` can change prod.

---

## 3. Module standard (every module, every author)

- **Data blocks live only in the environment folders** (`liraspaces-dev`, `-prod`, in `data.tf`): `azurerm_client_config` (the tenant id for Key Vault and the caller's object id), and the environment's resource group, VNet and subnets made by `liraspaces-foundation`. Their `.name` and `.id` are passed into each module call. **A module never has a data block.** It takes names and ids as variables, so the same module works in dev, prod, in an author's standalone test, and in a root that creates the resource group in the same apply (a data block there is read at plan, before the group exists, and fails). During development the owner has already made the dev resource group and VNet, so authors put those names and ids straight into their module's `env/terraform.tfvars`.
- **Inputs:** typed variables with a `description` and a `validation` block (condition and error message) wherever a value has rules (names, SKUs, CIDRs). Use `optional()` object attributes in place of long lists of flags. A variable has no default when getting it wrong would be costly.
- **Conditions:** `precondition` or `postcondition` in `lifecycle` blocks where they protect something real (subnet CIDRs inside the VNet's address space, a private endpoint with at least one DNS zone id).
- **No `backend` block in a module; a `provider` block is allowed** so the module can be run on its own (section 2), except the root-only modules named in section 3 ("Running a module on its own"), which have none. `providers.tf` pins Terraform v1.16.7 and azurerm 5.15.0 exactly.
- **Names follow the naming convention below.** They are built in `locals` from the type, `lira`, an optional role, the environment and the region; a module never holds a literal name.
- **Tags on everything** (the required keys are under "Tags" below): `tags = merge(var.tags, local.module_tags, { CreatedDate = formatdate("YYYY-MM-DD", timestamp()) })`, with `lifecycle { ignore_changes = [tags["CreatedDate"]] }` so plans stay clean. Callers build `var.tags` with `merge(common tags, call-specific tags)` in the module block.
- **Reusable code:** `for_each` over maps (subnets, containers, DNS zones, rules) and built-in functions (`merge`, `lookup`, `try`, `coalesce`, `cidrsubnet`, `toset`) in place of repeated blocks.
- **Comments wherever they help:** every resource, data block, module call, variable group and non-obvious expression has a short comment saying what it is for and why it is set that way, so a reader new to Terraform can follow the file.
- **Network security (decided 2 Dec 2026):** NSGs are their own module (`network-security-group`: a map of NSGs, each with a map of rules, created with `for_each` inside the module). `liraspaces-foundation` creates one NSG per subnet key and passes the ids to `virtual-network` as `network_security_group_ids` (keyed by subnet key), and that module makes the association, so the VNet module never knows the rules. The baseline is Azure's default rules (VNet traffic allowed, Internet inbound denied); rules are added in the tfvars as a service needs them (for example the Container Apps rules when that module arrives). The `pe` subnet sets `private_endpoint_network_policies = "NetworkSecurityGroupEnabled"` so its NSG applies to private endpoints, and `default_outbound_access_enabled = false` because it never needs the internet; `vm`, `agents` and `cae` keep default outbound access until a NAT gateway is decided.
- **Resource local names say what the resource is:** never `this`. Use the service or role, e.g. `azurerm_resource_group.resource_group`, `azurerm_storage_account.storage_account`, `azurerm_subnet.subnet`, `azurerm_management_lock.resource_group_lock`. Where one module holds two resources of one type, name each by its job (`vnet_link`, not `this`).
- **Secure defaults:** public network access off where the service allows it (a variable turns it on while testing), TLS 1.2 minimum, HTTPS only, shared key access off where supported, diagnostic settings sent to Log Analytics when a workspace id is given, protection from deletion on data stores in prod. `prevent_destroy` cannot take a variable, so a module does not hold it: the resource-group module's optional lock (`resource_group_lock_enabled`, `lock_level`) protects a whole group, and a data-store module that needs `prevent_destroy` documents that the prod folder sets it.
- **Outputs:** only what callers need (ids, names, FQDNs). A secret is never an output. If one has to be, it is `sensitive = true`.
- **Every module ships with** a `README.md` (terraform-docs plus the author's notes) and its committed `env/terraform.tfvars`.
- **Authors follow `CONTRIBUTING.md`** in the infra repository: the step-by-step guide for anyone writing a module.

### Naming convention (decided 1 Dec 2026)

```
<type>-lira-[<role>]-<env>-<region>
```

- `type` first: the abbreviation below. `lira` always. `role` only when there are several of one type (`web`/`api`, subnet purposes). `env` is `dev`, `prod`, or `shared` for the state resources. `region` is last: `cin` (Central India, `centralindia`); the region is confirmed in the portal before the first apply.
- Hyphens wherever Azure allows them; where it does not (storage account, container registry) the same parts are joined with nothing between.
- No author name in names (it goes in a tag). If a name that must be unique across Azure is taken, add `01` before the region.
- Key Vault keeps a deleted vault's name reserved during soft delete, so a test vault is purged after `destroy` (the provider does this when purge protection is off, which it is outside prod). Purging needs a subscription-level permission, so a guest without Contributor at subscription level may be refused (the DevOps group has it); if purging still fails, the owner runs `az keyvault purge --name <name>`.

| Resource | Type | Dev example |
|---|---|---|
| Resource group | `rg` | `rg-lira-dev-cin`; state: `rg-lira-tfstate-shared-cin` |
| Virtual network | `vnet` | `vnet-lira-dev-cin` |
| Subnet | `snet` | `snet-lira-pe-dev-cin`, `snet-lira-cae-dev-cin`, `snet-lira-vm-dev-cin`, `snet-lira-agents-dev-cin`, `snet-lira-agw-dev-cin`, `snet-lira-aci-dev-cin`, `snet-lira-app-dev-cin`, `snet-lira-func-dev-cin`, `snet-lira-aks-dev-cin` (and `AzureFirewallSubnet`, the fixed name) |
| Network security group | `nsg` | `nsg-lira-pe-dev-cin`, `nsg-lira-cae-dev-cin`, `nsg-lira-vm-dev-cin`, `nsg-lira-agents-dev-cin` |
| Storage account | `sa` | `saliraattachdevcin`; state: `saliratfstatesharedcin` |
| Blob container | (plain) | `attachments`; state: `tfstate-bootstrap`, `tfstate-dev`, `tfstate-prod` (Azure container names need 3 or more characters, hence the `tfstate-` prefix) |
| Container registry | `acr` | `acrliradevcin` |
| Key Vault | `kv` | `kv-lira-dev-cin` |
| PostgreSQL Flexible Server | `psql` | `psql-lira-dev-cin` (database `lira`) |
| Container Apps environment | `cae` | `cae-lira-dev-cin` |
| Container app | `ca` | `ca-lira-web-dev-cin`, `ca-lira-api-dev-cin` |
| Managed identity | `id` | `id-lira-api-dev-cin` |
| Log Analytics workspace | `log` | `log-lira-dev-cin` |
| Application Insights | `appi` | `appi-lira-dev-cin` |
| Diagnostic setting | `diag` | `diag-lira-kv-dev-cin` |
| Action group | `ag` | `ag-lira-dev-cin` |
| Alert | `alert` | `alert-lira-psqlcpu-dev-cin` |
| Private endpoint | `pep` | `pep-lira-kv-dev-cin` |
| Private endpoint NIC | `nic` | `nic-lira-pepkv-dev-cin` |
| DNS zone VNet link | `vnetlink` | `vnetlink-lira-vault-dev-cin` |
| Private endpoint connection | `psc` | `psc-lira-kv-dev-cin` |
| Private endpoint DNS zone group | `pdzg` | `pdzg-lira-kv-dev-cin` |
| Management lock | `lock` | `lock-lira-tfstate-shared-cin` |
| Load balancer | `lb` | `lb-lira-web-dev-cin`; its public IP `pip-lira-lbweb-dev-cin` |
| Front Door profile, endpoint | `afd`, `fde` | `afd-lira-dev-cin`, `fde-lira-dev-cin` |
| Front Door WAF policy | `waf` | `wafliradevcin` (Azure allows letters and digits only) |
| Communication Services, Email service | `acs`, `email` | `acs-lira-dev-cin`, `email-lira-dev-cin` |
| Front Door origin group, origin, route, security policy | `og`, `origin`, `route`, `secp` | `og-lira-dev-cin`, `origin-lira-web-dev-cin`, `route-lira-dev-cin`, `secp-lira-dev-cin` |
| Load balancer frontend, backend pool | `fe`, `bep` | `fe-lira-lbweb-dev-cin`, `bep-lira-lbweb-dev-cin` |
| Azure Firewall, firewall policy | `afw`, `afwp` | `afw-lira-dev-cin`, `afwp-lira-dev-cin` |
| Container group | `ci` | `ci-lira-jobs-dev-cin` |
| App Service plan, web app | `asp`, `app` | `asp-lira-web-dev-cin`, `app-lira-web-dev-cin` (the app name is a public host name, so it must be unique in all of Azure) |
| Function app | `func` | `func-lira-orders-dev-cin` (also a public host name; its plan is `asp-lira-<role>-dev-cin`) |
| Logic app | `logic` | `logic-lira-orders-dev-cin` |
| Event Grid topic | `evgt` | `evgt-lira-scan-dev-cin` |
| Automation account | `aa` | `aa-lira-ops-dev-cin` |
| Automation runbook, schedule | `rb`, `sch` | `rb-lira-dbstate-dev-cin`, `sch-lira-dbstop-dev-cin` |
| Custom role definition | `role` | `role-lira-psqlstartstop-dev-cin` |
| AKS cluster, its node resource group | `aks`, `rg` | `aks-lira-dev-cin`, `rg-lira-aksnodes-dev-cin` (Azure fills the node group) |
| Firewall public IPs, IP configurations | `pip`, `ipconfig` | `pip-lira-afw-dev-cin`, `pip-lira-afwmgmt-dev-cin`, `ipconfig-lira-afw-dev-cin`, `ipconfig-lira-afwmgmt-dev-cin` |
| Firewall rule collection group | `rcg` | `rcg-lira-<key>-dev-cin` |
| Application Gateway, its WAF policy | `agw`, `wafp` | `agw-lira-dev-cin`, `wafp-lira-agw-dev-cin` |
| Application Gateway public IP, frontend, gateway IP configuration | `pip`, `fe`, `ipconfig` | `pip-lira-agw-dev-cin`, `fe-lira-agw-dev-cin`, `ipconfig-lira-agw-dev-cin` |
| Application Gateway parts (key from the caller) | `feport`, `bep`, `bhs`, `probe`, `lis`, `cert`, `rule` | `feport-lira-443-dev-cin`, `bep-lira-web-dev-cin`, `bhs-lira-web-dev-cin`, `probe-lira-web-dev-cin`, `lis-lira-web-dev-cin`, `cert-lira-web-dev-cin`, `rule-lira-web-dev-cin` |
| VM NIC IP configuration | `ipconfig` | `ipconfig-lira-vmagent-dev-cin` |
| Container Apps managed resource group (Azure fills it) | `rg` | `rg-lira-caeinfra-dev-cin` |
| Private DNS zone | (fixed by Azure) | `privatelink.vaultcore.azure.net` |
| Virtual machine | `vm` | `vm-lira-agent-dev-cin` |
| VM NIC, OS disk, public IP | `nic`, `osdisk`, `pip` | `nic-lira-vmagent-dev-cin`, `osdisk-lira-vmagent-dev-cin`, `pip-lira-vmagent-dev-cin` |

### Tags (decided 1 Dec 2026)

Every resource carries these. A module rejects a call whose `var.tags` misses a required caller key (a `validation` block).

| Key | Value | Set by |
|---|---|---|
| `Application` | `Lira Spaces` | Caller (root or module tfvars) |
| `Environment` | `dev`, `prod`, `shared` | Caller |
| `Owner` | the person accountable for the environment (first name) | Caller |
| `CostCenter` | per calling root: `CC-Bootstrap` (`lira-state-bootstrap`), `CC-Foundation` (`liraspaces-foundation`, the same for dev and prod), `CC-Dev` (`liraspaces-dev`), `CC-Prod` (`liraspaces-prod`). One value per calling root, so every resource it creates shares it | Caller |
| `CostCenterEnvironment` | the cost centre split by environment: `CC-Foundation-Dev`, `CC-Foundation-Prod`; the same as `CostCenter` where a root has one environment | Caller |
| `Purpose` | what the calling root is for: `State management - Bootstrap-Resources`, `Lira Spaces Foundation-Resources`, `Lira Spaces Dev-Resources` | Caller |
| `BusinessContact` | one name, initial first: `Y Varun Tej` (never an email) | Caller |
| `SupportContact` | two names joined with `;`: `T Sumanth; K Naveen` (never emails) | Caller |
| `Criticality` | `high`, `medium` or `low`: `high` for bootstrap and foundation, `low` for dev | Caller |
| `ManagedBy` | `Terraform`; `Manual` only on the hand-made resources under "Cost alerting" below | Caller |
| `Repository` | `LiraSpaces-Infra` | Caller |
| `TerraformRoot` | the folder that deployed it: `liraspaces-dev`, `lira-state-bootstrap`, or the module folder while testing | Caller |
| `Module` | the module folder name, e.g. `key-vault` | The module itself (`locals`) |
| `ModuleAuthor` | the author's first name or GitHub username (never an email) | The module itself (`locals`) |
| `CreatedDate` | `YYYY-MM-DD`, from `timestamp()`, then ignored on later changes | The module itself |
| `DataClassification` (optional) | `Confidential` on Storage, Key Vault, PostgreSQL; `Internal` elsewhere | Caller, where it applies |

Inside a module: `tags = merge(var.tags, local.module_tags, { CreatedDate = formatdate("YYYY-MM-DD", timestamp()) })`, where `local.module_tags = { Module = "key-vault", ModuleAuthor = "<name>" }`. A Key Vault secret accepts at most 15 tags, so a module that writes a secret leaves `DataClassification` off the secret. The repository is public, so tag values hold names (initial first, e.g. `Y Varun Tej`) or usernames, never emails. Each calling root (`lira-state-bootstrap`, `liraspaces-foundation`, `liraspaces-dev`) sets the caller tags in its tfvars and passes them to every module; a module test sets generic values (`CC-Module-Test`).

### Cost alerting, created by hand (6 Dec 2026)

The subscription's cost alerting is made by hand in the portal, outside every Terraform root: resource group `rg-lira-sub-cost-cin` and, in it, action group `ag-lira-sub-cost-cin`. `sub` stands where the environment normally goes and comes before the role `cost`; this order is accepted for these names and the budget below only. Recipients are individual email addresses, kept only in Azure. The subscription budget `budget-lira-sub-cost-cin` (monthly, whole subscription) alerts the action group at 50%, 80% and 100% of actual cost and 80% and 100% of forecast cost; its amount is kept only in Azure. The owner is a direct recipient on the budget and not in the action group, so no alert arrives twice. A budget only warns; it stops nothing.

The resource group and action group carry `Application`, `Owner`, `BusinessContact`, `SupportContact` and `Repository` as above, and: `Environment` = `shared`, `CostCenter` and `CostCenterEnvironment` = `CC-CostManagement`, `Purpose` = `Cost alerting - Subscription-Resources`, `Criticality` = `medium`, `ManagedBy` = `Manual`, `DataClassification` = `Internal`, `CreatedDate` = the day created. They have no `TerraformRoot`, `Module` or `ModuleAuthor`. A budget takes no tags.

---

## 4. Remote state

**Decided (1 Dec 2026):** one subscription (the owner's). Friends are guests, all in one Entra ID security group, `Team.App.LiraSpaces.DevOps` (decided 6 Dec 2026; there is no second tester group). The owner creates it and grants it, **on the subscription** (decided 6 Dec 2026, replacing the earlier resource-group scope), the access testing needs: Contributor, Role Based Access Control Administrator (for modules that assign roles, such as `identity`, `key-vault` and `container-registry`) and any other role a module README lists. They test their module in `rg-lira-dev-cin` with local state, then destroy. Because the access is subscription-wide, "test only in `rg-lira-dev-cin`" and "never create resource groups, VNets or subnets" (rule 24) are working agreements that Azure does not enforce. The state and cost resources are the ones to protect: the state group keeps its delete lock (`resource_group_lock_enabled`, off while testing), and no friend changes `rg-lira-tfstate-shared-cin`, `rg-lira-sub-cost-cin` or the budget. A budget alert guards the subscription.

**The principle:** modules have no state; root configurations do. A state file belongs to **one root configuration in one environment**.

| Root | Who | Backend | Container / key |
|---|---|---|---|
| A module run on its own | Each author | **Local** (git-ignored) | none |
| `lira-state-bootstrap` | Owner, once | Local first, then `terraform init -migrate-state` into the account it created | `tfstate-bootstrap` / `bootstrap.tfstate` |
| `liraspaces-foundation` | Owner, then the pipeline | Remote | `tfstate-<env>` / `foundation.tfstate` |
| `liraspaces-dev`, `-prod` | Owner, then the pipeline | Remote | `tfstate-<env>` / `liraspaces.tfstate` |

```
saliratfstatesharedcin  (rg-lira-tfstate-shared-cin)
├── tfstate-bootstrap/   bootstrap.tfstate
├── tfstate-dev/         foundation.tfstate   liraspaces.tfstate
└── tfstate-prod/        foundation.tfstate   liraspaces.tfstate
```

**A container per environment** so access is granted per environment: the dev pipeline identity gets `Storage Blob Data Contributor` on `tfstate-dev` only and can never touch prod state.

**Backend settings:** each environment folder's `backend.tf` holds every value, its own container included, so `terraform init` needs no arguments there. `liraspaces-foundation/backend.tf` leaves out `container_name`, which is given at init: `terraform init -reconfigure -backend-config="container_name=tfstate-prod"`, then `plan -var-file=env/prod.tfvars`. A `terraform_data` marker in `main.tf` remembers the environment the state was first created for and a postcondition compares it with `var.environment` on every plan and apply, so dev tfvars against the prod state (or the reverse) fails with an error before any change (changed 8 Dec 2026; the earlier `check` block compared two values built from the same variable and could never fail). Only `init` takes backend settings; `plan`, `apply` and `destroy` use what `init` saved. In Azure DevOps each job starts clean and runs its own `init` (section 5).

**State storage account** (made by `lira-state-bootstrap`):

- Standard LRS for now (a variable), containers `tfstate-bootstrap`, `tfstate-dev`, `tfstate-prod`, private access.
- Blob versioning on, soft delete 30 days, container soft delete on: a damaged state can be restored.
- **Entra ID authentication, not access keys:** `use_azuread_auth = true` in the backend and shared key access switched off on the account.
- **Public endpoint, restricted:** laptops and pipeline agents must reach it, so it is not made private. The firewall defaults to Deny and allows the owner's IP (given as `TF_VAR_allowed_ip_addresses`, never committed), and later the agent subnet through a `Microsoft.Storage` service endpoint (no private DNS needed).
- Locking: the azurerm backend locks state with a blob lease. Nothing else is needed.
- A `CanNotDelete` lock on `rg-lira-tfstate-shared-cin`, switched by `resource_group_lock_enabled` in the bootstrap tfvars. It is `false` while testing (a lock blocks `destroy`, including the resources inside the group); set it to `true` when needed, and back to `false` and apply before any destroy. Never lock an environment's resource group. Other roots can set the same variable in their tfvars.
- The state can hold secrets (section 7), so access to this account is access to secrets. Keep the list of people short.

**Going private later:** the agent VM for each environment goes in that environment's VNet (`snet-lira-agents-dev-cin`), made by `liraspaces-foundation`, so it exists before any private resource. One agent per environment, because one VNet cannot link two private DNS zones of the same name (dev's and prod's `privatelink.vaultcore.azure.net`). Address ranges never overlap, so peering stays possible: hub 10.0.0.0/16, dev 10.10.0.0/16, prod 10.30.0.0/16.

---

## 5. Workflow, in four phases

1. **Local module work.** The tester creates a branch, takes the module, changes what needs changing, and runs `terraform init` (local state) inside the module folder. They run the checks (section 8), then `plan` and `apply` with `env/terraform.tfvars` in `rg-lira-dev-cin`, check the result, then `destroy`.
2. **Pull request.** The author raises the PR with the module, its README and its tfvars; the checks run on it.
3. **Before merging to `main`.** The owner (or a reviewer) checks out the PR and runs the **Liraspaces root** against the integration environment's remote backend, with all merged modules plus this one. The PR merges only when that plan is clean and the apply succeeds.
4. **Azure DevOps pipelines** (after the modules are stable). Details below.

### Where code, pipelines and secrets live

**Decided (30 Nov 2026):** the Terraform code stays in **GitHub**. Pipelines run in **Azure DevOps**. We do not need Azure Repos. Azure DevOps runs YAML pipelines straight from a GitHub repository, so the pipeline YAML (`pipelines/`) stays in GitHub next to the code it deploys.

| Thing | Where | How |
|---|---|---|
| Terraform code and pipeline YAML | GitHub `LiraSpaces-Infra` | PR review and branch rules (section 6) |
| Link from Azure DevOps to GitHub | Azure DevOps **GitHub service connection** (the Azure Pipelines GitHub app) | Triggers a pipeline on PRs and on merges to `main` |
| Azure sign-in for the pipeline | Azure DevOps **Azure Resource Manager service connection** with **workload identity federation** | No client secret exists to store or rotate. One connection per environment, each limited to its own resource group or subscription |
| Values that must stay secret (Google client secret, mail connection string, and the like) | **Azure Key Vault**, shown to the pipeline through an Azure DevOps **variable group linked to that Key Vault** (Pipelines, Library) | The pipeline maps a secret to `TF_VAR_<name>` in the step's `env`. The variable is `sensitive = true`. Azure DevOps masks it in logs |
| Values that are not secret (names, SKUs, regions) | The environment's `.tfvars` in GitHub | Reviewed like code |
| Approvals | Azure DevOps **Environments** (`dev`, `prod`) with approvals and checks | Nobody applies to prod without a second person |

Prefer secrets that never pass through the pipeline at all. If Terraform creates a password in Key Vault and the app reads it with its identity (section 7), the pipeline never handles the value. The variable group is only for values that come from outside Azure, such as the Google OAuth secret.

> **Decide:** the PR checks in section 8 need no Azure access. You can run them with GitHub Actions now (free, shows on the PR) and keep Azure DevOps for plan and apply, or wait and run everything in Azure DevOps.

---

## 6. Branches, reviews and branch rules

**Branches:** `main` is always deployable. Short-lived branches: `feat/<service>-<what>`, `fix/<service>-<what>`, `docs/<what>`. **One module per PR** (except the owner's starting code, rule 23). Merge commits only (decided 5 Dec 2026): every commit of a PR stays on `main`, so each commit message, and the PR title, is in Conventional Commits form (`feat(key-vault): RBAC access and private endpoint`).

**Ruleset on `main`** (Settings, Rules, Rulesets, target the default branch):

| Rule | Setting |
|---|---|
| Restrict deletions | On |
| Block force pushes | On |
| Require linear history | Off, because it blocks merge commits (only "Allow merge commits" is ticked under Settings, General) |
| Require a pull request before merging | On: allowed merge method Merge only; 1 approval; dismiss stale approvals on new commits; require approval of the most recent push; require review from Code Owners; require conversation resolution |
| Require status checks to pass | `fmt`, `validate`, `tflint`, `trivy`, `checkov`, `terraform-docs`, `terraform test`; require branches to be up to date |
| Require signed commits | Recommended (SSH signing is the easiest) |
| Bypass list | Owner only, for emergencies. Every bypass is visible in the ruleset insights |

**CODEOWNERS (decided 6 Dec 2026):** `.github/CODEOWNERS` has one line, `* @VarunTej06`. The owner is the only code owner, so only the owner's approval counts: with "Require review from Code Owners" on, an approval from a friend does not unlock the merge. Friends are not listed per module. Friends may still comment and review; the owner reviews every PR (section 10).

**When the owner authors a PR:** GitHub does not let you approve your own PR, and no friend's approval counts, so the owner merges it with the ruleset's bypass (merge commit). The bypass is the owner's normal route for the owner's own PRs. Every bypass is visible in the ruleset insights.

**Ruleset 2, `protect-work-branches` (created 6 Dec 2026):** targets `feat/*`, `fix/*` and `docs/*`. Rules: restrict deletions and block force pushes; nothing else (no required PR, so friends can push normally). Bypass: repository admin (the owner), always allow. Friends can create and push to these branches and open PRs, but cannot delete or force-push them. Two friends may share a branch with normal pushes (`git pull --rebase` first). A friend does not push to another friend's branch unless they agreed to share it. Only the owner deletes merged branches, by hand.

**Branch names (decided 6 Dec 2026):** every branch is `feat/<module>-<what>`, `fix/<module>-<what>` or `docs/<what>`, and nothing else. Ruleset 3, `restrict-other-branches`, enforces it (created 6 Dec 2026): it targets all branches except `main`, `feat/*`, `fix/*` and `docs/*` and has one rule, restrict creations, with the owner as bypass.

Also switch on: Dependabot alerts and version updates for the `terraform` ecosystem, secret scanning with push protection. Head branches are **not** deleted automatically; they are deleted by hand after merge (decided 5 Dec 2026).

---

## 7. Secrets: never in code, logs or plan output

1. **No secret in any `.tf` or `.tfvars` file in git.** `.gitignore` holds `.terraform/`, `*.tfstate`, `*.tfstate.*`, `*.tfplan`, `crash.log`, `crash.*.log`, the `override.tf*` files, `.terraform.tfstate.lock.info`, `.env`, `.terraformrc` and `terraform.rc`. `*.tfvars` and `.terraform.lock.hcl` are **committed**: tfvars hold names and ids only, so anything secret or personal (a password, the owner's IP for a firewall) is passed as `TF_VAR_...`.
2. **Generate secrets inside Azure, not on a laptop.** Terraform creates a random value and stores it in Key Vault. Apps read it with their managed identity: a Container App secret with `key_vault_secret_id` and `identity`. Nobody types a password.
3. **Prefer values that never reach state.** Use ephemeral resources and write-only arguments (Terraform 1.11 and later) wherever the azurerm and random providers support them for that resource, for example a Key Vault secret's write-only value and the PostgreSQL admin password. **Check each one in the provider documentation before relying on it.** Where they are not supported, the value is in state, which is why section 4 protects the state account.
4. **Better still, no secret at all:** managed identity for registry pulls (`AcrPull`), Blob access (`Storage Blob Data Contributor`) and Key Vault (`Key Vault Secrets User`). Microsoft Entra authentication on PostgreSQL where the app supports it. That removes today's registry admin password and storage key.
5. **`sensitive = true`** on every variable and output that carries a secret. Plans and applies then print `(sensitive value)`.
6. **Logs:** never set `TF_LOG` in a pipeline. Debug locally only, and delete the log afterwards. The pipeline masks every secret variable.
7. **Plan files contain secrets in plain text.** A `.tfplan` artifact is kept only inside the pipeline run, never attached to a PR or a chat, and deleted after apply.
8. **Scanners:** `gitleaks` or `trufflehog` in pre-commit and in CI, plus GitHub secret scanning with push protection.

---

## 8. Checks every change passes

The check you couldn't remember, the one that tidies spacing and layout, is **`terraform fmt`**.

| Check | Command | Catches |
|---|---|---|
| Format | `terraform fmt -check -recursive` (`fmt -recursive` to fix) | Spacing, alignment, layout |
| Validate | `terraform init -backend=false && terraform validate` | Syntax, wrong types, missing arguments |
| Lint | `tflint --recursive` with the `azurerm` ruleset | Invalid SKUs and regions, unused variables, naming, deprecated syntax |
| Security | `trivy config .` (tfsec is now part of Trivy) and `checkov -d .` | Public access, missing TLS or encryption, open firewall rules |
| Tests | `terraform test` (mock providers for fast unit tests; a real apply in `rg-lira-dev-cin` for integration) | The module does what its README says |
| Docs | `terraform-docs markdown table --output-file README.md .` | README out of date with the inputs and outputs |
| Secrets | `gitleaks detect` | A key or password committed by mistake |
| Lock file | `terraform providers lock -platform=windows_amd64 -platform=linux_amd64 -platform=darwin_arm64` | Different provider builds on different machines |
| Plan review | `terraform plan -out=x.tfplan` and read it | Unexpected replace or destroy |
| Drift | `terraform plan -detailed-exitcode` on a schedule (pipeline phase) | Changes made in the portal |
| Cost (optional) | `infracost breakdown` | A SKU that costs more than expected |

All except plan and drift run in **pre-commit** (`pre-commit-terraform` hooks), so mistakes are caught before a push, and again in CI as required checks. Install the tools at exact versions listed in the repo README.

---

## 9. Documentation by each author

**Team documents (decided 6 Dec 2026):** Word documents for the team (for example the GitHub guide and the Azure access and cost alerting guide) live in the shared LiraSpaces folder on Google Drive, not in this repository. Word files are binary, they would grow the repository for ever, and the repository is public. Access to the Drive folder is by invitation to each tester's address; the folder link is not written in the repository. Testers also write the sign-in guide for the Azure portal there.

Each author writes plain notes in `docs/<service>.md` while they work. Enterprise polish is not needed at that stage. The notes cover: what was built and why each setting was chosen, inputs and outputs, anything Azure refused (quota, region, SKU) and the workaround, how to test, what it costs, and open questions. They then use the prompt below with an AI assistant to turn the notes into a low-level design, and review the result themselves before committing it as `docs/<service>-LLD.md`.

```text
You are a senior Azure cloud architect writing a low-level design (LLD) for one Terraform module.
Input: my working notes, the module's variables.tf, outputs.tf and main.tf, and its terraform-docs README (pasted below).
Write the LLD in Markdown with these sections:
1. Purpose and scope. 2. Azure resources created (type, name pattern, SKU, region) as a table.
3. Inputs and outputs (from the code; do not invent any). 4. Security: network exposure, identity and RBAC, encryption, secrets handling, which values are sensitive.
5. Dependencies on other modules and what this module expects of them. 6. Environment differences (dev, prod).
7. Operations: how to deploy, test, upgrade, roll back and destroy; monitoring and alerts. 8. Cost drivers. 9. Risks and open questions.
Rules: use only facts from my input; where something is missing, write "TBD: <question>" instead of guessing.
No secrets, keys or real subscription ids in the output. Plain, short sentences.
```

---

## 10. Work split

The task list is the Liraspaces TF space in Lira (LTF tickets, each with its owner), mirrored in the team sheet. Section 1 maps each service to its module and ticket. Repository setup and policies are LTF-2 to LTF-6, LTF-22 and LTF-23.

**Decided (5 Dec 2026):** the owner provides starting code for every module (`ModuleAuthor` stays the owner's name). Friends test each module by deploying it and fix what needs fixing, one module per PR. Starting code is only checked with `fmt`, `validate` and, where possible, `plan`.

**Decided (5 Dec 2026), testing and review:** the owner applies `lira-state-bootstrap` (and the foundation, which friends may not create) and tests at most a few other modules. Friends test and fix all the rest. The owner reviews every friend's PR, with an AI assistant, against section 0, the module standard and this document. Each departure from the design or the agreed practices is listed, and the owner decides: the author fixes it, or the design changes (this file first, rule 26).

**Decided (15 Dec 2026), the first dev deploy (branch `fix/dev-deploy-wiring`):**
- **Public web tier, no Front Door yet (option A).** In dev the Container Apps environment is external (`public_network_access_enabled = true` on the `container-apps` module call): only `ca-lira-web` is public, on its default `*.azurecontainerapps.io` HTTPS address. `ca-lira-api` keeps internal ingress and is reached only by the web app, by its app name (`API_UPSTREAM`). This is an agreed exception to the 9 Dec "everything private" rule for the web tier only; everything else (Key Vault, registry, PostgreSQL, storage) stays private. Front Door (with its WAF) comes later and then replaces the default address; the environment returns to internal when Front Door can reach it (Front Door Premium with Private Link, or Application Gateway). An external environment needs no private DNS zone for its default domain. Prod does not use this exception. Changing an environment between internal and external replaces it (and its apps), so decide before the first apply of prod.
- **The API reads only what `api/src/config.ts` (Lira repo) defines:** `DATABASE_URL`, `ALLOWED_ORIGINS` (the web app's public origin), `PORT`, `COOKIE_SECURE`, `TRUST_PROXY_HOPS` and the optional ones. `DATABASE_URL` comes from the Key Vault secret `database-url` (role `lira_app`, database `lira`), written from the deployment VM after the migration, never generated by Terraform and never in state; the container app takes it as a Key Vault reference built from the vault address. Both images listen on 8080 and are named `liraspaces-web` and `liraspaces-api`.
- **The attachment malware-scan pipeline is out of the first deploy; switched on in dev on 15 Dec 2026, see the decision below** (variable `create_scan_pipeline`, default false in the module call, true in the dev tfvars: Event Grid, Defender for Storage, the Function and its storage, their roles and alerts). The API signs attachment links with a storage key, but our accounts are private with shared keys off, and browsers cannot reach private storage: that needs an app change and a design decision (stage 5). The modules stay coded. The attachments storage account stays.
- **The deployment VM** installs Docker, Node 22 and the Azure CLI at first boot (cloud-init, no secrets). Its identity has AcrPush and Key Vault Secrets Officer. It builds and pushes the images, runs the database migration and writes `database-url`.
- **The deployment VM is off in dev for now (decided 15 Dec 2026).** Variable `create_deployment_vm` (default false) gates the `virtual_machine` call and its two role assignments (`count`); switch it on when pipelines need the VM. The owner builds, pushes and migrates from the laptop until then.
- **Dev PostgreSQL is General Purpose D2ds_v4, stopped when idle (decided 15 Dec 2026).** The planned Burstable B1ms is refused (`SkuNotAvailable`) in Central India and Southeast Asia on the owner's subscription, even after the upgrade to pay-as-you-go (the Burstable family shows as End of Life on the quota page; the cause is not confirmed by Microsoft). `psql-lira-dev-cin` uses `GP_Standard_D2ds_v4` (about Rs 23 an hour while running). The owner stops the server when dev is not in use: a stopped server has no compute charge (storage and backup still bill), and Azure restarts it by itself after 7 days, so it must be stopped again. A support request about B1ms is open; if Microsoft lifts it, go back to `B_Standard_B1ms`. The deployment VM size is `Standard_B2s_v2` because `Standard_B2s` is no longer offered in Central India.
- **Dev registry is Standard and public (decided 15 Dec 2026, cost).** `acrliradevcin` uses the Standard SKU with public access on, no IP rules and no private endpoint or `privatelink.azurecr.io` zone (about Rs 3,600 a month saved). Access is by Entra login and role only: the apps pull with their managed identity (AcrPull), the owner pushes with AcrPush (Owner covers it). Prod keeps Premium, private, with no public access (rule 27); changing Standard to Premium later is an in-place change. This is a dev-only exception to the private-networking rule, like the public web tier.
- **Registry IP allowlist.** The `container-registry` module takes an optional `allowed_ip_addresses` (Premium only; default none). Public access plus the list can sit beside the private endpoint, so the owner and testers can push from an allowed IP. IP rules are ignored after creation (`ignore_changes`), so addresses added by hand in the portal are not reverted; in prod the list stays empty.
- **Custom domain `dev.liraspaces.com` and logs (decided 15 Dec 2026).** The web app gets the owner's domain (variable `enable_web_custom_domain`, default false; name in `web_custom_domain`). Terraform adds the host name to the app (`azurerm_container_app_custom_domain`, no certificate, binding fields ignored). Azure issues a managed certificate only for a host name already on the app, and the provider cannot add the name and bind the certificate in one apply without a dependency loop (found on the first real run, 15 Dec 2026), so the certificate and its SNI binding are made once by `az containerapp hostname bind` (Azure creates and renews the managed certificate; it is not in Terraform state). It is a third step after the apps exist, because Azure checks two DNS records first: a CNAME to the web app's default address and a TXT record `asuid.<name>` holding the environment's verification id (both are outputs). DNS for `liraspaces.com` is at the owner's hosting provider. When the domain is on, `ALLOWED_ORIGINS` becomes `https://<domain>`. The Container Apps environment's console and system logs go to Log Analytics through a diagnostic setting (the `cae` target of `monitor-diagnostics`). The remote backend is the only state for dev: the owner's laptop never keeps local state for it (a temporary local backend was used for plan-only checks and removed).
- **Laptop deploy first, VM later (decided 15 Dec 2026).** The images are built and pushed from the owner's laptop, and the database migration runs from the laptop too. For that, while `bootstrap_public_access` is true, PostgreSQL also accepts the `allowed_ip_addresses` (firewall rules, one per IP; the private endpoint stays). Setting the flag back to false closes it again. The deployment VM stays in the code for pipelines later and is not needed for the first deploy.
- **`TRUST_PROXY_HOPS` is 3 in dev (decided 15 Dec 2026, from the first smoke test).** With the default of 1 the API saw every user as the Container Apps internal address (the platform edge, then nginx in the web app, then the platform edge in front of the API), so all rate limits shared one bucket. The chain has three trusted hops, set as `TRUST_PROXY_HOPS = "3"` in `api_env`. A forged `X-Forwarded-For` was already ignored. Re-check after any change to the path (for example Front Door adds a hop).
- **Google sign-in in dev (decided 15 Dec 2026, branch `feat/dev-google-signin`).** The Lira API turns Google on only when `GOOGLE_CLIENT_ID`, `GOOGLE_CLIENT_SECRET`, `GOOGLE_REDIRECT_URI` and `TOKEN_ENCRYPTION_KEY` are all set (`api/src/config.ts`). The client id (not a secret) is the variable `google_client_id`, set in `env/terraform.tfvars`; `GOOGLE_REDIRECT_URI` is `<web origin>/api/google/callback`, derived from the same local as `ALLOWED_ORIGINS`. The client secret and the token key are container app secrets read from the Key Vault secrets `google-client-secret` and `token-encryption-key` (created by hand, versionless ids built from the vault URI, read by `id-lira-api-dev-cin`; Terraform never reads or stores the values). `TOKEN_ENCRYPTION_KEY` must be 32 bytes in base64 (the API checks it only when first used). The sign-in callback is not `GOOGLE_REDIRECT_URI`: the API builds it as `<first ALLOWED_ORIGINS entry>/api/auth/google/callback`, so the Google OAuth client must list both URLs (`/api/auth/google/callback` and `/api/google/callback`).
- **Attachments and the malware-scan pipeline in dev (decided 15 Dec 2026, branch `feat/dev-google-signin`).** Browsers upload to and download from the attachments account straight, with short-lived user-delegation links the API signs with its managed identity (no `STORAGE_KEY`; the role Storage Blob Data Contributor includes `generateUserDelegationKey`, checked in the live role definition). So `saliraattachdevcin` accepts public traffic in dev: `public_network_access = Enabled` and a firewall default action of `Allow` (new `storage-account` variable `network_default_action`, default `Deny`, so other callers are unchanged). Shared keys stay off, TLS 1.2, no anonymous blobs, the private endpoint stays; every request needs an Entra token or a link. The `storage-account` module ignores changes to the firewall's `private_link_access` rules, because Defender for Storage adds its data-scanner rule by itself (found on the first plan after apply 1; removing it would stop the scanning). CORS allows only the web origin, methods GET, HEAD and PUT and the headers `content-type` and `x-ms-*` (new variables `cors_allowed_methods` and `cors_allowed_headers`; defaults unchanged). The API gets `STORAGE_ACCOUNT`, `STORAGE_CONTAINER`, `AZURE_CLIENT_ID` and, with the scan pipeline on, `SCAN_ENTRA_TENANT_ID`, `SCAN_FUNCTION_PRINCIPAL_ID`, `SCAN_API_AUDIENCE` (all three together); the web app gets `STORAGE_ORIGIN`. `create_scan_pipeline` is true in dev with a 1 GB a month Defender cap; `defender_storage_enabled` (default true) switches the Defender plan off without removing the rest. The scan Function is public in dev (`public_network_access_enabled = true`, owner's decision; it has no HTTP functions, deploys need an Entra login, and it keeps VNet integration to reach its private storage). In prod every one of these stays private (private endpoints only, firewall `Deny`, Function private).
- **Dev database stop and start schedule (decided 17 Dec 2026, branch `feat/automation-account-db-schedule`).** The first cost check of dev (17 Dec) showed the database as by far the largest cost: `GP_Standard_D2ds_v4` bills about Rs 23 an hour (about Rs 550 a day) while it runs, and PostgreSQL Flexible Server has no autoscale and no scale to zero. Stopping is the only way to stop the compute charge (storage still bills), and Azure restarts a server stopped by hand after 7 days. A new root-only module `automation-account` (17 Dec 2026) creates an Automation account `aa-lira-ops-dev-cin` (SKU `Basic`, the only paid SKU, so an agreed exception to rule 27, to be confirmed in review; system-assigned identity; local authentication off; public network access off), runbooks, schedules, job schedules and role assignments, all passed in as maps. The dev root passes one PowerShell 7.2 runbook (`liraspaces-dev/runbooks/set-postgresql-state.ps1`, which calls the management REST API with `Invoke-AzRestMethod`, so it needs no extra PowerShell module and only starts a Stopped server or stops a Ready one) and one schedule in IST: stop at 21:00 every day (the daily stop also catches the 7-day automatic restart). **Changed 28 Dec 2026 (owner): there is no morning start schedule; the owner starts the server by hand when needed** (the runbook still supports `Start` and the role still allows it, for a manual run). The stop time and days are variables of the dev root. The account's identity gets a custom role limited to read, start and stop on the one server (`role-lira-psqlstartstop-dev-cin`, defined at the resource group, assigned at the server), not Contributor. The variable `create_db_schedule` (default false, true in the dev tfvars) switches it. It costs about nothing (the free 500 minutes cover about 3 minutes a run, once a day). Prod keeps its database always on and does not call it. A stopped server refuses changes: start it by hand before `terraform apply` on the dev root; the next 21:00 stop turns it off again.
- **Dev keeps only the database private endpoint (decided 17 Dec 2026, cost; branch `feat/automation-account-db-schedule`).** Each private endpoint bills about Rs 600 a month for as long as it exists, running or not, and dev had five. In dev only, the endpoints for Key Vault (`kv`), the attachments account (`attblob`) and the Function storage account (`funcblob`, `funcqueue`) are removed (about Rs 2,400 a month saved, with the three privatelink zones they used); `pep-lira-psql-dev-cin` and `privatelink.postgres.database.azure.com` stay. This is an agreed exception to rule 27 for dev, like the public registry. What stays in force: Entra authentication and RBAC only (Key Vault `rbac_authorization_enabled`, storage shared keys off), TLS 1.2, no anonymous blobs, soft delete. What changes: Key Vault and the Function storage account take traffic from any address (public access Enabled, firewall default action Allow), as the attachments account already does, so a leaked token or an over-wide role is no longer stopped by the network. The attachments account was already public (browsers upload with signed links), so its endpoint added cost and no protection. The `key-vault` module gets a variable `network_default_action` (default `Deny`; the dev root passes `Allow` only while `kv` is not in the set). The dev root has a variable `private_endpoint_keys` (default all five, the secure choice; the dev tfvars list `psql` only), and the private DNS zones follow the endpoints in use. **Prod keeps every endpoint and every account closed** (rule 27 and 'prod all private'); the variable's default is that. To restore one in dev, add its key (`kv`, `attblob`, `funcblob`, `funcqueue`) to the set and apply.
- **Module call order of meta-arguments:** `count` or `for_each` (when used) comes first, then `depends_on`, then `source`; without them `depends_on` stays the first attribute.

- **Prod first deploy: public for now, except the database (decided 30 Dec 2026).** Prod runs on Container Apps, as dev does; AKS is not used for Lira Spaces. For this first step everything in prod takes public traffic with Entra authentication, as dev does: external Container Apps environment (only the web app has external ingress), Standard public registry, Key Vault and both storage accounts with the firewall open, public Event Grid topic and Function. Only PostgreSQL stays private (`private_endpoint_keys = ["psql"]`). Every service uses the same SKUs as dev. The prod database is kept stopped: started by hand when needed, and `aa-lira-ops-prod-cin` stops it at 18:00 IST every day. Key Vault purge protection stays on in prod. This suspends rule 27 for prod until private networking and Front Door are added (a later decision). Prod is served at `liraspaces.com` and `www.liraspaces.com` (`www` redirects to the apex, done in the web image, so sign-in has one address) with Google sign-in on (added the same day; the certificate is bound with `az`, as in dev).

Order: `lira-state-bootstrap`, then `liraspaces-foundation` for dev. After that friends test the modules in parallel in `rg-lira-dev-cin`. Then `liraspaces-dev` wires in each module that has passed its test, followed by prod and the Azure DevOps pipelines. Database migrations run as a pipeline step after apply: Terraform does not run SQL.

---

## 11. Open decisions

1. PR checks in GitHub Actions now, or wait for Azure DevOps (section 5).
2. Separate prod by subscription or only by resource group (ADR-0006 leaves this open). Environments are dev and prod (section 2).
3. Subnets for the two new modules (7 Dec 2026): Azure Firewall needs `AzureFirewallSubnet` (fixed name, at least /26; the management subnet is only for forced tunnelling); Application Gateway needs its own subnet (proposed `snet-lira-agw-<env>-cin`). `liraspaces-foundation` now creates them (8 Dec 2026; `AzureFirewallSubnet` is a separate resource, the others come from the `subnets` map, the agw subnet NSG allows GatewayManager and Internet 80/443); the modules only take the subnet ids as variables. The container, web app, function, logic app and AKS modules need these subnets for a private deployment (rule 27, 8 Dec 2026; their module tests can run public without them, test only): `snet-lira-aci-<env>-cin` (delegated to `Microsoft.ContainerInstance/containerGroups`), `snet-lira-app-<env>-cin` (delegated to `Microsoft.Web/serverFarms`, shared by App Service, Function App and Logic App) and `snet-lira-aks-<env>-cin` (AKS nodes) and `snet-lira-func-<env>-cin` (delegated to `Microsoft.App/environments`, for the Flex Consumption function app). Their tests need the subnets first, and a machine inside the VNet to reach the apps and the AKS API (the agents subnet).
Decided since: the repository is public on GitHub Free (section 2); Terraform v1.16.7 and azurerm 5.15.0, pinned exactly (confirmed on the registry before the first module). Who owns which task is in the Liraspaces TF space in Lira (LTF tickets).
