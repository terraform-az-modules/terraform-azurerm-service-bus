provider "azurerm" {
  features {}
}
data "azurerm_client_config" "current_client_config" {}
##-----------------------------------------------------------------------------
## Resources
##-----------------------------------------------------------------------------

locals {
  name        = "app"
  environment = "test"
  location    = "centralindia"
  label_order = ["name", "environment", "location"]
}

##-----------------------------------------------------------------------------
## Resource Group
##-----------------------------------------------------------------------------

module "resource_group" {
  source                   = "terraform-az-modules/resource-group/azurerm"
  version                  = "1.0.4"
  name                     = local.name
  environment              = local.environment
  label_order              = local.label_order
  location                 = local.location
  resource_position_prefix = false
}

##-----------------------------------------------------------------------------
## Vnet
##-----------------------------------------------------------------------------

module "vnet" {
  source              = "terraform-az-modules/vnet/azurerm"
  version             = "1.0.4"
  name                = local.name
  environment         = local.environment
  label_order         = local.label_order
  resource_group_name = module.resource_group.resource_group_name
  location            = module.resource_group.resource_group_location
  address_spaces      = ["10.0.0.0/16"]
}

##-----------------------------------------------------------------------------
## Subnet
##-----------------------------------------------------------------------------

module "subnet" {
  source               = "terraform-az-modules/subnet/azurerm"
  version              = "1.0.4"
  environment          = local.environment
  resource_group_name  = module.resource_group.resource_group_name
  location             = module.resource_group.resource_group_location
  virtual_network_name = module.vnet.vnet_name

  subnets = [
    {
      name              = "subnet1"
      subnet_prefixes   = ["10.0.1.0/24"]
      service_endpoints = ["Microsoft.ServiceBus"]
    }
  ]

  # route_table
  enable_route_table = false
}

##-----------------------------------------------------------------------------
## Log Analytics
##-----------------------------------------------------------------------------

module "log-analytics" {
  source                      = "terraform-az-modules/log-analytics/azurerm"
  version                     = "2.1.1"
  name                        = local.name
  environment                 = local.environment
  label_order                 = local.label_order
  log_analytics_workspace_sku = "PerGB2018"
  resource_group_name         = module.resource_group.resource_group_name
  location                    = module.resource_group.resource_group_location
}

# ------------------------------------------------------------------------------
# Private DNS Zone
# ------------------------------------------------------------------------------
module "private_dns_zone" {
  source              = "terraform-az-modules/private-dns/azurerm"
  version             = "1.0.8"
  name                = local.name
  environment         = local.environment
  resource_group_name = module.resource_group.resource_group_name
  label_order         = local.label_order
  private_dns_config = [
    {
      resource_type = "key_vault"
      vnet_ids      = [module.vnet.vnet_id]
    },
    {
      resource_type = "service_bus"
      vnet_ids      = [module.vnet.vnet_id]
    }
  ]
}

# ------------------------------------------------------------------------------
# Key Vault
# ------------------------------------------------------------------------------
module "vault" {
  source                        = "terraform-az-modules/key-vault/azurerm"
  version                       = "3.2.1"
  name                          = local.name
  environment                   = local.environment
  label_order                   = local.label_order
  resource_group_name           = module.resource_group.resource_group_name
  location                      = module.resource_group.resource_group_location
  subnet_id                     = module.subnet.subnet_ids.subnet1
  public_network_access_enabled = false
  sku_name                      = "premium"
  private_dns_zone_ids          = module.private_dns_zone.private_dns_zone_ids.key_vault
  soft_delete_retention_days    = 7
  network_acls = {
    bypass         = "AzureServices"
    default_action = "Deny"
  }
  reader_objects_ids = {
    "Key Vault Administrator" = {
      role_definition_name = "Key Vault Administrator"
      principal_id         = data.azurerm_client_config.current_client_config.object_id
    }
  }
  diagnostic_setting_enable  = true
  log_analytics_workspace_id = module.log-analytics.workspace_id
}

##----------------------------------------------------------------------------
## ServiceBus
##------------------------------------------------------------------------

module "service_bus" {
  source = "../.."

  name                         = local.name
  environment                  = local.environment
  resource_group_name          = module.resource_group.resource_group_name
  location                     = module.resource_group.resource_group_location
  resource_position_prefix     = true
  sku                          = "Premium"
  capacity                     = 1
  premium_messaging_partitions = 1

  # Customer managed key with the namespace's system assigned identity.
  # The disaster-recovery example shows the UserAssigned variant.
  encryption        = true
  cmk_identity_type = "SystemAssigned"
  key_vault_id      = module.vault.id

  network_rule_set = {
    default_action                = "Deny"
    public_network_access_enabled = false
    trusted_services_allowed      = true
    network_rules = [
      {
        subnet_id = module.subnet.subnet_ids.subnet1
      }
    ]
  }

  authorization_rules = [
    {
      name   = "namespace_listen"
      rights = ["listen"]
    }
  ]

  queues = [
    {
      name = "queue1"
      authorization_rules = [
        {
          name   = "queue1_ar"
          rights = ["listen", "send"]
        }
      ]
    }
  ]

  topics = [
    {
      name = "topic1"
      subscriptions = [
        {
          name               = "subs1"
          forward_to         = "queue1"
          max_delivery_count = 1
        },
        {
          name = "orders"
          rules = [
            {
              name       = "red_orders"
              sql_filter = "color = 'red'"
            },
            {
              name = "eu_orders"
              correlation_filter = {
                label      = "orders"
                properties = { region = "eu" }
              }
            }
          ]
        }
      ]
      authorization_rules = [
        {
          name   = "topic1_ar"
          rights = ["listen", "send"]
        }
      ]
    }
  ]

  # Standard interfaces
  lock = {
    kind = "CanNotDelete"
  }

  role_assignments = {
    current_client_receiver = {
      role_definition_id_or_name = "Azure Service Bus Data Receiver"
      principal_id               = data.azurerm_client_config.current_client_config.object_id
    }
  }

  diagnostic_settings = {
    law = {
      workspace_resource_id = module.log-analytics.workspace_id
    }
  }

  private_endpoints = {
    subnet1 = {
      subnet_resource_id            = module.subnet.subnet_ids.subnet1
      private_dns_zone_resource_ids = [module.private_dns_zone.private_dns_zone_ids.service_bus]
    }
  }
}
