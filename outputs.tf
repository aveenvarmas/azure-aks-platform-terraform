output "resource_group_name" {
  description = "Name of the platform resource group."
  value       = azurerm_resource_group.platform.name
}

output "aks_cluster_name" {
  description = "Name of the AKS cluster. Use with az aks get-credentials."
  value       = azurerm_kubernetes_cluster.platform.name
}

output "aks_oidc_issuer_url" {
  description = "OIDC issuer URL, needed when creating workload identity federated credentials."
  value       = azurerm_kubernetes_cluster.platform.oidc_issuer_url
}

output "acr_login_server" {
  description = "Container registry login server, for example myregistry.azurecr.io."
  value       = azurerm_container_registry.platform.login_server
}

output "key_vault_name" {
  description = "Name of the platform Key Vault."
  value       = azurerm_key_vault.platform.name
}

output "log_analytics_workspace_id" {
  description = "Resource ID of the Log Analytics workspace."
  value       = azurerm_log_analytics_workspace.platform.id
}

output "user_node_pool_name" {
  description = "Name of the user node pool application workloads schedule onto."
  value       = azurerm_kubernetes_cluster_node_pool.user.name
}
