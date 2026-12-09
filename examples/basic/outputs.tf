output "servicebus_namespace_id" {
  description = "The ID of the Service Bus namespace."
  value       = module.service-bus.servicebus_primary_namespace_id
}

output "servicebus_namespace_name" {
  description = "The name of the Service Bus namespace."
  value       = module.service-bus.servicebus_primary_namespace_name
}

output "servicebus_queue" {
  description = "The Service Bus queues."
  value       = module.service-bus.servicebus_queue
}

output "servicebus_topic" {
  description = "The Service Bus topics."
  value       = module.service-bus.servicebus_topic
}
