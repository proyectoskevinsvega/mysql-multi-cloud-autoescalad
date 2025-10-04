# Variables de configuración para MySQL en AKS

# Configuración básica
variable "project_name" {
  description = "Nombre del proyecto"
  type        = string
  default     = "mysql-aks"
}

variable "environment" {
  description = "Entorno de despliegue (dev, staging, prod)"
  type        = string
  default     = "prod"
  
  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "El entorno debe ser dev, staging o prod."
  }
}

variable "location" {
  description = "Región de Azure donde desplegar los recursos"
  type        = string
  default     = "West Europe"
}

# Configuración de AKS
variable "kubernetes_version" {
  description = "Versión de Kubernetes"
  type        = string
  default     = "1.28"
}

variable "system_node_count" {
  description = "Número de nodos del sistema"
  type        = number
  default     = 2
  
  validation {
    condition     = var.system_node_count >= 1
    error_message = "El número de nodos del sistema debe ser al menos 1."
  }
}

variable "system_node_size" {
  description = "Tamaño de los nodos del sistema"
  type        = string
  default     = "Standard_D2s_v3"
}

variable "availability_zones" {
  description = "Zonas de disponibilidad"
  type        = list(string)
  default     = ["1", "2", "3"]
}

# Configuración de MySQL en AKS
variable "create_mysql_node_pool" {
  description = "Crear node pool dedicado para MySQL"
  type        = bool
  default     = true
}

variable "mysql_node_count" {
  description = "Número de nodos para MySQL"
  type        = number
  default     = 2
  
  validation {
    condition     = var.mysql_node_count >= 1
    error_message = "El número de nodos para MySQL debe ser al menos 1."
  }
}

variable "mysql_node_size" {
  description = "Tamaño de los nodos para MySQL"
  type        = string
  default     = "Standard_D4s_v3"
}

variable "mysql_min_nodes" {
  description = "Número mínimo de nodos para MySQL"
  type        = number
  default     = 1
  
  validation {
    condition     = var.mysql_min_nodes >= 1
    error_message = "El número mínimo de nodos para MySQL debe ser al menos 1."
  }
}

variable "mysql_max_nodes" {
  description = "Número máximo de nodos para MySQL"
  type        = number
  default     = 5
  
  validation {
    condition     = var.mysql_max_nodes >= var.mysql_min_nodes
    error_message = "El número máximo de nodos para MySQL debe ser mayor o igual al mínimo."
  }
}

variable "mysql_disk_size" {
  description = "Tamaño del disco para MySQL (GB)"
  type        = number
  default     = 100
  
  validation {
    condition     = var.mysql_disk_size >= 50
    error_message = "El tamaño del disco para MySQL debe ser al menos 50 GB."
  }
}

# Configuración de Azure Database for MySQL (opcional)
variable "create_mysql_db" {
  description = "Crear Azure Database for MySQL"
  type        = bool
  default     = false
}

variable "mysql_admin_username" {
  description = "Nombre de usuario administrador de MySQL"
  type        = string
  default     = "mysqladmin"
  
  validation {
    condition     = length(var.mysql_admin_username) >= 3
    error_message = "El nombre de usuario administrador debe tener al menos 3 caracteres."
  }
}

variable "mysql_admin_password" {
  description = "Contraseña del administrador de MySQL"
  type        = string
  sensitive   = true
  default     = ""
  
  validation {
    condition     = length(var.mysql_admin_password) >= 8
    error_message = "La contraseña del administrador debe tener al menos 8 caracteres."
  }
}

variable "mysql_database_name" {
  description = "Nombre de la base de datos MySQL"
  type        = string
  default     = "mysql_db"
}

variable "mysql_version" {
  description = "Versión de MySQL"
  type        = string
  default     = "8.0.21"
  
  validation {
    condition     = contains(["5.7", "8.0.21"], var.mysql_version)
    error_message = "La versión de MySQL debe ser 5.7 o 8.0.21."
  }
}

variable "mysql_sku_name" {
  description = "SKU de MySQL"
  type        = string
  default     = "GP_Standard_D2ds_v4"
  
  validation {
    condition     = can(regex("^GP_|^MO_|^B_", var.mysql_sku_name))
    error_message = "El SKU de MySQL debe comenzar con GP_, MO_ o B_."
  }
}

