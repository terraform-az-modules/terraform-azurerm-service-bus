##-----------------------------------------------------------------------------
## Data
##-----------------------------------------------------------------------------

data "azurerm_key_vault_key" "cmk" {
  count        = var.enabled && var.customer_managed_key != null ? 1 : 0
  name         = var.customer_managed_key.key_name
  key_vault_id = var.customer_managed_key.key_vault_resource_id
}
