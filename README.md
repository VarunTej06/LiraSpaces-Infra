# LiraSpaces-Infra

Terraform for Liraspaces on Azure, in Central India (`centralindia`, short `cin`). Every Azure resource Liraspaces uses is created here and nowhere else. The repository is public.

The reasoning behind every choice is in [DESIGN.md](DESIGN.md). To write a module, read [CONTRIBUTING.md](CONTRIBUTING.md). AI assistants follow [AGENTS.md](AGENTS.md). Current progress is in [docs/STATUS.md](docs/STATUS.md).

**Versions (pinned exactly):** Terraform CLI 1.16.7, azurerm provider 5.15.0, random provider 3.9.1 (only where a module needs it).

## Folder structure

```
LiraSpaces-Infra/
├── README.md  CONTRIBUTING.md  AGENTS.md  CLAUDE.md  DESIGN.md  .gitignore
├── docs/                                # STATUS.md, session-log.md, module-readme-template.md
├── infra-modules/                       # one folder per service; no data blocks; each runs on its own
│   └── <module>/  main.tf providers.tf variables.tf outputs.tf locals.tf README.md  env/terraform.tfvars
├── lira-state-bootstrap/                # run once: the state resource group, account and containers
├── liraspaces-foundation/               # one code set; env/dev.tfvars, prod.tfvars
├── liraspaces-dev/                      # dev: reads the foundation, calls the modules (today: attachments storage)
├── liraspaces-prod/                     # (to come) same files, its own code and state
```

## The three layers

1. **Bootstrap** (`lira-state-bootstrap`): run once by the owner. Creates `rg-lira-tfstate-shared-cin` and the state account `saliratfstatesharedcin` with containers `tfstate-bootstrap`, `tfstate-dev`, `tfstate-prod`.
2. **Foundation** (`liraspaces-foundation`): per environment, the resource group, the VNet and the subnets. One set of code; the environment is chosen by the `-var-file` and the backend container.
3. **Environments** (`liraspaces-dev` now; `-prod` to come): separate folders that read the foundation with data blocks and call the service modules. Each has its own state.

Modules sit beside these layers: they hold no state and no data blocks, and each module that still has a provider block can be run on its own for testing (the root-only modules named under "Run a module on its own" cannot).

## Naming convention

`<type>-lira-[<role>]-<env>-<region>`. Hyphens wherever Azure allows them; storage accounts and registries join the parts with nothing between. No author name in a name.

| Resource | Type | Dev example |
|---|---|---|
| Resource group | `rg` | `rg-lira-dev-cin`; state: `rg-lira-tfstate-shared-cin` |
| Virtual network | `vnet` | `vnet-lira-dev-cin` |
| Subnet | `snet` | `snet-lira-pe-dev-cin`, `snet-lira-cae-dev-cin`, `snet-lira-vm-dev-cin`, `snet-lira-agents-dev-cin`, `snet-lira-agw-dev-cin`, `snet-lira-aci-dev-cin`, `snet-lira-app-dev-cin`, `snet-lira-func-dev-cin`, `snet-lira-aks-dev-cin` (and `AzureFirewallSubnet`, the fixed name) |
| Network security group | `nsg` | `nsg-lira-pe-dev-cin`, `nsg-lira-cae-dev-cin`, `nsg-lira-vm-dev-cin`, `nsg-lira-agents-dev-cin` |
| Storage account | `sa` | `saliraattachdevcin`; state: `saliratfstatesharedcin` |
| Blob container | (plain) | `attachments`; state: `tfstate-bootstrap`, `tfstate-dev`, `tfstate-prod` |
| Container registry | `acr` | `acrliradevcin` |
| Key Vault | `kv` | `kv-lira-dev-cin` |
| PostgreSQL Flexible Server | `psql` | `psql-lira-dev-cin` |
| Container Apps environment | `cae` | `cae-lira-dev-cin` |
| Container app | `ca` | `ca-lira-web-dev-cin`, `ca-lira-api-dev-cin` |
| Managed identity | `id` | `id-lira-api-dev-cin` |
| Log Analytics workspace | `log` | `log-lira-dev-cin` |
| Application Insights | `appi` | `appi-lira-dev-cin` |
| Diagnostic setting | `diag` | `diag-lira-kv-dev-cin` |
| Action group | `ag` | `ag-lira-dev-cin` |
| Alert | `alert` | `alert-lira-psqlcpu-dev-cin` |
| Automation account | `aa` | `aa-lira-ops-dev-cin` |
| Automation runbook, schedule | `rb`, `sch` | `rb-lira-dbstate-dev-cin`, `sch-lira-dbstart-dev-cin`, `sch-lira-dbstop-dev-cin` |
| Custom role definition | `role` | `role-lira-psqlstartstop-dev-cin` |
| Private endpoint | `pep` | `pep-lira-kv-dev-cin` |
| Private endpoint NIC | `nic` | `nic-lira-pepkv-dev-cin` |
| Private endpoint connection | `psc` | `psc-lira-kv-dev-cin` |
| Private endpoint DNS zone group | `pdzg` | `pdzg-lira-kv-dev-cin` |
| DNS zone VNet link | `vnetlink` | `vnetlink-lira-vault-dev-cin` |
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

