##-----------------------------------------------------------------------------
## Deprecated variables. They keep working; each one is removed in the next
## major release. Use the input named in the description.
##-----------------------------------------------------------------------------

variable "enable_diagnostic" {
  type        = bool
  default     = false
  description = "DEPRECATED: use `diagnostic_settings`. Creates one diagnostic setting on each namespace (primary, and secondary with Geo-DR) sending to the destinations below. Removed in the next major release."
}

variable "storage_account_id" {
  type        = string
  default     = null
  description = "DEPRECATED: use `diagnostic_settings[*].storage_account_resource_id`. Storage Account for the settings created by `enable_diagnostic`. Removed in the next major release."
}

variable "log_analytics_workspace_id" {
  type        = string
  default     = null
  description = "DEPRECATED: use `diagnostic_settings[*].workspace_resource_id`. Log Analytics workspace for the settings created by `enable_diagnostic`. Removed in the next major release."
}

variable "eventhub_name" {
  type        = string
  default     = null
  description = "DEPRECATED: use `diagnostic_settings[*].event_hub_name`. Event Hub name for the Service Bus diagnostic settings created by `enable_diagnostic`. Removed in the next major release."
}

variable "eventhub_authorization_rule_id" {
  type        = string
  default     = null
  description = "DEPRECATED: use `diagnostic_settings[*].event_hub_authorization_rule_resource_id`. Event Hub authorization rule ID for the Service Bus diagnostic settings created by `enable_diagnostic`. Removed in the next major release."
}

variable "log_enabled" {
  type        = bool
  default     = true
  description = "DEPRECATED: use `diagnostic_settings[*].log_groups`. Send the `allLogs` category group in the settings created by `enable_diagnostic`. Removed in the next major release."
}

variable "metric_enabled" {
  type        = bool
  default     = true
  description = "DEPRECATED: use `diagnostic_settings[*].metric_categories`. Send `AllMetrics` in the settings created by `enable_diagnostic`. Removed in the next major release."
}
