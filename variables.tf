##-----------------------------------------------------------------------------
## Variables
##-----------------------------------------------------------------------------

##-----------------------------------------------------------------------------
# Naming Convention
##-----------------------------------------------------------------------------

variable "resource_position_prefix" {
  type        = bool
  default     = false
  description = "If true, prefixes resource names instead of suffixing."
}

variable "custom_name" {
  type        = string
  default     = null
  description = "Optional custom name to override the base name in tags."
}

variable "label_order" {
  type        = list(any)
  default     = ["name", "environment", "location"]
  description = "Label order, e.g. `name`,`application`,`centralus`."
}

variable "name" {
  type        = string
  default     = ""
  description = "Name  (e.g. `app` or `cluster`)."
}

variable "environment" {
  type        = string
  default     = ""
  description = "Environment (e.g. `prod`, `dev`, `staging`)."
}

variable "repository" {
  type        = string
  default     = ""
  description = "Terraform current module repo"
}

variable "managedby" {
  type        = string
  default     = ""
  description = "ManagedBy, eg ''."
}

variable "extra_tags" {
  type        = map(string)
  default     = null
  description = "Additional tags (e.g. map(`BusinessUnit`,`XYZ`)."
}

variable "deployment_mode" {
  type        = string
  default     = "terraform"
  description = "Specifies how the infrastructure/resource is deployed"
}

##-----------------------------------------------------------------------------
# Key Vault / CMK
##-----------------------------------------------------------------------------
variable "cmk_identity_type" {
  type        = string
  default     = "UserAssigned"
  description = "Identity type for Service Bus CMK. Valid values: UserAssigned or SystemAssigned."

  validation {
    condition     = contains(["UserAssigned", "SystemAssigned"], var.cmk_identity_type)
    error_message = "cmk_identity_type must be either UserAssigned or SystemAssigned."
  }
}

variable "key_vault_id" {
  type        = string
  default     = null
  description = "ID of the Azure Key Vault used for customer-managed keys and secrets. Required while `encryption` is true (the default)."

  validation {
    condition     = !var.enabled || !var.encryption || var.customer_managed_key != null || var.key_vault_id != null
    error_message = "key_vault_id is required while encryption is true. Set key_vault_id, set customer_managed_key, or set encryption = false."
  }
}

variable "key_expiration_date" {
  description = "Expiration date for the Key Vault key in ISO 8601 format (for example 2028-12-31T23:59:59Z)."
  type        = string
  default     = null
}

variable "key_type" {
  description = "Key type to create in Key Vault: RSA or RSA-HSM."
  type        = string
  default     = "RSA-HSM"

  validation {
    condition     = contains(["RSA", "RSA-HSM"], var.key_type)
    error_message = "key_type must be RSA or RSA-HSM."
  }
}

variable "key_size" {
  description = "Size of the RSA key in bits: 2048, 3072 or 4096."
  type        = number
  default     = 2048

  validation {
    condition     = contains([2048, 3072, 4096], var.key_size)
    error_message = "key_size must be 2048, 3072 or 4096."
  }
}

variable "key_permissions" {
  type        = list(string)
  default     = ["decrypt", "encrypt", "sign", "unwrapKey", "verify", "wrapKey"]
  description = "Key permissions to assign in Key Vault access policy or RBAC for this key."
}

variable "rotation_policy_config" {
  type = object({
    enabled              = bool
    time_before_expiry   = optional(string, "P30D")
    expire_after         = optional(string, "P90D")
    notify_before_expiry = optional(string, "P29D")
  })
  default = {
    enabled              = false
    time_before_expiry   = "P30D"
    expire_after         = "P90D"
    notify_before_expiry = "P29D"
  }
  description = "Rotation policy configuration for Key Vault keys."
}

##-----------------------------------------------------------
## Service Bus Namespace
##-----------------------------------------------------------

variable "enabled" {
  type        = bool
  default     = true
  description = "Set to false to prevent the module from creating any resources."
}

variable "resource_group_name" {
  type        = string
  description = "The name of an existing resource group."
}

variable "location" {
  type        = string
  description = "Azure region for the namespace (and for the secondary namespace when `secondary_location` is not set)."
}