Team Word documents are kept in the shared LiraSpaces Google Drive folder, not in this repository.

Cost alerting is made by hand, outside Terraform: `rg-lira-sub-cost-cin`, `ag-lira-sub-cost-cin` and `budget-lira-sub-cost-cin` (accepted name order and tag values in [DESIGN.md](DESIGN.md) section 3).

## Tags

Every resource carries these. A module rejects a call whose `var.tags` misses a caller key.

| Key | Value | Set by |
|---|---|---|
| `Application` | `Lira Spaces` | Caller |
| `Environment` | `dev`, `prod`, `shared` | Caller |
| `Owner` | first name of the person accountable | Caller |
| `CostCenter` | per calling root: `CC-Bootstrap` (`lira-state-bootstrap`), `CC-Foundation` (`liraspaces-foundation`, the same for dev and prod), `CC-Dev` (`liraspaces-dev`). One value per calling root, so every resource it creates shares it | Caller |
| `CostCenterEnvironment` | the cost centre split by environment: `CC-Foundation-Dev`, `CC-Foundation-Prod`; the same as `CostCenter` where a root has one environment | Caller |
| `Purpose` | what the calling root is for: `State management - Bootstrap-Resources`, `Lira Spaces Foundation-Resources`, `Lira Spaces Dev-Resources` | Caller |
| `BusinessContact` | one name, initial first: `Y Varun Tej` (never an email) | Caller |
| `SupportContact` | two names joined with `;`: `T Sumanth; K Naveen` (never emails) | Caller |
| `Criticality` | `high`, `medium` or `low`: `high` for bootstrap and foundation, `low` for dev | Caller |
| `ManagedBy` | `Terraform`; `Manual` on the hand-made cost alerting resources | Caller |
| `Repository` | `LiraSpaces-Infra` | Caller |
| `TerraformRoot` | the folder that deployed it (`liraspaces-dev`, `lira-state-bootstrap`, or the module folder while testing) | Caller |
| `Module` | the module folder name | The module (`locals`) |
| `ModuleAuthor` | the author's first name or GitHub username, never an email | The module (`locals`) |
| `CreatedDate` | `YYYY-MM-DD`, then ignored on later changes | The module |
| `DataClassification` (optional) | `Confidential` on Storage, Key Vault, PostgreSQL; `Internal` elsewhere | Caller |

## Access and team setup

Decisions are in [DESIGN.md](DESIGN.md) (sections 3, 4, 6 and 9); the steps for a tester are in [CONTRIBUTING.md](CONTRIBUTING.md).

**GitHub**
- The repository is public. Testers are invited as collaborators; an invitation lapses after about 7 days if it is not accepted.
- A ruleset on `main` restricts deletion, blocks force pushes and requires a pull request. `.github/CODEOWNERS` makes the owner the only code owner, so only the owner's approval counts. Status checks are off until CI exists.
- Only merge commits are allowed (no squash, no rebase). The owner deletes merged branches by hand.
- A second ruleset stops friends deleting or force-pushing `feat/*`, `fix/*` and `docs/*` branches. Branch names must start with `feat/`, `fix/` or `docs/` (DESIGN.md section 6).

