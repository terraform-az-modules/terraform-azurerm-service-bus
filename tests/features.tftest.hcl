mock_provider "azurerm" {
  mock_resource "azurerm_servicebus_namespace" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app-test/providers/Microsoft.ServiceBus/namespaces/app-test-ns-servicebus"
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
  command = plan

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
}

run "premium_user_assigned_cmk" {
  command = plan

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
