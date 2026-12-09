##-----------------------------------------------------------------------------
## Standard interfaces (Azure module standard items 3 to 7).
## These sit next to the older flags (enable_diagnostic,
## log_analytics_workspace_id, ...), which keep working until the next major.
##-----------------------------------------------------------------------------

##-----------------------------------------------------------------------------
## Management lock on each namespace. Only CanNotDelete: a ReadOnly lock
## blocks the listKeys call the provider makes to read authorization rule
## keys, so every later plan would fail.
##-----------------------------------------------------------------------------
resource "azurerm_management_lock" "this" {
  for_each   = var.lock != null ? toset(local.namespace_keys) : toset([])
  name       = coalesce(var.lock.name, "lock-${var.lock.kind}")
  scope      = local.namespace_ids[each.key]
  lock_level = var.lock.kind
  notes      = "Cannot delete the resource or its child resources."

  depends_on = [
    azurerm_role_assignment.this,
    azurerm_role_assignment.secondary,
    azurerm_monitor_diagnostic_setting.this,
    azurerm_private_endpoint.this,
    azurerm_servicebus_namespace_customer_managed_key.main,
    azurerm_servicebus_namespace_customer_managed_key.secondary,
    azurerm_servicebus_namespace_disaster_recovery_config.main,
    azurerm_servicebus_namespace_authorization_rule.main,
    azurerm_servicebus_topic.main,
    azurerm_servicebus_queue.main,
    azurerm_servicebus_subscription.main,
    azurerm_servicebus_subscription_rule.main,
    azurerm_servicebus_queue_authorization_rule.main,
    azurerm_servicebus_topic_authorization_rule.main,
  ]
}

##-----------------------------------------------------------------------------
## Azure RBAC role assignments on the primary namespace, and the same ones on
## the secondary with Geo-DR, so clients keep access after a failover.
##-----------------------------------------------------------------------------
resource "azurerm_role_assignment" "this" {
  for_each = var.enabled ? var.role_assignments : {}

  scope                                  = azurerm_servicebus_namespace.primary[0].id
  principal_id                           = each.value.principal_id
  role_definition_id                     = strcontains(lower(each.value.role_definition_id_or_name), lower(local.role_definition_resource_substring)) ? each.value.role_definition_id_or_name : null
  role_definition_name                   = strcontains(lower(each.value.role_definition_id_or_name), lower(local.role_definition_resource_substring)) ? null : each.value.role_definition_id_or_name
  condition                              = each.value.condition
  condition_version                      = each.value.condition_version
  description                            = each.value.description
  delegated_managed_identity_resource_id = each.value.delegated_managed_identity_resource_id
  principal_type                         = each.value.principal_type
  skip_service_principal_aad_check       = each.value.skip_service_principal_aad_check
}

resource "azurerm_role_assignment" "secondary" {
  for_each = var.enabled && var.enable_disaster_recovery_config ? var.role_assignments : {}

  scope                                  = azurerm_servicebus_namespace.secondary[0].id
  principal_id                           = each.value.principal_id
  role_definition_id                     = strcontains(lower(each.value.role_definition_id_or_name), lower(local.role_definition_resource_substring)) ? each.value.role_definition_id_or_name : null
  role_definition_name                   = strcontains(lower(each.value.role_definition_id_or_name), lower(local.role_definition_resource_substring)) ? null : each.value.role_definition_id_or_name
  condition                              = each.value.condition
  condition_version                      = each.value.condition_version
  description                            = each.value.description
  delegated_managed_identity_resource_id = each.value.delegated_managed_identity_resource_id
  principal_type                         = each.value.principal_type
  skip_service_principal_aad_check       = each.value.skip_service_principal_aad_check
}

##-----------------------------------------------------------------------------
## Diagnostic settings on each namespace (any number, any destination)
##-----------------------------------------------------------------------------
resource "azurerm_monitor_diagnostic_setting" "this" {
  for_each = {
    for pair in setproduct(keys(var.diagnostic_settings), local.namespace_keys) :
    "${pair[0]}/${pair[1]}" => merge(var.diagnostic_settings[pair[0]], { key = pair[0], namespace = pair[1] })
  }

  # A custom name gets a "-secondary" suffix on the secondary namespace.
  name = (each.value.name != null ?
    (each.value.namespace == "primary" ? each.value.name : "${each.value.name}-secondary") :
    (var.resource_position_prefix ? format("diag-%s-%s", each.value.key, local.namespace_names[each.value.namespace]) : format("%s-diag-%s", local.namespace_names[each.value.namespace], each.value.key))
  )
  target_resource_id             = local.namespace_ids[each.value.namespace]
  log_analytics_workspace_id     = each.value.workspace_resource_id
  log_analytics_destination_type = each.value.workspace_resource_id != null ? each.value.log_analytics_destination_type : null
  storage_account_id             = each.value.storage_account_resource_id
  eventhub_authorization_rule_id = each.value.event_hub_authorization_rule_resource_id
  eventhub_name                  = each.value.event_hub_name
  partner_solution_id            = each.value.marketplace_partner_resource_id

  dynamic "enabled_log" {
    for_each = each.value.log_categories
    content {
      category = enabled_log.value
    }
  }

  dynamic "enabled_log" {
    for_each = each.value.log_groups
    content {
      category_group = enabled_log.value
    }
  }

  dynamic "enabled_metric" {
    for_each = each.value.metric_categories
    content {
      category = enabled_metric.value
    }
  }
}

##-----------------------------------------------------------------------------
## Private endpoints on the primary namespace. With Geo-DR the secondary is in
## another region and needs a subnet there: the caller adds its private
## endpoint with the servicebus_secondary_namespace_id output.
##-----------------------------------------------------------------------------
resource "azurerm_private_endpoint" "this" {
  for_each = var.enabled ? var.private_endpoints : {}

  name                          = coalesce(each.value.name, var.resource_position_prefix ? format("pe-%s-servicebus-%s", each.key, local.name) : format("%s-servicebus-pe-%s", local.name, each.key))
  location                      = coalesce(each.value.location, var.location)
  resource_group_name           = coalesce(each.value.resource_group_name, var.resource_group_name)
  subnet_id                     = each.value.subnet_resource_id
  custom_network_interface_name = each.value.network_interface_name
  tags                          = coalesce(each.value.tags, module.labels.tags)

  private_service_connection {
    name                           = coalesce(each.value.private_service_connection_name, "psc-${coalesce(each.value.name, each.key)}")
    private_connection_resource_id = azurerm_servicebus_namespace.primary[0].id
    is_manual_connection           = false
    subresource_names              = ["namespace"]
  }

  dynamic "private_dns_zone_group" {
    for_each = var.private_endpoints_manage_dns_zone_group && length(each.value.private_dns_zone_resource_ids) > 0 ? [1] : []
    content {
      name                 = each.value.private_dns_zone_group_name
      private_dns_zone_ids = each.value.private_dns_zone_resource_ids
    }
  }

  dynamic "ip_configuration" {
    for_each = each.value.ip_configurations
    content {
      name               = ip_configuration.value.name
      private_ip_address = ip_configuration.value.private_ip_address
      subresource_name   = "namespace"
      member_name        = "namespace"
    }
  }
}
