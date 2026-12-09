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

# Only the required inputs: encryption defaults to true, so key_vault_id is
# needed. Before the validation this failed later at plan with
# "scope is required" on the key vault role assignment.
run "required_inputs_only" {
  command = plan

  variables {
    key_vault_id = null
  }

  expect_failures = [var.key_vault_id]
}

run "disaster_recovery_needs_premium" {
  command = plan

  variables {
    enable_disaster_recovery_config = true
  }

  expect_failures = [var.enable_disaster_recovery_config]
}

run "capacity_must_match_sku" {
  command = plan

  variables {
    capacity = 1
  }

  expect_failures = [var.capacity]
}

run "private_endpoints_need_premium" {
  command = plan

  variables {
    private_endpoints = {
      pe1 = {
        subnet_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.Network/virtualNetworks/vnet-app-test/subnets/snet-pe"
      }
    }
  }

  expect_failures = [var.private_endpoints]
}

run "subscription_rule_needs_one_filter" {
  command = plan

  variables {
    encryption = false
    topics = [{
      name = "topic1"
      subscriptions = [{
        name  = "subs1"
        rules = [{ name = "no_filter" }]
      }]
    }]
  }

  expect_failures = [var.topics]
}

run "standard_outputs" {
  command = plan

  variables {
    encryption = false
  }

  assert {
    condition     = length(azurerm_management_lock.this) == 0 && length(azurerm_role_assignment.this) == 0 && length(azurerm_monitor_diagnostic_setting.this) == 0 && length(azurerm_private_endpoint.this) == 0
    error_message = "No lock, role assignment, diagnostic setting or private endpoint by default."
  }

  assert {
    condition     = output.name == azurerm_servicebus_namespace.primary[0].name
    error_message = "Output name should be the primary namespace name."
  }
}
