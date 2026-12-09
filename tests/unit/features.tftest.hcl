mock_provider "azurerm" {
  mock_resource "azurerm_servicebus_namespace" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.ServiceBus/namespaces/app-test-ns-servicebus"
      identity = {
        principal_id = "33333333-3333-3333-3333-333333333333"
        tenant_id    = "00000000-0000-0000-0000-000000000000"
      }
    }
  }

  mock_resource "azurerm_user_assigned_identity" {
    defaults = {
      id           = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.ManagedIdentity/userAssignedIdentities/app-test-mid-servicebus"
      principal_id = "44444444-4444-4444-4444-444444444444"
    }
  }

  mock_resource "azurerm_key_vault_key" {
    defaults = {
      id                      = "https://kv-app-test.vault.azure.net/keys/app-test-cmk-key-servicebus/00000000000000000000000000000000"
      versionless_id          = "https://kv-app-test.vault.azure.net/keys/app-test-cmk-key-servicebus"
      resource_id             = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.KeyVault/vaults/kv-app-test/keys/app-test-cmk-key-servicebus/versions/00000000000000000000000000000000"
      resource_versionless_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.KeyVault/vaults/kv-app-test/keys/app-test-cmk-key-servicebus"
    }
  }
}

variables {
  name                = "app"
  environment         = "test"
  resource_group_name = "rg-app-test"
  location            = "centralindia"
  key_vault_id        = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.KeyVault/vaults/kv-app-test"
}

run "queues_and_topics" {
  command = apply

  override_resource {
    target = azurerm_servicebus_topic.main[0]
    values = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.ServiceBus/namespaces/app-test-ns-servicebus/topics/topic1"
    }
  }

  override_resource {
    target = azurerm_servicebus_topic.main[1]
    values = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.ServiceBus/namespaces/app-test-ns-servicebus/topics/topic2"
    }
  }

  override_resource {
    target = azurerm_servicebus_queue.main[0]
    values = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.ServiceBus/namespaces/app-test-ns-servicebus/queues/queue1"
    }
  }

  override_resource {
    target = azurerm_servicebus_queue.main[1]
    values = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.ServiceBus/namespaces/app-test-ns-servicebus/queues/queue2"
    }
  }

  variables {
    encryption = false
    queues = [
      { name = "queue1" },
      {
        name                = "queue2"
        authorization_rules = [{ name = "queue2_ar", rights = ["listen", "send"] }]
      },
    ]
    topics = [
      { name = "topic1" },
      {
        name                = "topic2"
        authorization_rules = [{ name = "topic2_ar", rights = ["listen"] }]
        subscriptions       = [{ name = "subs1" }, { name = "subs2" }]
      },
    ]
  }

  assert {
    condition     = length(azurerm_servicebus_queue.main) == 2 && length(azurerm_servicebus_topic.main) == 2 && length(azurerm_servicebus_subscription.main) == 2
    error_message = "Two queues, two topics and two subscriptions are expected."
  }

  assert {
    condition     = alltrue([for s in azurerm_servicebus_subscription.main : s.topic_id == azurerm_servicebus_topic.main[1].id])
    error_message = "Both subscriptions belong to topic2."
  }

  assert {
    condition     = azurerm_servicebus_queue_authorization_rule.main[0].queue_id == azurerm_servicebus_queue.main[1].id
    error_message = "queue2_ar belongs to queue2."
  }

  assert {
    condition     = azurerm_servicebus_queue_authorization_rule.main[0].listen && azurerm_servicebus_queue_authorization_rule.main[0].send && !azurerm_servicebus_queue_authorization_rule.main[0].manage
    error_message = "queue2_ar rights should be listen and send."
  }

  assert {
    condition     = azurerm_servicebus_topic_authorization_rule.main[0].topic_id == azurerm_servicebus_topic.main[1].id
    error_message = "topic2_ar belongs to topic2."
  }
}

run "premium_system_assigned_cmk" {
  command = apply

  variables {
    sku                          = "Premium"
    capacity                     = 1
    premium_messaging_partitions = 1
    cmk_identity_type            = "SystemAssigned"
  }

  assert {
    condition     = length(azurerm_servicebus_namespace_customer_managed_key.main) == 1
    error_message = "SystemAssigned CMK should use azurerm_servicebus_namespace_customer_managed_key."
  }

  assert {
    condition     = length(azurerm_user_assigned_identity.identity) == 0 && length(azurerm_servicebus_namespace.primary[0].customer_managed_key) == 0
    error_message = "SystemAssigned CMK should not create a user assigned identity or an inline key block."
  }

  assert {
    condition     = alltrue([for ra in azurerm_role_assignment.system_assigned_cmk : ra.role_definition_name == "Key Vault Crypto Service Encryption User"])
    error_message = "The namespace identity gets only the role CMK needs (get, wrap, unwrap)."
  }

  assert {
    condition     = alltrue([for ra in azurerm_role_assignment.system_assigned_cmk : ra.scope == azurerm_key_vault_key.main[0].resource_versionless_id && ra.scope != var.key_vault_id])
    error_message = "The namespace identity gets key access on the one CMK key, not the whole vault."
  }
}