variable "mysql_zone" {
  description = "Zona de disponibilidad para MySQL"
  type        = string
  default     = "1"
}

variable "mysql_high_availability" {
  description = "Habilitar alta disponibilidad para MySQL"
  type        = bool
  default     = false
}

variable "mysql_backup_retention_days" {
  description = "Días de retención de backup de MySQL"
  type        = number
  default     = 7
  
  validation {
    condition     = var.mysql_backup_retention_days >= 1 && var.mysql_backup_retention_days <= 35
    error_message = "Los días de retención de backup deben estar entre 1 y 35."
  }
}

variable "mysql_geo_redundant_backup" {
  description = "Habilitar backup geo-redundante para MySQL"
  type        = bool
  default     = false
}

variable "mysql_storage_size_gb" {
  description = "Tamaño del almacenamiento de MySQL (GB)"
  type        = number
  default     = 20
  
  validation {
    condition     = var.mysql_storage_size_gb >= 20 && var.mysql_storage_size_gb <= 16384
    error_message = "El tamaño del almacenamiento debe estar entre 20 y 16384 GB."
  }
}

variable "mysql_storage_iops" {
  description = "IOPS del almacenamiento de MySQL"
  type        = number
  default     = 360
  
  validation {
    condition     = var.mysql_storage_iops >= 360 && var.mysql_storage_iops <= 20000
    error_message = "Los IOPS del almacenamiento deben estar entre 360 y 20000."
  }
}

# Configuración de monitoreo
variable "log_retention_days" {
  description = "Días de retención de logs"
  type        = number
  default     = 30
  
  validation {
    condition     = var.log_retention_days >= 1 && var.log_retention_days <= 730
    error_message = "Los días de retención deben estar entre 1 y 730."
  }
}

# Configuración de backup
variable "backup_retention_days" {
  description = "Días de retención de backup"
  type        = number
  default     = 7
  
  validation {
    condition     = var.backup_retention_days >= 1 && var.backup_retention_days <= 365
    error_message = "Los días de retención de backup deben estar entre 1 y 365."
  }
}

# Configuración de red
variable "vnet_address_space" {
  description = "Espacio de direcciones de la VNet"
  type        = list(string)
  default     = ["10.0.0.0/16"]
}

variable "subnet_address_prefix" {
  description = "Prefijo de direcciones de la subnet"
  type        = string
  default     = "10.0.1.0/24"
}

variable "mysql_db_subnet_prefix" {
  description = "Prefijo de direcciones de la subnet de MySQL DB"
  type        = string
  default     = "10.0.2.0/24"
}

# Configuración de tags
variable "additional_tags" {
  description = "Tags adicionales para los recursos"
  type        = map(string)
  default     = {}
}

# Configuración de alertas
variable "enable_alerts" {
  description = "Habilitar alertas de monitoreo"
  type        = bool
  default     = true
}

variable "alert_email" {
  description = "Email para alertas"
  type        = string
  default     = ""
}

# Configuración de DNS
variable "dns_name" {
  description = "Nombre DNS para el cluster"
  type        = string
  default     = ""
}

variable "domain_name" {
  description = "Dominio para el cluster"
  type        = string
  default     = ""
}

# Configuración de MySQL en Kubernetes
variable "mysql_replicas" {
  description = "Número de réplicas de MySQL"
  type        = number
  default     = 1
  
  validation {
    condition     = var.mysql_replicas >= 1
    error_message = "El número de réplicas de MySQL debe ser al menos 1."
  }
}

variable "mysql_memory_limit" {
  description = "Límite de memoria para MySQL"
  type        = string
  default     = "2Gi"
}

variable "mysql_memory_request" {
  description = "Solicitud de memoria para MySQL"
  type        = string
  default     = "1Gi"
}

variable "mysql_cpu_limit" {
  description = "Límite de CPU para MySQL"
  type        = string
  default     = "1000m"
}

variable "mysql_cpu_request" {
  description = "Solicitud de CPU para MySQL"
  type        = string
  default     = "500m"
}

