output "synapse_workspace_name" {
  value = azurerm_synapse_workspace.syn.name
}

output "synapse_workspace_endpoint" {
  value = azurerm_synapse_workspace.syn.connectivity_endpoints
}

output "storage_account_name" {
  value = azurerm_storage_account.sa.name
}

output "sql_pool_name" {
  value = azurerm_synapse_sql_pool.dedicated_pool.name
}
