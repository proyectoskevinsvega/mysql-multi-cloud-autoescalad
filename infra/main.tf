# Configuración de Terraform para MySQL en AKS
# Este archivo crea la infraestructura completa para MySQL con autoescalado

terraform {
  required_version = ">= 1.0"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.0"
    }
  }
}

# Configurar el proveedor de Azure
provider "azurerm" {
  features {}
}

# Generar un sufijo aleatorio para nombres únicos
resource "random_string" "suffix" {
  length  = 6
  special = false
  upper   = false
}

# Grupo de recursos
resource "azurerm_resource_group" "mysql_rg" {
  name     = "${var.project_name}-${var.environment}-rg"
  location = var.location

  tags = {
    Environment = var.environment
    Project     = var.project_name
    Database    = "MySQL"
    ManagedBy   = "Terraform"
  }
}

# Red virtual
resource "azurerm_virtual_network" "mysql_vnet" {
  name                = "${var.project_name}-${var.environment}-vnet"
  address_space       = ["10.0.0.0/16"]
  location            = azurerm_resource_group.mysql_rg.location
  resource_group_name = azurerm_resource_group.mysql_rg.name

  tags = {
    Environment = var.environment
    Project     = var.project_name
    Database    = "MySQL"
  }
}

# Subnet para AKS
resource "azurerm_subnet" "mysql_subnet" {
  name                 = "${var.project_name}-${var.environment}-subnet"
  resource_group_name  = azurerm_resource_group.mysql_rg.name
  virtual_network_name = azurerm_virtual_network.mysql_vnet.name
  address_prefixes     = ["10.0.1.0/24"]
}

# Subnet para MySQL (si se usa Azure Database for MySQL)
resource "azurerm_subnet" "mysql_db_subnet" {
  count                = var.create_mysql_db ? 1 : 0
  name                 = "${var.project_name}-${var.environment}-db-subnet"
  resource_group_name  = azurerm_resource_group.mysql_rg.name
  virtual_network_name = azurerm_virtual_network.mysql_vnet.name
  address_prefixes     = ["10.0.2.0/24"]
}

# Service Principal para AKS
resource "azurerm_user_assigned_identity" "mysql_identity" {
  name                = "${var.project_name}-${var.environment}-identity"
  resource_group_name = azurerm_resource_group.mysql_rg.name
  location            = azurerm_resource_group.mysql_rg.location

  tags = {
    Environment = var.environment
    Project     = var.project_name
    Database    = "MySQL"
  }
}

# AKS Cluster
resource "azurerm_kubernetes_cluster" "mysql_aks" {
  name                = "${var.project_name}-${var.environment}-aks"
  location            = azurerm_resource_group.mysql_rg.location
  resource_group_name = azurerm_resource_group.mysql_rg.name
  dns_prefix          = "${var.project_name}-${var.environment}"
  kubernetes_version  = var.kubernetes_version

  default_node_pool {
    name                = "system"
    node_count          = var.system_node_count
    vm_size             = var.system_node_size
    vnet_subnet_id      = azurerm_subnet.mysql_subnet.id
    enable_auto_scaling = true
    min_count           = 1
    max_count           = 3
    os_disk_size_gb     = 50
    os_disk_type        = "Ephemeral"
    type                = "VirtualMachineScaleSets"
    zones               = var.availability_zones
  }

  # Node pool para MySQL
  dynamic "node_pool" {
    for_each = var.create_mysql_node_pool ? [1] : []
    content {
      name                = "mysql"
      node_count          = var.mysql_node_count
      vm_size             = var.mysql_node_size
      vnet_subnet_id      = azurerm_subnet.mysql_subnet.id
      enable_auto_scaling = true
      min_count           = var.mysql_min_nodes
      max_count           = var.mysql_max_nodes
      os_disk_size_gb     = var.mysql_disk_size
      os_disk_type        = "Premium_LRS"
      type                = "VirtualMachineScaleSets"
      zones               = var.availability_zones
      node_taints         = ["mysql=true:NoSchedule"]
      node_labels = {
        "mysql" = "true"
        "database" = "mysql"
      }
    }
  }

  identity {
    type = "SystemAssigned"
  }

  network_profile {
    network_plugin    = "azure"
    load_balancer_sku = "standard"
    service_cidr      = "10.1.0.0/16"
    dns_service_ip    = "10.1.0.10"
  }

  # Configuración de RBAC
  role_based_access_control_enabled = true

  # Configuración de addons
  azure_policy_enabled = true
  oms_agent {
    enabled                    = true
    log_analytics_workspace_id = azurerm_log_analytics_workspace.mysql_logs.id
  }

  tags = {
    Environment = var.environment
    Project     = var.project_name
    Database    = "MySQL"
  }
}

# Log Analytics Workspace
resource "azurerm_log_analytics_workspace" "mysql_logs" {
  name                = "${var.project_name}-${var.environment}-logs"
  location            = azurerm_resource_group.mysql_rg.location
  resource_group_name = azurerm_resource_group.mysql_rg.name
  sku                 = "PerGB2018"
  retention_in_days   = var.log_retention_days

  tags = {
    Environment = var.environment
    Project     = var.project_name
    Database    = "MySQL"
  }
}

