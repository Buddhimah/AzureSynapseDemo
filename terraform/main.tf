terraform {
  required_version = ">= 1.5.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }
}

provider "azurerm" {
  features {}
  subscription_id = "ec18efd3-9d9a-44da-bf04-c632dba99f30"
}

# -----------------------------
# Resource Group
# -----------------------------

resource "azurerm_resource_group" "rg" {
  name     = "${var.prefix}-rg"
  location = var.location
}

# -----------------------------
# Storage Account (ADLS Gen2)
# -----------------------------

resource "azurerm_storage_account" "sa" {
  name                     = replace("${var.prefix}sa", "-", "")
  resource_group_name      = azurerm_resource_group.rg.name
  location                 = azurerm_resource_group.rg.location
  account_tier             = "Standard"
  account_replication_type = "LRS"

  # Needed for Data Lake Gen2
  account_kind = "StorageV2"

  # Enable hierarchical namespace -> ADLS Gen2
  is_hns_enabled = true

  min_tls_version = "TLS1_2"
}

resource "azurerm_storage_data_lake_gen2_filesystem" "fs" {
  name               = "synapsefs"
  storage_account_id = azurerm_storage_account.sa.id
}

# -----------------------------
# Synapse Workspace
# -----------------------------
# Note: Synapse requires a separate managed resource group

resource "azurerm_synapse_workspace" "syn" {
  name                                 = "${var.prefix}-ws"
  resource_group_name                  = azurerm_resource_group.rg.name
  location                             = azurerm_resource_group.rg.location
  managed_resource_group_name          = "${var.prefix}-syn-managed-rg"
  sql_administrator_login              = var.sql_admin_login
  sql_administrator_login_password     = var.sql_admin_password
  storage_data_lake_gen2_filesystem_id = azurerm_storage_data_lake_gen2_filesystem.fs.id

  identity {
    type = "SystemAssigned"
  }

  tags = {
    env = "demo"
  }
}

# -----------------------------
# Allow your IP to connect
# -----------------------------

resource "azurerm_synapse_firewall_rule" "client_ip" {
  name                 = "allow-client-ip"
  synapse_workspace_id = azurerm_synapse_workspace.syn.id
  start_ip_address     = var.client_ip
  end_ip_address       = var.client_ip
}

# (Optional) Allow Azure services
resource "azurerm_synapse_firewall_rule" "allow_azure" {
  name                 = "AllowAllWindowsAzureIps"
  synapse_workspace_id = azurerm_synapse_workspace.syn.id
  start_ip_address     = "0.0.0.0"
  end_ip_address       = "0.0.0.0"
}

# -----------------------------
# Dedicated SQL Pool (cheapest DWU)
# -----------------------------
# This is what you'll use for the "dedicated SQL pool" tasks.
# SKU DW100c is the smallest/cheapest. You can pause it in Portal
# when not in use to save cost.

resource "azurerm_synapse_sql_pool" "dedicated_pool" {
  name                 = "sqldw_demo"
  synapse_workspace_id = azurerm_synapse_workspace.syn.id
  sku_name             = "DW100c" # smallest compute

  # NEW: required by current azurerm provider
  # LRS is the cheapest (locally redundant storage)
  storage_account_type = "LRS"
  geo_backup_policy_enabled  = false  # ✅ must be false with LRS

  create_mode = "Default"

  tags = {
    env = "demo"
  }
}


resource "azurerm_synapse_spark_pool" "spark_pool" {
  name                 = "buddhimaspark"
  synapse_workspace_id = azurerm_synapse_workspace.syn.id

  # Cheapest common option shown in examples: MemoryOptimized + Small :contentReference[oaicite:8]{index=8}
  node_size_family = "MemoryOptimized"
  node_size        = "Small"

  # Keep it minimal. (If your tenant enforces a higher minimum, bump this.)
  node_count = 3

  # Auto-pause to reduce cost when idle (Spark compute stops after idle TTL).
  auto_pause {
    delay_in_minutes = 15
  }

  # Optional: set Spark version if you need determinism
  spark_version = "3.4"

  tags = {
    env = "demo"
  }
}