run "premium_user_assigned_cmk" {
  command   = apply
  state_key = "premium_user_assigned_cmk"

  variables {
    sku                          = "Premium"
    capacity                     = 1
    premium_messaging_partitions = 1
  }

  assert {
    condition     = length(azurerm_user_assigned_identity.identity) == 1 && length(azurerm_servicebus_namespace.primary[0].customer_managed_key) == 1
    error_message = "UserAssigned CMK should create an identity and an inline key block."
  }

  assert {
    condition     = length(azurerm_servicebus_namespace_customer_managed_key.main) == 0
    error_message = "UserAssigned CMK should not use the separate CMK resource."
  }

  assert {
    condition     = azurerm_role_assignment.identity_assigned[0].role_definition_name == "Key Vault Crypto Service Encryption User"
    error_message = "The CMK identity gets only the role CMK needs (get, wrap, unwrap)."
  }

  assert {
    condition     = azurerm_role_assignment.identity_assigned[0].scope == azurerm_key_vault_key.main[0].resource_versionless_id && azurerm_role_assignment.identity_assigned[0].scope != var.key_vault_id
    error_message = "The CMK identity gets key access on the one CMK key, not the whole vault."
  }
}

run "disaster_recovery_and_diagnostics" {
  command = plan

  variables {
    sku                             = "Premium"
    capacity                        = 1
    premium_messaging_partitions    = 1
    secondary_location              = "northeurope"
    enable_disaster_recovery_config = true
    enable_diagnostic               = true
    log_analytics_workspace_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.OperationalInsights/workspaces/log-app-test"
  }

  assert {
    condition     = length(azurerm_servicebus_namespace.secondary) == 1 && azurerm_servicebus_namespace.secondary[0].location == "northeurope"
    error_message = "A secondary namespace in the secondary location is expected."
  }

  assert {
    condition     = length(azurerm_servicebus_namespace_disaster_recovery_config.main) == 1
    error_message = "A disaster recovery config is expected."
  }

  assert {
    condition     = length(azurerm_monitor_diagnostic_setting.primary_diag) == 1 && length(azurerm_monitor_diagnostic_setting.secondary_diag) == 1
    error_message = "Diagnostic settings are expected on both namespaces."
  }
}

run "subscription_rules" {
  command   = apply
  state_key = "subscription_rules"

  override_resource {
    target = azurerm_servicebus_topic.main[0]
    values = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.ServiceBus/namespaces/app-test-ns-servicebus/topics/topic1"
    }
  }

  override_resource {
    target = azurerm_servicebus_topic.main[1]
    values = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.ServiceBus/namespaces/app-test-ns-servicebus/topics/topic2"
    }
  }

  override_resource {
    target = azurerm_servicebus_subscription.main[0]
    values = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.ServiceBus/namespaces/app-test-ns-servicebus/topics/topic1/subscriptions/audit"
    }
  }

  override_resource {
    target = azurerm_servicebus_subscription.main[1]
    values = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.ServiceBus/namespaces/app-test-ns-servicebus/topics/topic2/subscriptions/subs1"
    }
  }

  variables {
    encryption = false
    topics = [
      {
        name          = "topic1"
        subscriptions = [{ name = "audit" }]
      },
      {
        name = "topic2"
        subscriptions = [{
          name = "subs1"
          client_scoped_subscription = {
            client_id                               = "app1"
            is_client_scoped_subscription_shareable = true
          }
          client_scoped_subscription_enabled = true
          rules = [
            {
              name       = "sql_rule"
              sql_filter = "color = 'red'"
              action     = "SET quantity = quantity / 2"
            },
            {
              name = "correlation_rule"
              correlation_filter = {
                label      = "orders"
                properties = { region = "eu" }
              }
            },
          ]
        }]
      },
    ]
  }

  assert {
    condition     = length(azurerm_servicebus_subscription_rule.main) == 2
    error_message = "Two subscription rules are expected."
  }

  assert {
    condition     = alltrue([for r in azurerm_servicebus_subscription_rule.main : r.subscription_id == azurerm_servicebus_subscription.main[1].id])
    error_message = "Both rules belong to topic2/subs1, not to the first subscription in the list."
  }

  assert {
    condition     = azurerm_servicebus_subscription_rule.main[0].filter_type == "SqlFilter" && azurerm_servicebus_subscription_rule.main[0].sql_filter == "color = 'red'" && length(azurerm_servicebus_subscription_rule.main[0].correlation_filter) == 0
    error_message = "sql_rule should be a SqlFilter rule."
  }

  assert {
    condition     = azurerm_servicebus_subscription_rule.main[1].filter_type == "CorrelationFilter" && azurerm_servicebus_subscription_rule.main[1].sql_filter == null && azurerm_servicebus_subscription_rule.main[1].correlation_filter[0].label == "orders"
    error_message = "correlation_rule should be a CorrelationFilter rule with label orders."
  }

  assert {
    condition     = azurerm_servicebus_subscription.main[1].client_scoped_subscription[0].client_id == "app1" && azurerm_servicebus_subscription.main[1].client_scoped_subscription[0].is_client_scoped_subscription_shareable
    error_message = "client_scoped_subscription should be passed through."
  }
}