variable "mysql_storage_class" {
  description = "Clase de almacenamiento para MySQL"
  type        = string
  default     = "managed-premium"
}

variable "mysql_storage_size" {
  description = "Tamaño del almacenamiento para MySQL"
  type        = string
  default     = "20Gi"
}

# Configuración de autoescalado
variable "mysql_hpa_enabled" {
  description = "Habilitar HPA para MySQL"
  type        = bool
  default     = true
}

variable "mysql_hpa_min_replicas" {
  description = "Número mínimo de réplicas para HPA"
  type        = number
  default     = 1
  
  validation {
    condition     = var.mysql_hpa_min_replicas >= 1
    error_message = "El número mínimo de réplicas para HPA debe ser al menos 1."
  }
}

variable "mysql_hpa_max_replicas" {
  description = "Número máximo de réplicas para HPA"
  type        = number
  default     = 3
  
  validation {
    condition     = var.mysql_hpa_max_replicas >= var.mysql_hpa_min_replicas
    error_message = "El número máximo de réplicas para HPA debe ser mayor o igual al mínimo."
  }
}

variable "mysql_hpa_cpu_threshold" {
  description = "Umbral de CPU para HPA"
  type        = number
  default     = 70
  
  validation {
    condition     = var.mysql_hpa_cpu_threshold > 0 && var.mysql_hpa_cpu_threshold <= 100
    error_message = "El umbral de CPU para HPA debe estar entre 1 y 100."
  }
}

variable "mysql_hpa_memory_threshold" {
  description = "Umbral de memoria para HPA"
  type        = number
  default     = 80
  
  validation {
    condition     = var.mysql_hpa_memory_threshold > 0 && var.mysql_hpa_memory_threshold <= 100
    error_message = "El umbral de memoria para HPA debe estar entre 1 y 100."
  }
}

# Configuración de VPA
variable "mysql_vpa_enabled" {
  description = "Habilitar VPA para MySQL"
  type        = bool
  default     = true
}

variable "mysql_vpa_update_mode" {
  description = "Modo de actualización de VPA"
  type        = string
  default     = "Auto"
  
  validation {
    condition     = contains(["Off", "Initial", "Auto"], var.mysql_vpa_update_mode)
    error_message = "El modo de actualización de VPA debe ser Off, Initial o Auto."
  }
}

# Configuración de backup
variable "mysql_backup_enabled" {
  description = "Habilitar backup automático de MySQL"
  type        = bool
  default     = true
}

variable "mysql_backup_schedule" {
  description = "Horario de backup de MySQL (cron format)"
  type        = string
  default     = "0 2 * * *"
}

variable "mysql_backup_retention" {
  description = "Días de retención de backup de MySQL"
  type        = number
  default     = 7
  
  validation {
    condition     = var.mysql_backup_retention >= 1 && var.mysql_backup_retention <= 30
    error_message = "Los días de retención de backup deben estar entre 1 y 30."
  }
}

# Configuración de seguridad
variable "mysql_ssl_enabled" {
  description = "Habilitar SSL para MySQL"
  type        = bool
  default     = true
}

variable "mysql_encryption_enabled" {
  description = "Habilitar encriptación para MySQL"
  type        = bool
  default     = true
}

# Configuración de performance
variable "mysql_innodb_buffer_pool_size" {
  description = "Tamaño del buffer pool de InnoDB"
  type        = string
  default     = "1G"
}

variable "mysql_max_connections" {
  description = "Número máximo de conexiones"
  type        = number
  default     = 100
  
  validation {
    condition     = var.mysql_max_connections >= 10 && var.mysql_max_connections <= 1000
    error_message = "El número máximo de conexiones debe estar entre 10 y 1000."
  }
}

variable "mysql_query_cache_size" {
  description = "Tamaño de la caché de consultas"
  type        = string
  default     = "64M"
}

variable "mysql_tmp_table_size" {
  description = "Tamaño de las tablas temporales"
  type        = string
  default     = "64M"
}

variable "mysql_max_heap_table_size" {
  description = "Tamaño máximo de las tablas en memoria"
  type        = string
  default     = "64M"
}