# Azure Database for MySQL (opcional)
resource "azurerm_mysql_flexible_server" "mysql_db" {
  count               = var.create_mysql_db ? 1 : 0
  name                = "${var.project_name}-${var.environment}-mysql"
  resource_group_name = azurerm_resource_group.mysql_rg.name
  location            = azurerm_resource_group.mysql_rg.location
  administrator_login    = var.mysql_admin_username
  administrator_password = var.mysql_admin_password
  backup_retention_days  = var.mysql_backup_retention_days
  geo_redundant_backup_enabled = var.mysql_geo_redundant_backup
  sku_name             = var.mysql_sku_name
  version               = var.mysql_version
  zone                 = var.mysql_zone

  high_availability {
    mode = var.mysql_high_availability ? "ZoneRedundant" : "Disabled"
  }

  storage {
    auto_grow_enabled  = true
    iops               = var.mysql_storage_iops
    size_gb            = var.mysql_storage_size_gb
    storage_type       = "Premium_LRS"
  }

  maintenance_window {
    day_of_week  = 0
    start_hour   = 8
    start_minute = 0
  }

  tags = {
    Environment = var.environment
    Project     = var.project_name
    Database    = "MySQL"
  }
}

# Azure Database for MySQL Database
resource "azurerm_mysql_flexible_database" "mysql_database" {
  count               = var.create_mysql_db ? 1 : 0
  name                = var.mysql_database_name
  resource_group_name = azurerm_resource_group.mysql_rg.name
  server_name         = azurerm_mysql_flexible_server.mysql_db[0].name
  charset             = "utf8"
  collation           = "utf8_unicode_ci"
}

# Azure Database for MySQL Firewall Rule
resource "azurerm_mysql_flexible_server_firewall_rule" "mysql_firewall" {
  count               = var.create_mysql_db ? 1 : 0
  name                = "AllowAzureServices"
  resource_group_name = azurerm_resource_group.mysql_rg.name
  server_name         = azurerm_mysql_flexible_server.mysql_db[0].name
  start_ip_address    = "0.0.0.0"
  end_ip_address      = "0.0.0.0"
}

# Storage Account para backups
resource "azurerm_storage_account" "mysql_storage" {
  name                     = "${var.project_name}${random_string.suffix.result}storage"
  resource_group_name      = azurerm_resource_group.mysql_rg.name
  location                 = azurerm_resource_group.mysql_rg.location
  account_tier             = "Standard"
  account_replication_type = "LRS"
  account_kind             = "StorageV2"

  blob_properties {
    delete_retention_policy {
      days = var.backup_retention_days
    }
  }

  tags = {
    Environment = var.environment
    Project     = var.project_name
    Database    = "MySQL"
  }
}

# Container para backups
resource "azurerm_storage_container" "mysql_backups" {
  name                  = "mysql-backups"
  storage_account_name  = azurerm_storage_account.mysql_storage.name
  container_access_type = "private"
}

# Key Vault para secretos
resource "azurerm_key_vault" "mysql_kv" {
  name                = "${var.project_name}-${var.environment}-kv"
  location            = azurerm_resource_group.mysql_rg.location
  resource_group_name = azurerm_resource_group.mysql_rg.name
  tenant_id           = data.azurerm_client_config.current.tenant_id
  sku_name            = "standard"
  purge_protection_enabled = false

  access_policy {
    tenant_id = data.azurerm_client_config.current.tenant_id
    object_id = data.azurerm_client_config.current.object_id

    secret_permissions = [
      "Get",
      "List",
      "Set",
      "Delete",
      "Purge",
      "Recover"
    ]
  }

  tags = {
    Environment = var.environment
    Project     = var.project_name
    Database    = "MySQL"
  }
}

# Obtener información del cliente actual
data "azurerm_client_config" "current" {}

# Secretos en Key Vault
resource "azurerm_key_vault_secret" "mysql_password" {
  count        = var.create_mysql_db ? 1 : 0
  name         = "mysql-password"
  value        = var.mysql_admin_password
  key_vault_id = azurerm_key_vault.mysql_kv.id
}

resource "azurerm_key_vault_secret" "mysql_connection_string" {
  count        = var.create_mysql_db ? 1 : 0
  name         = "mysql-connection-string"
  value        = "Server=${azurerm_mysql_flexible_server.mysql_db[0].fqdn};Database=${azurerm_mysql_flexible_database.mysql_database[0].name};Uid=${var.mysql_admin_username};Pwd=${var.mysql_admin_password};"
  key_vault_id = azurerm_key_vault.mysql_kv.id
}

# Network Security Group
resource "azurerm_network_security_group" "mysql_nsg" {
  name                = "${var.project_name}-${var.environment}-nsg"
  location            = azurerm_resource_group.mysql_rg.location
  resource_group_name = azurerm_resource_group.mysql_rg.name

  security_rule {
    name                       = "AllowSSH"
    priority                   = 1001
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "22"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  security_rule {
    name                       = "AllowHTTPS"
    priority                   = 1002
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "443"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  security_rule {
    name                       = "AllowHTTP"
    priority                   = 1003
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "80"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  tags = {
    Environment = var.environment
    Project     = var.project_name
    Database    = "MySQL"
  }
}

# Asociar NSG con la subnet
resource "azurerm_subnet_network_security_group_association" "mysql_nsg_association" {
  subnet_id                 = azurerm_subnet.mysql_subnet.id
  network_security_group_id = azurerm_network_security_group.mysql_nsg.id
}
