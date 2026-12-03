# Module README template

Copy this file to `infra-modules/<module>/README.md` and fill every section. A section with nothing to say gets "None", not a deleted heading, so a reviewer can see you thought about it. `CONTRIBUTING.md` explains when to fill it.

The Inputs and Outputs tables sit between the `BEGIN_TF_DOCS` and `END_TF_DOCS` markers so `terraform-docs` can regenerate them (`terraform-docs markdown table --output-file README.md .`). Write the rest by hand.

---

````markdown
# <module-folder-name>

<One or two plain sentences: what Azure resource(s) this module creates and what Liraspaces uses it for.>

| | |
|---|---|
| Author | <first name or GitHub username, never an email> |
| Ticket | LTF-<n> |
| Status | Draft / Tested in dev / Merged |
| Terraform / azurerm | 1.16.7 / 5.15.0 |

## Resources created

| Resource | Name pattern | Notes |
|---|---|---|
| `azurerm_<type>.<name_of_the_resource>` | `<type>-lira-[role]-<env>-cin` | <SKU, important setting> |

## Usage

Standalone, from this folder (local state, in `rg-lira-dev-cin`):

```bash
terraform init
terraform apply -var-file=env/terraform.tfvars
```

From a root (an environment folder passes names and ids in; the module has no data blocks):

```hcl
module "<name>" {
  source = "../infra-modules/<module>"

  # inputs...
  tags = merge(local.common_tags, { DataClassification = "Internal" })
}
```

## Inputs

<!-- BEGIN_TF_DOCS -->
(terraform-docs table: name, description, type, default, required)
<!-- END_TF_DOCS -->

## Outputs

(terraform-docs table: name, description)

## Security

- Network exposure: <public access, firewall, private endpoint>
- Identity and access: <RBAC roles this module needs or assigns>
- Encryption and TLS: <settings>
- Secrets: <which values are sensitive and where they are stored; "none" if none>

## Dependencies

<Which other modules or resources must exist first, and which outputs this module expects as inputs. "None" if none.>

## Environment differences

<What differs between dev and prod (SKU, redundancy, protection). "None" if nothing.>

## Tested

| | |
|---|---|
| Date | YYYY-MM-DD |
| Resource group | rg-lira-dev-cin |
| Result | `apply` succeeded, checked in the portal, `destroy` succeeded |
| Checks | fmt, validate (and tflint, trivy, checkov, terraform-docs when installed) |

## Cost

<What drives the cost and a rough monthly figure at the dev settings.>

## Known issues and open questions

<Anything Azure refused (quota, region, SKU) and the workaround; questions for the owner. "None" if none.>
````
