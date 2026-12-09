provider "azurerm" {
  features {}
}

##-----------------------------------------------------------------------------
## Resource Group
##-----------------------------------------------------------------------------
module "resource_group" {
  source      = "terraform-az-modules/resource-group/azurerm"
  version     = "1.0.4"
  name        = "app"
  environment = "test"
  location    = "centralindia"
  label_order = ["name", "environment", "location"]
}

##-----------------------------------------------------------------------------
## Service Bus: Standard namespace with one queue and one topic.
## Standard SKU has no customer managed key support, so encryption is off.
##-----------------------------------------------------------------------------
module "service-bus" {
  source              = "../../"
  name                = "app"
  environment         = "test"
  resource_group_name = module.resource_group.resource_group_name
  location            = module.resource_group.resource_group_location
  sku                 = "Standard"
  encryption          = false

  queues = [
    {
      name = "queue1"
    }
  ]

  topics = [
    {
      name = "topic1"
      subscriptions = [
        {
          name = "subs1"
        }
      ]
    }
  ]
}
