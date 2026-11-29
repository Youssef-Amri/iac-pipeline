terraform {
  required_version = ">= 1.5"
  required_providers {
    azurerm = { source = "hashicorp/azurerm", version = "~> 4.0" }
    http    = { source = "hashicorp/http", version = "~> 3.4" }
    local   = { source = "hashicorp/local", version = "~> 2.5" }
  }
}

# Identifiants lus depuis les variables ARM_* (~/.azure-sp.env)
provider "azurerm" {
  features {}
  resource_provider_registrations = "none"
}
