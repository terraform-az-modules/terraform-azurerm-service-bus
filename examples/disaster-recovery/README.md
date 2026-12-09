<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
|------|---------|
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.10.0 |
| <a name="requirement_azurerm"></a> [azurerm](#requirement\_azurerm) | >= 4.31.0 |

## Providers

| Name | Version |
|------|---------|
| <a name="provider_azurerm"></a> [azurerm](#provider\_azurerm) | >= 4.31.0 |

## Modules

| Name | Source | Version |
|------|--------|---------|
| <a name="module_log-analytics"></a> [log-analytics](#module\_log-analytics) | terraform-az-modules/log-analytics/azurerm | 2.1.1 |
| <a name="module_private_dns_zone"></a> [private\_dns\_zone](#module\_private\_dns\_zone) | terraform-az-modules/private-dns/azurerm | 1.0.8 |
| <a name="module_resource_group"></a> [resource\_group](#module\_resource\_group) | terraform-az-modules/resource-group/azurerm | 1.0.4 |
| <a name="module_service_bus"></a> [service\_bus](#module\_service\_bus) | ../.. | n/a |
| <a name="module_subnet"></a> [subnet](#module\_subnet) | terraform-az-modules/subnet/azurerm | 1.0.4 |
| <a name="module_vault"></a> [vault](#module\_vault) | terraform-az-modules/key-vault/azurerm | 3.2.1 |
| <a name="module_vnet"></a> [vnet](#module\_vnet) | terraform-az-modules/vnet/azurerm | 1.0.4 |

## Resources

| Name | Type |
|------|------|
| [azurerm_client_config.current_client_config](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/data-sources/client_config) | data source |

## Inputs

No inputs.

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_servicebus_disaster_recovery_id"></a> [servicebus\_disaster\_recovery\_id](#output\_servicebus\_disaster\_recovery\_id) | The ID of the Disaster Recovery of Namespace. |
| <a name="output_servicebus_namespace_name"></a> [servicebus\_namespace\_name](#output\_servicebus\_namespace\_name) | The Name of ServiceBus Namespace. |
| <a name="output_servicebus_queue"></a> [servicebus\_queue](#output\_servicebus\_queue) | The Queue of ServiceBus. |
| <a name="output_servicebus_queue_auth_rule"></a> [servicebus\_queue\_auth\_rule](#output\_servicebus\_queue\_auth\_rule) | The Authorization Rule for Queue of ServiceBus. |
| <a name="output_servicebus_secondary_namespace_name"></a> [servicebus\_secondary\_namespace\_name](#output\_servicebus\_secondary\_namespace\_name) | The Name of ServiceBus Namespace. |
| <a name="output_servicebus_subscription"></a> [servicebus\_subscription](#output\_servicebus\_subscription) | The Subscription for topic of ServiceBus. |
| <a name="output_servicebus_topics"></a> [servicebus\_topics](#output\_servicebus\_topics) | The Topic of ServiceBus. |
| <a name="output_servicebus_topics_auth_rule"></a> [servicebus\_topics\_auth\_rule](#output\_servicebus\_topics\_auth\_rule) | The Authorization Rule for Topic of ServiceBus. |
<!-- END_TF_DOCS -->