variable "sku" {
  type        = string
  default     = "Standard"
  description = "The SKU of the namespace. The options are: `Basic`, `Standard`, `Premium`."

  validation {
    condition     = contains(["Basic", "Standard", "Premium"], var.sku)
    error_message = "sku must be Basic, Standard or Premium."
  }
}

variable "capacity" {
  type        = number
  default     = 0
  description = "Specifies the capacity. When sku is Premium, capacity can be 1, 2, 4, 8 or 16. When sku is Basic or Standard, capacity can be 0 only."

  validation {
    condition     = var.sku == "Premium" ? contains([1, 2, 4, 8, 16], var.capacity) : var.capacity == 0
    error_message = "capacity must be 1, 2, 4, 8 or 16 when sku is Premium, and 0 for Basic and Standard."
  }
}

variable "premium_messaging_partitions" {
  type        = number
  default     = 0
  description = "Specifies the number messaging partitions. Only valid when sku is Premium and the minimum number is 1. Possible values include 0, 1, 2, and 4. Defaults to 0 for Standard, Basic namespace."

  validation {
    condition     = var.sku == "Premium" ? contains([0, 1, 2, 4], var.premium_messaging_partitions) : var.premium_messaging_partitions == 0
    error_message = "premium_messaging_partitions must be 0, 1, 2 or 4 when sku is Premium, and 0 for Basic and Standard."
  }
}

variable "local_auth_enabled" {
  type        = bool
  default     = false
  description = "Whether or not SAS authentication is enabled for the Service Bus namespace."
}

variable "public_network_access_enabled" {
  type        = bool
  default     = false
  description = "public network access enabled for the Service Bus Namespace"
}

variable "minimum_tls_version" {
  type        = string
  default     = "1.2"
  description = "Minimum TLS version."

  validation {
    condition     = contains(["1.0", "1.1", "1.2"], var.minimum_tls_version)
    error_message = "minimum_tls_version must be 1.0, 1.1, or 1.2."
  }
}

variable "infrastructure_encryption_enabled" {
  type        = bool
  default     = true
  description = "Enable double encryption (infrastructure encryption) for Service Bus Namespace"
}

variable "secondary_location" {
  type        = string
  default     = null
  description = "Location for Secondary Namespace."
}

variable "encryption" {
  type        = bool
  default     = true
  description = "Enable customer-managed encryption for the ServiceBus using Key Vault."
}

variable "network_rule_set" {
  type = object({
    default_action                = optional(string, "Allow")
    public_network_access_enabled = optional(bool, true)
    trusted_services_allowed      = optional(bool, false)
    ip_rules                      = optional(list(string), [])
    network_rules = optional(list(object({
      subnet_id                            = string
      ignore_missing_vnet_service_endpoint = optional(bool, false)
    })), [])
  })
  default     = null
  description = "Network rules for Service Bus Namespace."
}


variable "enable_disaster_recovery_config" {
  type        = bool
  default     = false
  description = "Create a secondary namespace and a Geo-DR (disaster recovery) config pairing it with the primary. Geo-DR needs sku = Premium."

  validation {
    condition     = !var.enable_disaster_recovery_config || var.sku == "Premium"
    error_message = "enable_disaster_recovery_config needs sku = Premium (Service Bus Geo-DR is Premium only)."
  }
}

