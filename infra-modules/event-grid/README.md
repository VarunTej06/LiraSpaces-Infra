# event-grid

Creates an Event Grid custom topic that receives Microsoft Defender for Storage malware scan results (`Microsoft.Security.MalwareScanningResult`), and an event subscription that delivers them to a storage queue with the topic's managed identity (no keys). A Function reads the queue. Also creates the queues and a dead-letter container.

| | |
|---|---|
| Author | Varun Tej |
| Ticket | to be assigned |
| Status | Drafted: fmt, validate pass; not tested by deploying |
| Terraform / azurerm | 1.16.7 / 5.15.0 |

## Resources created

| Resource | Name pattern | Notes |
|---|---|---|
| `azurerm_eventgrid_topic.eventgrid_topic` | `evgt-lira-<role>-<env>-cin` | System-assigned identity, TLS 1.2, local auth and public access off by default |
| `azurerm_storage_queue.storage_queue` | `scan-results`, `scan-results-poison` | On `queue_storage_account_id` |
| `azurerm_storage_container.dead_letter_container` | `scan-deadletter` | Private; on `dead_letter_storage_account_id` |
| `azurerm_eventgrid_event_subscription.event_subscription` | `evgs-lira-<role>-<env>-cin` | Only `Microsoft.Security.MalwareScanningResult`; queue delivery and dead-letter as the topic identity |

## Usage

Standalone, from this folder (local state, in `rg-lira-dev-cin`). The test values use `saliramodtestdevcin` as a placeholder for the Function's storage account, which must already exist. The standalone run does not create the role assignments below, so the subscription may fail until you add them by hand.

```bash
terraform init
terraform apply -var-file=env/terraform.tfvars
terraform destroy -var-file=env/terraform.tfvars
```

From a root (an environment folder passes names and ids in; the module has no data blocks). The root makes the role assignments:

```hcl
module "event_grid" {
  source                         = "../infra-modules/event-grid"
  subscription_id                = var.subscription_id
  environment                    = var.environment
  resource_group_name            = data.azurerm_resource_group.resource_group.name
  queue_storage_account_id       = module.function_storage.id
  dead_letter_storage_account_id = module.function_storage.id # the Function's account, not the attachments account
  tags                           = local.common_tags
}
```

### Role assignments (made in the calling root, not here)

The topic identity (`principal_id` output) needs two roles on the Function's storage account:

| Role | Scope | Why |
|---|---|---|
| Storage Queue Data Message Sender | `queue_storage_account_id` | Put messages on the queue |
| Storage Blob Data Contributor | the dead-letter container (or its account) | Write dead-lettered events |

The identity exists only after the topic is created, but the subscription checks delivery at creation. In practice the roles must exist before the subscription. Because the subscription is inside this module, split it in two steps: apply with `create_event_subscription = false` (topic, queues and container only), which also creates the role assignments in the calling root (they reference `module.event_grid.principal_id`), then set it to `true` and apply again. Roles can take a few minutes to take effect, so a first failure may succeed on retry. The root's role assignments should come before anything that depends on the subscription via an explicit `depends_on`.

## Inputs

<!-- BEGIN_TF_DOCS -->
| Name | Description | Type | Default | Required |
|---|---|---|---|---|
| `subscription_id` | Subscription id (GUID, not a secret) for the provider | `string` | none | yes |
| `environment` | `dev`, `prod` or `shared` | `string` | none | yes |
| `role` | Name part of the topic | `string` | `scan` | no |
| `location` | Only `centralindia` | `string` | `centralindia` | no |
| `location_short` | Only `cin` | `string` | `cin` | no |
| `resource_group_name` | Existing resource group | `string` | none | yes |
| `public_network_access_enabled` | Reach the topic from the public internet. Unconfirmed whether Defender can publish with this off | `bool` | `false` | no |
| `local_auth_enabled` | Publish with access keys. Unconfirmed whether Defender needs it | `bool` | `false` | no |
| `queue_storage_account_id` | Storage account id for the queues | `string` | none | yes |
| `queue_name` | Delivery queue | `string` | `scan-results` | no |
| `poison_queue_name` | Poison queue for the Function | `string` | `scan-results-poison` | no |
| `dead_letter_storage_account_id` | Storage account id for the dead-letter container (the Function's account) | `string` | none | yes |
| `dead_letter_container_name` | Dead-letter container | `string` | `scan-deadletter` | no |
| `create_event_subscription` | Create the event subscription. `false` for a first apply so the roles can be made first | `bool` | `true` | no |
| `max_delivery_attempts` | 1 to 30 | `number` | `30` | no |
| `event_time_to_live` | Minutes, 1 to 1440 | `number` | `1440` | no |
| `tags` | Caller tags; no `@` in values; all 12 required keys | `map(string)` | none | yes |
<!-- END_TF_DOCS -->

## Outputs

| Name | Description |
|---|---|
| `topic_id` | Id of the topic (the Defender for Storage setting publishes to it) |
| `topic_name` | Name of the topic |
| `principal_id` | Object id of the topic identity, for the role assignments |
| `queue_names` | Names of the queues created |
| `dead_letter_container_name` | Name of the dead-letter container |
| `event_subscription_id` | Id of the event subscription (null while `create_event_subscription` is false) |

## Security

- Network exposure: public access to the topic is off by default (see Known issues).
- Identity and access: delivery and dead-lettering use the topic's system-assigned identity. Contributor creates the resources; the role assignments need Role Based Access Control Administrator, in the root.
- Encryption and TLS: minimum TLS 1.2. Dead-letter container is private.
- Secrets: none. No keys are used for delivery, and no key is output. Local (key) auth on the topic is off by default.

## Dependencies

The resource group and the storage account(s) for the queues and the dead-letter container. Defender for Storage (defender-storage module) must be pointed at `topic_id` for events to arrive. The calling root creates the role assignments.

## Environment differences

None planned. Prod uses its own topic, queues and Function account.

## Tested

Not yet applied.

## Cost

Event Grid: the first 100,000 operations a month are free, then about 0.6 USD per million operations (to be verified on the Azure pricing page). Queue and blob storage cost is small. Scan volume is low, so the expected cost is near zero.

## Known issues and open questions

- Unconfirmed: can Defender for Storage publish to a topic with `public_network_access_enabled = false`? Defender is a Microsoft service, not on the private network. If the first test shows no events, set it to `true` (and consider an IP rule).
- Unconfirmed: is Defender compatible with `local_auth_enabled = false` (no keys)? If publishing fails, set it to `true`.
- The two role assignments must exist before the subscription is created (see Usage); the module cannot do this itself.
- The poison queue is created for the Function; Event Grid itself does not use it.
- Not tested by deploying.