**Azure**
- Testers are invited as **guests** to the owner's Microsoft Entra directory with the address they gave. A guest invitation does not expire. The tester accepts it from the email, signs in with that address and sets up MFA.
- All testers are in one security group, `Team.App.LiraSpaces.DevOps`. Roles go to the group, never to a person: Contributor on the subscription, a Reader role at billing level (to see the credit balance), and Role Based Access Control Administrator and Key Vault Secrets Officer where modules need them. Testers hold no Entra roles, so they cannot browse users or groups; that is intended.
- Sign in either at portal.azure.com and switch to the owner's directory (gear icon, Directories + subscriptions), or with the direct directory address the owner shares in the team group.
- Because access is subscription-wide, the limits (test only in `rg-lira-dev-cin`; never touch the state group, the cost group or the budget) are working agreements.

**Cost alerting** (made by hand, outside Terraform): the budget `budget-lira-sub-cost-cin` warns at 50%, 80% and 100% of actual and 80% and 100% of forecast cost. It emails the action group `ag-lira-sub-cost-cin`, which holds each tester's address. Each tester checks they received the "added to action group" and test emails (spam folder too) and tells the owner. A budget only warns; it stops nothing.

## Modules

| Module | Purpose | Author | Ticket | Status |
|---|---|---|---|---|
| `resource-group` | Resource group with optional lock | Varun Tej | LTF-8 | Applied (foundation, 8 Dec 2026) |
| `virtual-network` | VNet and subnets, with optional NSG association | Varun Tej | LTF-9 | Applied (foundation, 8 Dec 2026) |
| `network-security-group` | NSGs and their rules, one per subnet key | Varun Tej | to be assigned | Applied (foundation, 8 Dec 2026) |
| `storage-account` | Secure blob storage and containers | Varun Tej | LTF-10 | Applied (state and dev attachments and Function storage) |
| `private-dns-zone` | `privatelink.*` zones linked to VNets | Varun Tej | LTF-24 | Applied in dev (15 Dec 2026) |
| `private-endpoint` | Private endpoint with DNS zone group | Varun Tej | LTF-25 | Applied in dev (15 Dec 2026) |
| `key-vault` | Secrets | Varun Tej | LTF-11 | Applied in dev (15 Dec 2026) |
| `container-registry` | Web and API images | Varun Tej | LTF-12 | Applied in dev (15 Dec 2026) |
| `identity` | Managed identities and roles | Varun Tej | LTF-13 | Applied in dev (15 Dec 2026) |
| `virtual-machine` | Self-hosted deployment agent | Varun Tej | LTF-14 | Coded in the dev root, off by default (`create_deployment_vm`) |
| `postgresql-flexible` | PostgreSQL 16 | Varun Tej | LTF-15 | Applied in dev (15 Dec 2026) |
| `container-apps` | Environment and apps | Varun Tej | LTF-16 | Applied in dev (15 Dec 2026) |
| `log-analytics` | Log workspace | Varun Tej | LTF-18 | Applied in dev (15 Dec 2026) |
| `app-insights` | Application Insights | Varun Tej | LTF-19 | Applied in dev (15 Dec 2026) |
| `monitor-diagnostics` | Diagnostic settings | Varun Tej | LTF-20 | Applied in dev (15 Dec 2026) |
| `alerts` | Alerts and action group | Varun Tej | LTF-21 | Applied in dev (15 Dec 2026) |
| `communication-services` | Email for account confirmation and password reset | Varun Tej | to be assigned | Drafted, validated, not applied |
| `front-door` | One entry point for the site | Varun Tej | to be assigned | Drafted, validated, not applied |
| `waf-policy` | Web application firewall rules for Front Door | Varun Tej | to be assigned | Drafted, validated, not applied |
| `load-balancer` | TCP/UDP load balancing for VMs | Varun Tej | to be assigned | Drafted, validated, not applied |
| `azure-firewall` | Azure Firewall (Premium by default) with policy and rules | Varun Tej | to be assigned | Drafted, validated, not applied |
| `application-gateway` | Application Gateway WAF_v2 with its WAF policy | Varun Tej | to be assigned | Drafted, validated, not applied |
| `container-instances` | Container groups, private address by default | Varun Tej | to be assigned | Drafted, validated, not applied |
| `function-app` | Linux function app, private by default; plan by `sku_name`: Elastic Premium, Premium v3 or Flex Consumption (`FC1`) | Varun Tej | to be assigned | Applied in dev (15 Dec 2026), code deployed |
| `logic-app` | Logic App Standard on a Workflow Standard plan, private by default | Varun Tej | to be assigned | Drafted, validated, not applied |
| `app-service` | Linux web app on a Premium v3 plan, private by default | Varun Tej | to be assigned | Drafted, validated, not applied |
| `aks` | Kubernetes cluster (Standard tier, three zones), private API by default | Varun Tej | to be assigned | Drafted, validated, not applied |
| `defender-storage` | Defender for Storage malware scanning on one storage account | Varun Tej | to be assigned | Applied in dev (15 Dec 2026) |
| `event-grid` | Event Grid topic, scan-result queue and dead-letter | Varun Tej | to be assigned | Applied in dev (15 Dec 2026) |
| `automation-account` | Automation account with runbooks and schedules (stops and starts the dev database) | Varun Tej | to be assigned | Coded in the dev root (`create_db_schedule`), validated, not applied |

