##-----------------------------------------------------------------------------
## Locals
##-----------------------------------------------------------------------------
locals {
  name = var.custom_name != null ? var.custom_name : module.labels.id

  cmk_user_assigned   = var.enabled && var.encryption && var.cmk_identity_type == "UserAssigned"
  cmk_system_assigned = var.enabled && var.encryption && var.sku == "Premium" && var.cmk_identity_type == "SystemAssigned"

  # Known at plan time, so it can drive the identity type.
  has_user_assigned_identity = local.cmk_user_assigned || length(var.managed_identities.user_assigned_resource_ids) > 0
  user_assigned_identity_ids = concat(
    local.cmk_user_assigned ? [azurerm_user_assigned_identity.identity[0].id] : [],
    tolist(var.managed_identities.user_assigned_resource_ids),
  )

  # Namespaces this module creates. The keys are static so for_each over them
  # is known at plan time; look the resource up with local.namespace_ids.
  namespace_keys = var.enabled ? concat(["primary"], var.enable_disaster_recovery_config ? ["secondary"] : []) : []
  namespace_ids = merge(
    { for n in azurerm_servicebus_namespace.primary : "primary" => n.id },
    { for n in azurerm_servicebus_namespace.secondary : "secondary" => n.id },
  )
  namespace_names = merge(
    { for n in azurerm_servicebus_namespace.primary : "primary" => n.name },
    { for n in azurerm_servicebus_namespace.secondary : "secondary" => n.name },
  )
  namespace_principal_ids = merge(
    { for n in azurerm_servicebus_namespace.primary : "primary" => n.identity[0].principal_id },
    { for n in azurerm_servicebus_namespace.secondary : "secondary" => n.identity[0].principal_id },
  )

  role_definition_resource_substring = "/providers/Microsoft.Authorization/roleDefinitions"

  authorization_rules = [
    for rule in var.authorization_rules : merge({
      name   = ""
      rights = []
    }, rule)
  ]

  topics = [
    for topic in var.topics : merge({
      status               = "Active"
      express_enabled      = false
      partitioning_enabled = false
      authorization_rules  = []
      subscriptions        = []
    }, topic)
  ]

  topic_authorization_rules = flatten([
    for topic in local.topics : [
      for rule in topic.authorization_rules : merge({
        name   = ""
        rights = []
        }, rule, {
        topic_name = topic.name
      })
    ]
  ])

  topic_subscriptions = flatten([
    for topic in local.topics : [
      for subscription in topic.subscriptions :
      merge(subscription, {
        topic_name = topic.name
      })
    ]
  ])

  topic_subscription_rules = flatten([
    for subscription in local.topic_subscriptions : [
      for rule in subscription.rules : merge(rule, {
        topic_name        = subscription.topic_name
        subscription_name = subscription.name
      })
    ]
  ])

  queues = [
    for queue in var.queues : merge({
      enable_duplicate_detection = false
      enable_session             = false
      max_delivery_count         = 10
      status                     = "Active"
      partitioning_enabled       = false
      express_enabled            = false
      authorization_rules        = []
    }, queue)
  ]

  queue_authorization_rules = flatten([
    for queue in local.queues : [
      for rule in queue.authorization_rules : merge(rule, {
        queue_name = queue.name
      })
    ]
  ])
}
