mock_provider "azurerm" {}

variables {
  name                = "app"
  environment         = "test"
  resource_group_name = "rg-app-test"
  location            = "centralindia"
  # encryption defaults to true, which needs a key vault.
  key_vault_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.KeyVault/vaults/kv-app-test"
}

run "defaults" {
  command = plan

  assert {
    condition     = length(azurerm_servicebus_namespace.primary) == 1 && length(azurerm_servicebus_namespace.secondary) == 0
    error_message = "One primary namespace and no secondary namespace are expected."
  }

  assert {
    condition     = azurerm_servicebus_namespace.primary[0].sku == "Standard"
    error_message = "Default SKU should be Standard."
  }

  assert {
    condition     = azurerm_servicebus_namespace.primary[0].local_auth_enabled == false && azurerm_servicebus_namespace.primary[0].public_network_access_enabled == false
    error_message = "Local auth and public network access should be off by default."
  }

  assert {
    condition     = azurerm_servicebus_namespace.primary[0].minimum_tls_version == "1.2"
    error_message = "Minimum TLS version should default to 1.2."
  }

  assert {
    condition     = length(azurerm_monitor_diagnostic_setting.primary_diag) == 0 && length(azurerm_servicebus_namespace_disaster_recovery_config.main) == 0
    error_message = "Diagnostics and disaster recovery should be off by default."
  }
}

run "encryption_off" {
  command = plan

  variables {
    key_vault_id = null
    encryption   = false
  }

  assert {
    condition     = length(azurerm_key_vault_key.main) == 0 && length(azurerm_user_assigned_identity.identity) == 0
    error_message = "No key or identity should be created with encryption off."
  }

  assert {
    condition     = azurerm_servicebus_namespace.primary[0].identity[0].type == "SystemAssigned"
    error_message = "Namespace identity should be SystemAssigned with encryption off."
  }
}

run "disabled" {
  command = plan

  variables {
    enabled = false
    queues  = [{ name = "queue1" }]
    topics  = [{ name = "topic1", subscriptions = [{ name = "subs1" }] }]
  }

  assert {
    condition     = length(azurerm_servicebus_namespace.primary) == 0 && length(azurerm_servicebus_queue.main) == 0 && length(azurerm_servicebus_topic.main) == 0
    error_message = "No resources should be created when enabled is false."
  }

  assert {
    condition     = output.servicebus_primary_namespace_id == null && output.servicebus_secondary_namespace_id == null
    error_message = "Namespace outputs should be null when enabled is false."
  }
}