variable "topics" {
  type = list(object({
    name                                    = string
    status                                  = optional(string, "Active")
    auto_delete_on_idle                     = optional(string)
    default_message_ttl                     = optional(string)
    duplicate_detection_history_time_window = optional(string)
    batched_operations_enabled              = optional(bool, null)
    express_enabled                         = optional(bool, false)
    partitioning_enabled                    = optional(bool, false)
    max_message_size_in_kilobytes           = optional(number)
    max_size_in_megabytes                   = optional(number)
    enable_duplicate_detection              = optional(bool, null)
    enable_ordering                         = optional(bool, null)
    authorization_rules = optional(list(object({
      name   = string
      rights = list(string)
    })), [])
    subscriptions = optional(list(object({
      name                                        = string
      max_delivery_count                          = optional(number, 10)
      auto_delete_on_idle                         = optional(string)
      default_message_ttl                         = optional(string)
      lock_duration                               = optional(string)
      enable_dead_lettering_on_message_expiration = optional(bool, false)
      dead_lettering_on_filter_evaluation_error   = optional(bool, null)
      enable_batched_operations                   = optional(bool, null)
      enable_session                              = optional(bool, false)
      forward_to                                  = optional(string)
      status                                      = optional(string, "Active")
      client_scoped_subscription_enabled          = optional(bool, null)
      client_scoped_subscription = optional(object({
        client_id                               = optional(string)
        is_client_scoped_subscription_shareable = optional(bool)
        is_client_scoped_subscription_durable   = optional(bool)
      }))
      rules = optional(list(object({
        name       = string
        sql_filter = optional(string)
        action     = optional(string)
        correlation_filter = optional(object({
          content_type        = optional(string)
          correlation_id      = optional(string)
          label               = optional(string)
          message_id          = optional(string)
          reply_to            = optional(string)
          reply_to_session_id = optional(string)
          session_id          = optional(string)
          to                  = optional(string)
          properties          = optional(map(string))
        }))
      })), [])
    })), [])
  }))
  default     = []
  nullable    = false
  description = <<DESCRIPTION
List of topics with subscriptions and authorization rules.

- `name` - (Required) Topic name.
- `status` - (Optional) Topic status. Default `Active`.
- `auto_delete_on_idle`, `default_message_ttl`, `duplicate_detection_history_time_window` - (Optional) ISO 8601 durations.
- `batched_operations_enabled`, `express_enabled`, `partitioning_enabled`, `enable_duplicate_detection`, `enable_ordering` - (Optional) Topic flags.
- `max_message_size_in_kilobytes`, `max_size_in_megabytes` - (Optional) Size limits.
- `authorization_rules` - (Optional) List of `{ name, rights }`, rights from `listen`, `send`, `manage`.
- `subscriptions` - (Optional) List of subscriptions. Each has `name` and optional settings, `client_scoped_subscription` (`client_id`, `is_client_scoped_subscription_shareable`, `is_client_scoped_subscription_durable`) and `rules`.
- `subscriptions[*].rules` - (Optional) List of rules. Each has `name`, optional `action`, and either `sql_filter` (SQL filter) or `correlation_filter` (object with `content_type`, `correlation_id`, `label`, `message_id`, `reply_to`, `reply_to_session_id`, `session_id`, `to`, `properties`).
DESCRIPTION

  validation {
    condition = alltrue(flatten([for t in var.topics : [
      contains(["Active", "Creating", "Deleting", "Disabled", "ReceiveDisabled", "Renaming", "SendDisabled", "Unknown"], t.status),
      [for s in t.subscriptions : contains(["Active", "Disabled", "ReceiveDisabled"], s.status)],
    ]]))
    error_message = "topics[*].status must be a valid topic status (Active, Disabled, SendDisabled, ...) and subscriptions[*].status must be Active, Disabled or ReceiveDisabled."
  }

  validation {
    condition = alltrue(flatten([for t in var.topics : [for s in t.subscriptions : [
      for r in s.rules : (r.sql_filter != null) != (r.correlation_filter != null)
    ]]]))
    error_message = "Each subscription rule needs exactly one of sql_filter or correlation_filter."
  }

  validation {
    condition = alltrue(flatten([for t in var.topics : [for r in t.authorization_rules : [
      for right in r.rights : contains(["listen", "send", "manage"], right)
    ]]]))
    error_message = "topics[*].authorization_rules[*].rights may contain listen, send and manage only."
  }
}

variable "authorization_rules" {
  type = list(object({
    name   = string
    rights = list(string)
  }))
  default     = []
  nullable    = false
  description = <<DESCRIPTION
List of namespace authorization rules.

- `name` - (Required) Rule name.
- `rights` - (Required) Any of `listen`, `send`, `manage`.
DESCRIPTION

  validation {
    condition     = alltrue(flatten([for r in var.authorization_rules : [for right in r.rights : contains(["listen", "send", "manage"], right)]]))
    error_message = "authorization_rules[*].rights may contain listen, send and manage only."
  }
}

