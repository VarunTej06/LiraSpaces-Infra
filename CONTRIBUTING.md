# Contributing: how to test and change a module

This guide is for friends who each test one or more service modules for Liraspaces. The owner provides the starting code for every module; you deploy it, check it and fix what needs fixing. It is step by step and plain. The reasons are in [DESIGN.md](DESIGN.md); the overview is in [README.md](README.md). If you use an AI assistant, make sure it reads [AGENTS.md](AGENTS.md) (many tools do so by themselves; if yours does not, tell it to) and [docs/STATUS.md](docs/STATUS.md).

**The five rules that matter most:**
1. Test only in `rg-lira-dev-cin`. Never create a resource group, VNet, subnet or DNS zone. Never touch resources you did not create.
2. Never commit a secret, a state file, a plan file or an email address. The repository is public.
3. A module never has a `data` block. Names and ids come in as variables.
4. Names and tags follow the convention below.
5. One module per pull request for your changes.

---

## 1. One-time setup

Team documents (the GitHub guide, the Azure access guide, the portal sign-in guide) are in the shared LiraSpaces folder on Google Drive; the owner shares it with your address. Do not add Word files to this repository.

1. Accept the invitations:
   - **GitHub** (to this repository): accept within about 7 days or it lapses; ask the owner to resend if it did.
   - **Azure** (as a guest in the owner's directory): open the email from Microsoft (check spam), select *Accept invitation*, sign in with the same address you gave the owner, accept the permissions and set up MFA. This invitation does not expire. The owner adds you to the group `Team.App.LiraSpaces.DevOps`, which holds your roles (Contributor on the subscription, a billing Reader role, and Role Based Access Control Administrator and Key Vault Secrets Officer where modules need them). You have no Entra roles, so you cannot browse users or groups; that is normal.
   - **Sign in to the portal** at portal.azure.com, then the gear icon, *Directories + subscriptions*, and switch to *Default Directory*; or use the direct directory address from the owner. If it says "No subscriptions", sign out and in and wait a few minutes.
   - **Cost alerts:** you are in the action group `ag-lira-sub-cost-cin`. Check you received the "added to action group" email and the test email (spam folder too), allow `azure-noreply@microsoft.com`, and tell the owner. The credit balance can take up to 12 hours to show.
2. Install the tools. On Windows (PowerShell):
   ```
   winget install Microsoft.AzureCLI
   winget install Git.Git
   ```
   Install **Terraform 1.16.7 exactly** from https://releases.hashicorp.com/terraform/1.16.7/ (download the zip for your system, put `terraform` on your PATH, and check with `terraform version`). Other versions will not match the provider lock.
3. Install the check tools (`tflint`, `trivy`, `checkov`, `terraform-docs`, `gitleaks`, `pre-commit`). For example:
   ```
   winget install terraform-linters.tflint AquaSecurity.Trivy Terraform-docs.Terraform-docs Gitleaks.Gitleaks
   pipx install checkov
   pipx install pre-commit
   ```
4. Clone and sign in:
   ```
   git clone https://github.com/<owner>/LiraSpaces-Infra.git
   cd LiraSpaces-Infra
   az login
   az account set --subscription "<subscription name>"
   ```
5. The subscription id is already in each `env/*.tfvars` as `subscription_id` (an identifier, not a secret), so there is nothing to set. Make sure `az account show` shows the Liraspaces subscription.

## 2. Branch, commit, pull request

- Branch from `main`: `feat/<module>-<what>`, for example `feat/key-vault-rbac`. Fixes use `fix/<module>-<what>`, docs use `docs/<what>`.
- One module per pull request. PRs are merged with a **merge commit** (no squash or rebase), so every commit you push stays on `main`. Write each commit message, and the PR title, as a Conventional Commit: `feat(key-vault): RBAC access and private endpoint`. Tidy up messages like "try again" before pushing.
- Never push to `main`. Open a PR; only the owner's approval counts (`.github/CODEOWNERS`), so a review from a friend helps but does not unlock the merge.
- Use only these prefixes: `feat/`, `fix/`, `docs/`. Any other branch name is rejected.
- You cannot delete or force-push a branch (the owner deletes merged ones). If two of you share a branch, run `git pull --rebase` before every push. Do not push to another friend's branch unless you agreed to share it.

## 3. The module folder

Each `infra-modules/<module>/` already has **exactly** these files (a new module copies the shape from `infra-modules/key-vault/`; the root-only modules listed in `DESIGN.md` section 3 have no provider block and are not tested on their own; they are tested through a root):

| File | Holds |
|---|---|
| `main.tf` | The resources, each with a comment |
| `providers.tf` | The `terraform` block pinning 1.16.7 and azurerm 5.15.0 exactly (and random 3.9.1 if used), and, for a module that still has one, `provider "azurerm" { subscription_id = var.subscription_id, features {} }` (root-only modules have no provider block) |
| `variables.tf` | Inputs with `description`, `type` and `validation` |
| `outputs.tf` | Ids and names only |
| `locals.tf` | Names, `module_tags` (with `Module` and `ModuleAuthor`) and the merged tags |
| `README.md` | From [docs/module-readme-template.md](docs/module-readme-template.md): fill every section |
| `env/terraform.tfvars` | The values to test the module on its own (see section 5) |

Module names and ticket numbers are in DESIGN.md section 1 and in the module table in the README.

## 4. The rules for the code

- **No `data` blocks in a module.** Resource group name, subnet ids, DNS zone ids and the like are variables.
- **Names** come from the naming convention (README.md). Build them in `locals` from the type, `lira`, the role, the environment and `cin`. Never write a literal name. No author name in a name.
- **Tags:** `tags = merge(var.tags, local.module_tags, { CreatedDate = formatdate("YYYY-MM-DD", timestamp()) })`, with `lifecycle { ignore_changes = [tags["CreatedDate"]] }`. `module_tags` holds `Module` (the folder name) and `ModuleAuthor` (the author's name; it stays as it is when you fix the owner's starting code; **never an email**). Copy the `tags` variable and its two `validation` blocks from an existing module.
- **Validation:** every variable with rules has a `validation` block with a condition and a clear `error_message` (names, SKUs, CIDRs, allowed values).
- **Pre and post conditions** in `lifecycle` where they protect something (for example, a subnet inside the VNet range, or a private endpoint with at least one DNS zone).
- **`for_each` and built-in functions** (`merge`, `lookup`, `try`, `coalesce`, `cidrsubnet`, `toset`) instead of repeating blocks. Do not use `count` for lists.
- **Secure defaults:** public network access off (a variable can turn it on while testing), TLS 1.2, HTTPS only, shared keys off where the service allows it.
- **Comments** on every resource and on any line a beginner could not follow. Say what it is for and why.
- **Local names** of resources and data blocks say what they are (`azurerm_subnet.subnet`, `data.azurerm_resource_group.resource_group`), never `this`.
- **Outputs: ids and names only.** A secret is never an output. If one must be, mark it `sensitive = true`.
- **Read the provider documentation for 5.15.0** for each resource you use. azurerm v5 renamed and removed arguments; do not write them from memory. `terraform validate` will catch most mistakes.
- **A password** comes from `random_password` and is stored in Key Vault. Nobody types or commits one. A secret variable is `sensitive = true` and set with `TF_VAR_<name>`.

## 5. What goes in `env/terraform.tfvars`

It is committed, so it holds **names and ids only, no secrets**. Use the dev values from the table below (the owner fills it after the first `liraspaces-foundation` apply). `subscription_id` and the `tags` block are already there; change the tag values only if the owner asks (a test uses `CC-Module-Test`).

| Value | Dev name or id |
|---|---|
| Resource group name | `rg-lira-dev-cin` |
| VNet name | `vnet-lira-dev-cin` |
| VNet id | *the owner fills this after the first apply* |
| Subnet `pe` | `snet-lira-pe-dev-cin` / *id from the owner* |
| Subnet `cae` | `snet-lira-cae-dev-cin` / *id from the owner* |
| Subnet `vm` | `snet-lira-vm-dev-cin` / *id from the owner* |
| Subnet `agents` | `snet-lira-agents-dev-cin` / *id from the owner* |
| Subnets `agw`, `aci`, `app`, `func`, `aks` | `snet-lira-<name>-dev-cin` / *ids from the owner*; `AzureFirewallSubnet` for the firewall |
| Private DNS zone ids | *the owner fills these once the zones exist* |

If you create something that needs a test target (for example a private endpoint needs a storage account), create the target yourself (by hand in the portal or with the `az` CLI, because `storage-account`, `resource-group`, `virtual-network` and `network-security-group` cannot be run on their own) and destroy it afterwards.

## 6. Test in `rg-lira-dev-cin`

From your module folder:

```
terraform init
terraform fmt -recursive
terraform validate
terraform plan  -var-file=env/terraform.tfvars
terraform apply -var-file=env/terraform.tfvars
```

1. Read the `plan` before you apply. Anything you did not expect to be created, replaced or destroyed is a bug.
2. After `apply`, open the Azure portal and check the resource: name, tags, settings, network access.
3. Run `terraform destroy -var-file=env/terraform.tfvars`.
4. A **Key Vault** keeps its name reserved after deletion. After `destroy`, purge it: `az keyvault purge --name <name>` (the provider does this when purge protection is off, but check the portal).

Testing rules while several people test at once:
- Tell the owner which module you test. Run `function-app`, `logic-app` and `app-service` one at a time (they share the subnet `snet-lira-app`: one plan per subnet).
- Give your test a different `role` value than other testers (names such as storage accounts and app hosts must be unique in Azure).
- `storage-account`, `resource-group`, `virtual-network` and `network-security-group` are used from a root and cannot be tested alone.
- Private resources cannot be reached from your laptop; tests with public access on check only that the resource is created and configured.
- Premium plans (function-app EP1, logic-app WS1, app-service P1v3), AKS and the firewall bill by the hour: destroy straight after the test.
- Never touch `lira-state-bootstrap`, `liraspaces-foundation`, `liraspaces-dev` or `rg-lira-sub-cost-cin`.

Never create a resource group, VNet, subnet or private DNS zone. Never change or delete a resource you did not create. If a plan wants to touch something that is not yours, stop and ask the owner.

Run the checks that apply to your change, and fix what they report: `terraform fmt -recursive -check`, `tflint`, `trivy config .`, `checkov -d .`, `terraform-docs markdown table --output-file README.md .`, `gitleaks detect`. Keep `.terraform.lock.hcl` committed; refresh it with `terraform providers lock -platform=windows_amd64 -platform=linux_amd64 -platform=darwin_arm64`.

## 7. Never commit

Secrets, passwords, keys, connection strings, SAS tokens, state files (`*.tfstate`), plan files (`*.tfplan`), `.terraform/`, `.env`, emails, and your own IP address. `.gitignore` covers most of these, but check `git status` and `git diff` before every commit.

## 8. Pull request checklist

Copy this into your PR description and tick each item:

- [ ] `terraform fmt -recursive -check` and `terraform validate` pass (plus tflint, trivy, checkov, gitleaks if installed)
- [ ] `README.md` follows the template and every section is filled
- [ ] `env/terraform.tfvars` is committed (names and ids only, no secrets)
- [ ] Applied in `rg-lira-dev-cin`, checked in the portal, then destroyed (say the date)
- [ ] No data blocks, no secrets, no emails in the code or tags
- [ ] Names and tags follow the convention; `Module` and `ModuleAuthor` are set
- [ ] `.terraform.lock.hcl` is committed
- [ ] The ticket number is in the PR title or description: `LTF-<n>`

## 9. If you change a rule

Any change to a rule, name, structure, version or step is made in `DESIGN.md` first, then in `AGENTS.md`, `CONTRIBUTING.md`, `README.md`, the `PROMPT-*.md` files and the affected module READMEs, all in the same change. Ask the owner before changing a rule.