run "system_assigned_cmk_with_disaster_recovery" {
  command = apply

  variables {
    sku                             = "Premium"
    capacity                        = 1
    premium_messaging_partitions    = 1
    cmk_identity_type               = "SystemAssigned"
    enable_disaster_recovery_config = true
  }

  assert {
    condition     = length(azurerm_servicebus_namespace_customer_managed_key.main) == 1 && length(azurerm_servicebus_namespace_customer_managed_key.secondary) == 1
    error_message = "Both the primary and the secondary namespace should get the customer managed key."
  }

  assert {
    condition     = length(azurerm_role_assignment.system_assigned_cmk) == 2 && alltrue([for r in azurerm_role_assignment.system_assigned_cmk : r.scope == azurerm_key_vault_key.main[0].resource_versionless_id])
    error_message = "Each namespace identity should get access to the CMK key only."
  }
}

run "standard_interfaces" {
  command = plan

  variables {
    sku                             = "Premium"
    capacity                        = 1
    premium_messaging_partitions    = 1
    enable_disaster_recovery_config = true
    lock                            = { kind = "CanNotDelete" }
    role_assignments = {
      receiver = {
        role_definition_id_or_name = "Azure Service Bus Data Receiver"
        principal_id               = "11111111-1111-1111-1111-111111111111"
      }
      by_id = {
        role_definition_id_or_name = "/providers/Microsoft.Authorization/roleDefinitions/69a216fc-b8fb-44d8-bc22-1f3c2cd27a39"
        principal_id               = "22222222-2222-2222-2222-222222222222"
      }
    }
    diagnostic_settings = {
      law = {
        workspace_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.OperationalInsights/workspaces/log-app-test"
      }
    }
    private_endpoints = {
      pe1 = {
        subnet_resource_id            = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.Network/virtualNetworks/vnet-app-test/subnets/snet-pe"
        private_dns_zone_resource_ids = ["/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.Network/privateDnsZones/privatelink.servicebus.windows.net"]
      }
    }
    managed_identities = {
      user_assigned_resource_ids = ["/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.ManagedIdentity/userAssignedIdentities/id-extra"]
    }
  }

  assert {
    condition     = length(azurerm_management_lock.this) == 2 && azurerm_management_lock.this["primary"].lock_level == "CanNotDelete"
    error_message = "Both namespaces should get a CanNotDelete lock."
  }

  assert {
    condition     = length(azurerm_role_assignment.secondary) == 2 && azurerm_role_assignment.secondary["receiver"].role_definition_name == "Azure Service Bus Data Receiver" && azurerm_role_assignment.secondary["by_id"].principal_id == "22222222-2222-2222-2222-222222222222"
    error_message = "With Geo-DR the secondary namespace should get the same role assignments."
  }

  assert {
    condition     = azurerm_role_assignment.this["receiver"].role_definition_name == "Azure Service Bus Data Receiver" && azurerm_role_assignment.this["by_id"].role_definition_id == "/providers/Microsoft.Authorization/roleDefinitions/69a216fc-b8fb-44d8-bc22-1f3c2cd27a39"
    error_message = "Role names and role definition IDs should go to the right argument."
  }

  assert {
    condition     = length(azurerm_monitor_diagnostic_setting.this) == 2 && azurerm_monitor_diagnostic_setting.this["law/primary"].log_analytics_destination_type == "Dedicated"
    error_message = "One diagnostic setting per namespace, Dedicated tables by default."
  }

  assert {
    condition     = azurerm_private_endpoint.this["pe1"].private_service_connection[0].subresource_names[0] == "namespace" && length(azurerm_private_endpoint.this["pe1"].private_dns_zone_group) == 1
    error_message = "The private endpoint should target the namespace subresource with a DNS zone group."
  }

  assert {
    condition     = azurerm_servicebus_namespace.primary[0].identity[0].type == "SystemAssigned, UserAssigned"
    error_message = "The namespace should keep its system assigned identity and attach the user assigned ones."
  }
}

