##-----------------------------------------------------------------------------
## Outputs
##-----------------------------------------------------------------------------

output "servicebus_namespace_name" {
  description = "The Name of ServiceBus Namespace."
  value       = module.service_bus.servicebus_primary_namespace_name
}

output "servicebus_queue_id" {
  description = "The Queue of ServiceBus."
  value       = module.service_bus.servicebus_queue
}

output "servicebus_queue_auth_rule" {
  description = "The Authorization Rule for Queue of ServiceBus."
  value       = module.service_bus.servicebus_queue_authorization
  sensitive   = true
}

output "servicebus_topics_id" {
  description = "The Topic of ServiceBus."
  value       = module.service_bus.servicebus_topic
}

output "servicebus_topics_auth_rule" {
  description = "The Authorization Rule for Topic of ServiceBus."
  value       = module.service_bus.servicebus_topic_authorization
  sensitive   = true
}

output "servicebus_subscriptions_id" {
  description = "The Subscription for topic of ServiceBus."
  value       = module.service_bus.servicebus_subscription
}

output "servicebus_namespace_id" {
  description = "The ID of the Service Bus namespace."
  value       = module.service_bus.resource_id
}

output "servicebus_private_endpoints" {
  description = "The private endpoints of the Service Bus namespace."
  value       = module.service_bus.private_endpoints
}

output "servicebus_subscription_rules" {
  description = "The subscription rules of ServiceBus."
  value       = module.service_bus.servicebus_subscription_rule
}