variable "queues" {
  type = list(object({
    name                                        = string
    lock_duration                               = optional(string)
    max_message_size_in_kilobytes               = optional(number)
    max_size_in_megabytes                       = optional(number)
    enable_duplicate_detection                  = optional(bool, false)
    enable_session                              = optional(bool, false)
    default_message_ttl                         = optional(string)
    enable_dead_lettering_on_message_expiration = optional(bool, false)
    duplicate_detection_history_time_window     = optional(string)
    max_delivery_count                          = optional(number, 10)
    status                                      = optional(string, "Active")
    batched_operations_enabled                  = optional(bool, null)
    auto_delete_on_idle                         = optional(string)
    partitioning_enabled                        = optional(bool, false)
    express_enabled                             = optional(bool, false)
    forward_to                                  = optional(string)
    forward_dead_lettered_messages_to           = optional(string)
    authorization_rules = optional(list(object({
      name   = string
      rights = list(string)
    })), [])
  }))
  default     = []
  nullable    = false
  description = <<DESCRIPTION
List of queues with optional authorization rules.

- `name` - (Required) Queue name.
- `status` - (Optional) Queue status. Default `Active`.
- `lock_duration`, `default_message_ttl`, `duplicate_detection_history_time_window`, `auto_delete_on_idle` - (Optional) ISO 8601 durations.
- `enable_duplicate_detection`, `enable_session`, `enable_dead_lettering_on_message_expiration`, `batched_operations_enabled`, `partitioning_enabled`, `express_enabled` - (Optional) Queue flags.
- `max_message_size_in_kilobytes`, `max_size_in_megabytes`, `max_delivery_count` - (Optional) Limits.
- `forward_to`, `forward_dead_lettered_messages_to` - (Optional) Queue or topic names to forward to.
- `authorization_rules` - (Optional) List of `{ name, rights }`, rights from `listen`, `send`, `manage`.
DESCRIPTION

  validation {
    condition     = alltrue([for q in var.queues : contains(["Active", "Creating", "Deleting", "Disabled", "ReceiveDisabled", "Renaming", "SendDisabled", "Unknown"], q.status)])
    error_message = "queues[*].status must be a valid queue status (Active, Disabled, ReceiveDisabled, SendDisabled, ...)."
  }

  validation {
    condition = alltrue(flatten([for q in var.queues : [for r in q.authorization_rules : [
      for right in r.rights : contains(["listen", "send", "manage"], right)
    ]]]))
    error_message = "queues[*].authorization_rules[*].rights may contain listen, send and manage only."
  }
}

##-----------------------------------------------------------------------------
## Standard interfaces (Azure module standard items 3 to 7)
##-----------------------------------------------------------------------------

variable "lock" {
  type = object({
    kind = string
    name = optional(string, null)
  })
  default     = null
  description = <<DESCRIPTION
Management lock on the Service Bus namespaces (primary, and secondary with Geo-DR). Default `null` (no lock).

- `kind` - (Required) `CanNotDelete`. `ReadOnly` is not allowed: it blocks the `listKeys` call the provider makes to read authorization rule keys, so every later plan fails.
- `name` - (Optional) Lock name. Defaults to `lock-<kind>`.
DESCRIPTION

  validation {
    condition     = var.lock == null || try(var.lock.kind, "") == "CanNotDelete"
    error_message = "lock.kind must be CanNotDelete. A ReadOnly lock blocks the listKeys call the provider makes on every plan."
  }
}