## Prerequisites

- An Azure account with access to the Liraspaces subscription, and a GitHub account invited to this repository. The owner adds testers to the group `Team.App.LiraSpaces.DevOps` and grants it the roles needed on the subscription, including Contributor and Role Based Access Control Administrator.
- Azure CLI and Terraform CLI **1.16.7** (see [CONTRIBUTING.md](CONTRIBUTING.md) for install steps).
- The check tools: tflint, trivy, checkov, terraform-docs, gitleaks, pre-commit. Install the current stable release; the owner records the tested versions here:

| Tool | Tested version |
|---|---|
| Terraform | 1.16.7 |
| azurerm | 5.15.0 |
| tflint, trivy, checkov, terraform-docs, gitleaks, pre-commit | not recorded yet |

- The subscription id is the variable `subscription_id`, set in every `env/*.tfvars` (an identifier, not a secret).
- azurerm 5 registers **no** Azure resource providers by itself. A new subscription needs each one registered once by the owner (`az provider register --namespace <name>`) before the first `apply` of that resource type: for example `Microsoft.Storage`, `Microsoft.Network`, `Microsoft.KeyVault`, `Microsoft.ContainerRegistry`, `Microsoft.DBforPostgreSQL`, `Microsoft.App` (Container Apps may also need `Microsoft.ContainerService`), `Microsoft.OperationalInsights`, `Microsoft.Insights`, `Microsoft.ManagedIdentity`, `Microsoft.Compute`, `Microsoft.Communication`, `Microsoft.Cdn`, `Microsoft.Automation` (the Automation account, added 17 Dec), and for the modules added on 7 Dec `Microsoft.Web` (App Service, Function App), `Microsoft.ContainerInstance`, `Microsoft.Logic` and `Microsoft.ContainerService` (AKS).

## Run a module on its own

A module with a provider block runs from its own folder with local state (git-ignored). These have no provider block and are used from a root only (decided 8 and 9 Dec 2026): `resource-group`, `virtual-network`, `network-security-group`, `storage-account` (8 Dec 2026), and `key-vault`, `container-registry`, `identity`, `postgresql-flexible`, `container-apps`, `private-dns-zone`, `private-endpoint`, `monitor-diagnostics`, `virtual-machine`, `alerts`, `event-grid`, `defender-storage`, `function-app`, `log-analytics` and `app-insights` (9 Dec 2026), and `automation-account` (17 Dec 2026). Every other module runs on its own:

```
cd infra-modules/<module>
az login
terraform init
terraform fmt -recursive
terraform validate
terraform plan  -var-file=env/terraform.tfvars
terraform apply -var-file=env/terraform.tfvars
terraform destroy -var-file=env/terraform.tfvars
```

## Remove a module call

A module that has its own provider block cannot be removed by just deleting its call (the root-only modules can: their calls use `depends_on`). First destroy its resources, then delete the block:

```
terraform destroy -target=module.<name>
```

Then delete the `module "<name>"` block from the code and run `plan`: it should show no changes.

## Checks

`terraform fmt -recursive -check`, then `terraform init -backend=false` and `terraform validate` in every module and root. More in DESIGN.md section 8.