# customer_managed_key: an existing key and identity on both namespaces,
# nothing created for CMK by the module.
run "customer_managed_key" {
  command = plan

  override_data {
    target = data.azurerm_key_vault_key.cmk[0]
    values = {
      versionless_id = "https://kv-app-test.vault.azure.net/keys/cmk-app"
    }
  }

  variables {
    sku                             = "Premium"
    capacity                        = 1
    premium_messaging_partitions    = 1
    enable_disaster_recovery_config = true
    customer_managed_key = {
      key_vault_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.KeyVault/vaults/kv-app-test"
      key_name              = "cmk-app"
      key_version           = "0123456789abcdef0123456789abcdef"
      user_assigned_identity = {
        resource_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.ManagedIdentity/userAssignedIdentities/uai-cmk"
      }
    }
  }

  assert {
    condition     = azurerm_servicebus_namespace.primary[0].customer_managed_key[0].key_vault_key_id == "https://kv-app-test.vault.azure.net/keys/cmk-app/0123456789abcdef0123456789abcdef" && azurerm_servicebus_namespace.secondary[0].customer_managed_key[0].key_vault_key_id == "https://kv-app-test.vault.azure.net/keys/cmk-app/0123456789abcdef0123456789abcdef"
    error_message = "Both namespaces must use the given key version."
  }

  assert {
    condition     = azurerm_servicebus_namespace.primary[0].customer_managed_key[0].identity_id == "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.ManagedIdentity/userAssignedIdentities/uai-cmk"
    error_message = "The namespace must read the key through the given identity."
  }

  assert {
    condition     = contains(azurerm_servicebus_namespace.primary[0].identity[0].identity_ids, "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.ManagedIdentity/userAssignedIdentities/uai-cmk")
    error_message = "The given identity must be attached to the namespace."
  }

  assert {
    condition     = length(azurerm_key_vault_key.main) == 0 && length(azurerm_user_assigned_identity.identity) == 0 && length(azurerm_role_assignment.identity_assigned) == 0 && length(azurerm_role_assignment.system_assigned_cmk) == 0 && length(azurerm_servicebus_namespace_customer_managed_key.main) == 0
    error_message = "customer_managed_key must not create a key, identity, role assignment or separate CMK resource."
  }
}

# Without key_version the namespaces follow the newest key version.
run "customer_managed_key_versionless" {
  command = plan

  override_data {
    target = data.azurerm_key_vault_key.cmk[0]
    values = {
      versionless_id = "https://kv-app-test.vault.azure.net/keys/cmk-app"
    }
  }

  variables {
    sku                          = "Premium"
    capacity                     = 1
    premium_messaging_partitions = 1
    key_vault_id                 = null
    customer_managed_key = {
      key_vault_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.KeyVault/vaults/kv-app-test"
      key_name              = "cmk-app"
      user_assigned_identity = {
        resource_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.ManagedIdentity/userAssignedIdentities/uai-cmk"
      }
    }
  }

  assert {
    condition     = azurerm_servicebus_namespace.primary[0].customer_managed_key[0].key_vault_key_id == "https://kv-app-test.vault.azure.net/keys/cmk-app"
    error_message = "Without key_version the namespace must use the versionless key ID."
  }
}

run "customer_managed_key_needs_premium" {
  command = plan

  variables {
    customer_managed_key = {
      key_vault_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.KeyVault/vaults/kv-app-test"
      key_name              = "cmk-app"
      user_assigned_identity = {
        resource_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.ManagedIdentity/userAssignedIdentities/uai-cmk"
      }
    }
  }

  expect_failures = [var.customer_managed_key]
}

# A ReadOnly lock blocks listKeys, which the provider calls to read the
# authorization rule keys, so it is rejected.
run "lock_read_only_rejected" {
  command = plan

  variables {
    lock = { kind = "ReadOnly" }
  }

  expect_failures = [var.lock]
}

# No secondary role assignments without Geo-DR.
run "role_assignments_primary_only" {
  command = plan

  variables {
    role_assignments = {
      receiver = {
        role_definition_id_or_name = "Azure Service Bus Data Receiver"
        principal_id               = "11111111-1111-1111-1111-111111111111"
      }
    }
  }

  assert {
    condition     = length(azurerm_role_assignment.this) == 1 && length(azurerm_role_assignment.secondary) == 0
    error_message = "Without Geo-DR only the primary namespace gets role assignments."
  }
}
