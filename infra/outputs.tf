# Outputs para MySQL en AKS

# Información del grupo de recursos
output "resource_group_name" {
  description = "Nombre del grupo de recursos"
  value       = azurerm_resource_group.mysql_rg.name
}

output "resource_group_location" {
  description = "Ubicación del grupo de recursos"
  value       = azurerm_resource_group.mysql_rg.location
}

# Información de AKS
output "aks_cluster_name" {
  description = "Nombre del cluster AKS"
  value       = azurerm_kubernetes_cluster.mysql_aks.name
}

output "aks_cluster_id" {
  description = "ID del cluster AKS"
  value       = azurerm_kubernetes_cluster.mysql_aks.id
}

output "aks_cluster_fqdn" {
  description = "FQDN del cluster AKS"
  value       = azurerm_kubernetes_cluster.mysql_aks.fqdn
}

output "aks_cluster_private_fqdn" {
  description = "FQDN privado del cluster AKS"
  value       = azurerm_kubernetes_cluster.mysql_aks.private_fqdn
}

output "aks_cluster_portal_fqdn" {
  description = "FQDN del portal del cluster AKS"
  value       = azurerm_kubernetes_cluster.mysql_aks.portal_fqdn
}

# Información de la red
output "virtual_network_name" {
  description = "Nombre de la red virtual"
  value       = azurerm_virtual_network.mysql_vnet.name
}

output "virtual_network_id" {
  description = "ID de la red virtual"
  value       = azurerm_virtual_network.mysql_vnet.id
}

output "subnet_id" {
  description = "ID de la subnet"
  value       = azurerm_subnet.mysql_subnet.id
}

# Información de Azure Database for MySQL
output "mysql_server_name" {
  description = "Nombre del servidor MySQL"
  value       = var.create_mysql_db ? azurerm_mysql_flexible_server.mysql_db[0].name : null
}

output "mysql_server_fqdn" {
  description = "FQDN del servidor MySQL"
  value       = var.create_mysql_db ? azurerm_mysql_flexible_server.mysql_db[0].fqdn : null
}

output "mysql_database_name" {
  description = "Nombre de la base de datos MySQL"
  value       = var.create_mysql_db ? azurerm_mysql_flexible_database.mysql_database[0].name : null
}

output "mysql_connection_string" {
  description = "Cadena de conexión de MySQL"
  value       = var.create_mysql_db ? "Server=${azurerm_mysql_flexible_server.mysql_db[0].fqdn};Database=${azurerm_mysql_flexible_database.mysql_database[0].name};Uid=${var.mysql_admin_username};Pwd=${var.mysql_admin_password};" : null
  sensitive   = true
}

# Información de monitoreo
output "log_analytics_workspace_name" {
  description = "Nombre del workspace de Log Analytics"
  value       = azurerm_log_analytics_workspace.mysql_logs.name
}

output "log_analytics_workspace_id" {
  description = "ID del workspace de Log Analytics"
  value       = azurerm_log_analytics_workspace.mysql_logs.id
}

output "log_analytics_workspace_primary_shared_key" {
  description = "Clave primaria del workspace de Log Analytics"
  value       = azurerm_log_analytics_workspace.mysql_logs.primary_shared_key
  sensitive   = true
}

# Información de almacenamiento
output "storage_account_name" {
  description = "Nombre del Storage Account"
  value       = azurerm_storage_account.mysql_storage.name
}

output "storage_account_id" {
  description = "ID del Storage Account"
  value       = azurerm_storage_account.mysql_storage.id
}

output "storage_account_primary_access_key" {
  description = "Clave de acceso primaria del Storage Account"
  value       = azurerm_storage_account.mysql_storage.primary_access_key
  sensitive   = true
}

# Información de Key Vault
output "key_vault_name" {
  description = "Nombre del Key Vault"
  value       = azurerm_key_vault.mysql_kv.name
}

output "key_vault_id" {
  description = "ID del Key Vault"
  value       = azurerm_key_vault.mysql_kv.id
}

output "key_vault_uri" {
  description = "URI del Key Vault"
  value       = azurerm_key_vault.mysql_kv.vault_uri
}

# Comandos útiles
output "useful_commands" {
  description = "Comandos útiles para gestionar el cluster"
  value = {
    get_credentials = "az aks get-credentials --resource-group ${azurerm_resource_group.mysql_rg.name} --name ${azurerm_kubernetes_cluster.mysql_aks.name}"
    kubectl_config = "kubectl config use-context ${azurerm_kubernetes_cluster.mysql_aks.name}"
    deploy_mysql = "kubectl apply -f k8s/"
    verify_deployment = "kubectl get pods -n mysql"
    check_logs = "kubectl logs -n mysql -l app=mysql"
    scale_mysql = "kubectl scale deployment mysql --replicas=3 -n mysql"
    port_forward = "kubectl port-forward svc/mysql 3306:3306 -n mysql"
    connect_mysql = "mysql -h localhost -P 3306 -u root -p"
  }
}

# Información de configuración
output "configuration_summary" {
  description = "Resumen de la configuración"
  value = {
    project_name = var.project_name
    environment = var.environment
    location = var.location
    kubernetes_version = var.kubernetes_version
    mysql_replicas = var.mysql_replicas
    mysql_node_size = var.mysql_node_size
    mysql_disk_size = var.mysql_disk_size
    mysql_version = var.mysql_version
    mysql_high_availability = var.mysql_high_availability
    mysql_backup_enabled = var.mysql_backup_enabled
    mysql_ssl_enabled = var.mysql_ssl_enabled
    mysql_encryption_enabled = var.mysql_encryption_enabled
  }
}