variable "role_assignments" {
  type = map(object({
    role_definition_id_or_name             = string
    principal_id                           = string
    description                            = optional(string, null)
    skip_service_principal_aad_check       = optional(bool, false)
    condition                              = optional(string, null)
    condition_version                      = optional(string, null)
    delegated_managed_identity_resource_id = optional(string, null)
    principal_type                         = optional(string, null)
  }))
  default     = {}
  nullable    = false
  description = <<DESCRIPTION
Azure RBAC role assignments on the primary Service Bus namespace, keyed by any static name. With `enable_disaster_recovery_config` the same assignments are made on the secondary namespace, so clients keep access after a failover.

- `role_definition_id_or_name` - (Required) Role definition ID (`/providers/Microsoft.Authorization/roleDefinitions/...`) or built-in role name, e.g. `Azure Service Bus Data Receiver`.
- `principal_id` - (Required) Object ID of the user, group or service principal.
- `description` - (Optional) Description of the assignment.
- `skip_service_principal_aad_check` - (Optional) Skip the Entra ID check for a new service principal. Default `false`.
- `condition` - (Optional) ABAC condition.
- `condition_version` - (Optional) Condition version, `2.0`.
- `delegated_managed_identity_resource_id` - (Optional) Delegated managed identity resource ID (cross tenant).
- `principal_type` - (Optional) `User`, `Group` or `ServicePrincipal`.
DESCRIPTION

  validation {
    condition     = alltrue([for k, v in var.role_assignments : v.principal_type == null || contains(["User", "Group", "ServicePrincipal"], coalesce(v.principal_type, "User"))])
    error_message = "role_assignments[*].principal_type must be User, Group or ServicePrincipal."
  }

  validation {
    condition     = alltrue([for k, v in var.role_assignments : v.condition_version == null || v.condition_version == "2.0"])
    error_message = "role_assignments[*].condition_version must be 2.0."
  }
}

variable "diagnostic_settings" {
  type = map(object({
    name                                     = optional(string, null)
    log_categories                           = optional(set(string), [])
    log_groups                               = optional(set(string), ["allLogs"])
    metric_categories                        = optional(set(string), ["AllMetrics"])
    log_analytics_destination_type           = optional(string, "Dedicated")
    workspace_resource_id                    = optional(string, null)
    storage_account_resource_id              = optional(string, null)
    event_hub_authorization_rule_resource_id = optional(string, null)
    event_hub_name                           = optional(string, null)
    marketplace_partner_resource_id          = optional(string, null)
  }))
  default     = {}
  nullable    = false
  description = <<DESCRIPTION
Diagnostic settings for the Service Bus namespaces, keyed by any static name. Each entry is created on the primary namespace, and on the secondary namespace when Geo-DR is on. Each needs at least one destination.

- `name` - (Optional) Setting name. Defaults to a name built from the key and the namespace name.
- `log_categories` - (Optional) Log categories, e.g. `OperationalLogs`, `VNetAndIPFilteringLogs`, `RuntimeAuditLogs`. Default `[]`.
- `log_groups` - (Optional) Log category groups, `allLogs` or `audit`. Default `["allLogs"]`. Set `[]` when using `log_categories`.
- `metric_categories` - (Optional) Metric categories. Default `["AllMetrics"]`.
- `log_analytics_destination_type` - (Optional) `Dedicated` (resource specific tables) or `AzureDiagnostics`. Default `Dedicated`.
- `workspace_resource_id` - (Optional) Log Analytics workspace ID.
- `storage_account_resource_id` - (Optional) Storage account ID.
- `event_hub_authorization_rule_resource_id` - (Optional) Event Hub namespace authorization rule ID.
- `event_hub_name` - (Optional) Event Hub name. Defaults to one per category when unset.
- `marketplace_partner_resource_id` - (Optional) Marketplace partner solution ID.
DESCRIPTION

  validation {
    condition = alltrue([for k, v in var.diagnostic_settings :
      v.workspace_resource_id != null || v.storage_account_resource_id != null || v.event_hub_authorization_rule_resource_id != null || v.marketplace_partner_resource_id != null
    ])
    error_message = "Each diagnostic_settings entry needs a workspace, storage account, event hub or marketplace partner destination."
  }

  validation {
    condition     = alltrue([for k, v in var.diagnostic_settings : contains(["Dedicated", "AzureDiagnostics"], v.log_analytics_destination_type)])
    error_message = "diagnostic_settings[*].log_analytics_destination_type must be Dedicated or AzureDiagnostics."
  }

  validation {
    condition     = alltrue([for k, v in var.diagnostic_settings : alltrue([for g in v.log_groups : contains(["allLogs", "audit"], g)])])
    error_message = "diagnostic_settings[*].log_groups may contain allLogs and audit only."
  }
}

