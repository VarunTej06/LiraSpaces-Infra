# Prompt: initial setup of LiraSpaces-Infra

The task brief for the first AI session in this repository (1 Dec 2026). Kept as a file so it can be refined and re-run; DESIGN.md holds the design itself.

---

You are working in the LiraSpaces-Infra repository: Terraform for Liraspaces on Azure. It is a PUBLIC GitHub repository.
It holds only DESIGN.md and this file today.

## Read first
DESIGN.md in this repository: section 0 ("Owner's rules", which every file you write must follow, and which AGENTS.md
and CONTRIBUTING.md are built from), then sections 2, 3 (including "Naming convention" and "Tags"), 4, 7 and 8. It is the design
document for this repo and the one to keep up to date: folder structure, module standard, data blocks only in
environment folders, naming, tags, state layout, secrets and checks. Where it conflicts with this prompt, this prompt
wins: update DESIGN.md to match the prompt in the same change.

## Versions and region
Terraform CLI v1.16.7; azurerm pinned to exactly 5.15.0. Before writing code, confirm both exist on
releases.hashicorp.com and registry.terraform.io, and read the azurerm 5.15.0 docs for every resource you use.
Do not write arguments from memory: v5 renamed and removed arguments. If a version does not exist, stop and tell me.
Region: centralindia (short cin). Confirm Container Apps and PostgreSQL Flexible Server are offered there; tell me if not.

## Deliverables for this task
1. .gitignore (write it first): .terraform/, *.tfstate, *.tfstate.*, *.tfplan, crash.log, crash.*.log, override.tf,
   override.tf.json, *_override.tf, *_override.tf.json, .terraform.tfstate.lock.info, .env, .terraformrc, terraform.rc.
   Do NOT ignore *.tfvars (committed, no secrets) or .terraform.lock.hcl (committed).
2. README.md: what the repo is, folder structure, the three layers (bootstrap, foundation, environments), the naming
   convention and tags tables, a module table (module, purpose, author, ticket, status), prerequisites, how to run a
   module on its own, and how a module call is removed (destroy -target first). Link to DESIGN.md for the reasoning.
3. CONTRIBUTING.md: the guide for friends who each write one or more service modules. Step by step and plain:
   - one-time setup: accept the GitHub and Azure invitations; install Azure CLI and Terraform v1.16.7 (and the check
     tools you propose); clone; az login; the subscription id is the variable subscription_id in the tfvars;
   - branch naming (feat/<module>-<what>), one module per PR (except the owner's starting code for all modules), merge commits (no squash or rebase), Conventional Commit messages and PR titles;
   - create the module folder with exactly these files: main.tf, providers.tf, variables.tf, outputs.tf, locals.tf,
     README.md, env/terraform.tfvars (copy the shape from an existing module);
   - the rules: no data blocks in a module; names from the naming convention; required tags with Module and
     ModuleAuthor in locals; validation on variables; pre/post conditions where useful; for_each and built-in functions;
     secure defaults; comments on every resource and non-obvious line; outputs ids and names only;
   - what goes in env/terraform.tfvars: the dev resource group, VNet, subnet and DNS zone names and ids from
     liraspaces-foundation's outputs (a table the owner fills in after the first apply);
   - test in rg-lira-dev-cin: init, fmt, validate, plan, apply, check in the portal, destroy (purge a Key Vault);
     never create a resource group, VNet, subnet or DNS zone; never touch resources you did not create;
   - never commit secrets, state, plan files or emails; a password comes from random_password stored in Key Vault;
   - the PR checklist: checks pass, README filled, tfvars committed, apply and destroy proven, ticket number (LTF-n).
4. A module README template (the sections every module README must have), referenced from CONTRIBUTING.md.
5. AGENTS.md (imported by CLAUDE.md) capturing all of the above, so later sessions and friends' AI assistants follow the same rules.
   AGENTS.md says DESIGN.md is the design source of truth, and copies rule 26 (section 0) with its table: any change
   to a rule, name, structure, version or step updates DESIGN.md first, then AGENTS.md, CONTRIBUTING.md, README.md,
   the PROMPT-*.md files and the affected module READMEs in the same change, checked with git grep for the old wording,
   and the summary lists every file updated. This applies to every later session, not only this one.
6. Modules in infra-modules/: resource-group, virtual-network (VNet plus subnets), network-security-group (added 2 Dec 2026),
   storage-account, private-dns-zone, private-endpoint. ModuleAuthor is "Varun Tej" in these.
7. lira-state-bootstrap/: only rg-lira-tfstate-shared-cin, the account saliratfstatesharedcin and containers
   tfstate-bootstrap, tfstate-dev, tfstate-prod (Azure container names need 3+ characters, hence the tfstate- prefix), plus the owner's Storage Blob Data Contributor role on the account (DESIGN.md section 4: Entra-only, no shared keys, firewall default Deny with an allowed IP
   variable, versioning, soft delete 30 days, TLS 1.2). Local state first, then init -migrate-state into "bootstrap".
8. liraspaces-foundation/: one set of code, env/dev.tfvars, env/prod.tfvars; creates
   rg-lira-<env>-cin, vnet-lira-<env>-cin and the subnets snet-lira-pe-<env>-cin, -cae- (delegated to
   Microsoft.App/environments), -vm-, -agents- for each environment. Address spaces dev 10.10.0.0/16, prod 10.30.0.0/16
   (10.0.0.0/16 reserved for a hub); propose subnet CIDRs after checking Azure's minimum sizes. backend.tf leaves out
   container_name (given at init); a terraform_data marker with a postcondition makes plan fail when the state belongs to another environment than var.environment.
   Outputs: resource group name, VNet name and id, subnet ids keyed by subnet role (pe, cae, vm, agents).
9. liraspaces-dev/ (added later in the same session, at the owner's request): the files in DESIGN.md section 2, a
   backend.tf with every value (container tfstate-dev, key liraspaces.tfstate), data.tf with only the resource group data block
   (a backend needs no data blocks; the VNet and subnets are added with the first module that needs them), and one
   module call: storage-account for saliraattachdevcin.
Do not write liraspaces-prod or any other service module yet.

## Checks (run them and report the real output)
terraform fmt -recursive -check; terraform init -backend=false and terraform validate in every module,
lira-state-bootstrap and liraspaces-foundation. tflint, trivy, checkov, terraform-docs, pre-commit and gitleaks are
not installed: list what you would install and how, and ask before installing anything.
Do not run terraform apply. Do not commit or push.

## How to work
Plan first: show me the folder tree, each module's variables and outputs, the subnet CIDRs you propose, an outline
of CONTRIBUTING.md, and anything you think DESIGN.md or this prompt gets wrong. Wait for my go-ahead before writing
files. When done, show the tree and a summary of each file.