variable "private_endpoints" {
  type = map(object({
    name                            = optional(string, null)
    subnet_resource_id              = string
    private_dns_zone_group_name     = optional(string, "default")
    private_dns_zone_resource_ids   = optional(set(string), [])
    private_service_connection_name = optional(string, null)
    network_interface_name          = optional(string, null)
    location                        = optional(string, null)
    resource_group_name             = optional(string, null)
    tags                            = optional(map(string), null)
    ip_configurations = optional(map(object({
      name               = string
      private_ip_address = string
    })), {})
  }))
  default     = {}
  nullable    = false
  description = <<DESCRIPTION
Private endpoints on the primary Service Bus namespace (subresource `namespace`), keyed by any static name. Service Bus private endpoints need sku = Premium. With `enable_disaster_recovery_config` the secondary namespace is in another region and gets no private endpoint from this input: add one in that region with the `servicebus_secondary_namespace_id` output, else clients cannot reach the alias after a failover while public network access is off.

- `name` - (Optional) Endpoint name. Defaults to a name built from the key and the module name.
- `subnet_resource_id` - (Required) Subnet for the endpoint.
- `private_dns_zone_group_name` - (Optional) DNS zone group name. Default `default`.
- `private_dns_zone_resource_ids` - (Optional) Private DNS zone IDs (`privatelink.servicebus.windows.net`). Used when `private_endpoints_manage_dns_zone_group` is true.
- `private_service_connection_name` - (Optional) Connection name. Defaults to `psc-<endpoint name>`.
- `network_interface_name` - (Optional) Custom NIC name.
- `location` - (Optional) Endpoint region. Defaults to `location`.
- `resource_group_name` - (Optional) Endpoint resource group. Defaults to `resource_group_name`.
- `tags` - (Optional) Tags. Defaults to the module tags.
- `ip_configurations` - (Optional) Static IPs, map of `{ name, private_ip_address }`.
DESCRIPTION

  validation {
    condition     = length(var.private_endpoints) == 0 || var.sku == "Premium"
    error_message = "private_endpoints need sku = Premium."
  }
}

variable "private_endpoints_manage_dns_zone_group" {
  type        = bool
  default     = true
  nullable    = false
  description = "Whether the module manages the private DNS zone group of each private endpoint. Set false when Azure Policy manages the DNS records."
}

variable "managed_identities" {
  type = object({
    system_assigned            = optional(bool, false)
    user_assigned_resource_ids = optional(set(string), [])
  })
  default     = {}
  nullable    = false
  description = <<DESCRIPTION
Managed identities for the Service Bus namespaces.

- `system_assigned` - (Optional) Ask for a system assigned identity. The namespaces have always had one, so in this release it stays on whatever this is set to; `false` takes effect at the next major release.
- `user_assigned_resource_ids` - (Optional) User assigned identity IDs to attach, in addition to the identity the module creates for a UserAssigned customer managed key.
DESCRIPTION
}

variable "customer_managed_key" {
  type = object({
    key_vault_resource_id = string
    key_name              = string
    key_version           = optional(string, null)
    user_assigned_identity = optional(object({
      resource_id = string
    }), null)
  })
  default     = null
  description = <<DESCRIPTION
Customer managed key from an existing Key Vault key (standard item 8). Default `null`. Premium SKU only.

- `key_vault_resource_id` - (Required) Resource ID of the Key Vault that holds the key.
- `key_name` - (Required) Name of the key.
- `key_version` - (Optional) Key version. Left `null`, the namespaces follow the newest version.
- `user_assigned_identity` - (Required) Identity that reads the key; `resource_id` is attached to the namespaces. Service Bus sets a customer managed key at creation only through a user assigned identity.

The caller grants the identity access to the key (`Key Vault Crypto Service Encryption User`). When set, it takes the place of the key, identity and role assignment that `encryption` creates, and `key_vault_id` is not needed.
DESCRIPTION

  validation {
    condition     = var.customer_managed_key == null || var.sku == "Premium"
    error_message = "customer_managed_key needs sku = \"Premium\"."
  }

  validation {
    condition     = var.customer_managed_key == null ? true : var.customer_managed_key.user_assigned_identity != null
    error_message = "customer_managed_key.user_assigned_identity is required for Service Bus."
  }

  validation {
    condition     = var.customer_managed_key == null ? true : can(regex("^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft.KeyVault/vaults/[^/]+$", var.customer_managed_key.key_vault_resource_id))
    error_message = "customer_managed_key.key_vault_resource_id must be a Key Vault resource ID."
  }
}
