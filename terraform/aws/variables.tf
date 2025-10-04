# Variables for MySQL on AWS EKS

variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

variable "environment" {
  description = "Environment name"
  type        = string
  default     = "dev"
}

variable "cluster_name" {
  description = "Name of the EKS cluster"
  type        = string
  default     = "mysql-cluster"
}

variable "kubernetes_version" {
  description = "Kubernetes version"
  type        = string
  default     = "1.28"
}

# VPC Configuration
variable "vpc_cidr" {
  description = "CIDR block for VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "availability_zones" {
  description = "List of availability zones"
  type        = list(string)
  default     = ["us-east-1a", "us-east-1b", "us-east-1c"]
}

variable "public_subnet_cidrs" {
  description = "CIDR blocks for public subnets"
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]
}

variable "private_subnet_cidrs" {
  description = "CIDR blocks for private subnets"
  type        = list(string)
  default     = ["10.0.11.0/24", "10.0.12.0/24", "10.0.13.0/24"]
}

# Node Group Configuration
variable "node_instance_types" {
  description = "Instance types for EKS nodes"
  type        = list(string)
  default     = ["t3.medium", "t3.large"]
}

variable "node_desired_size" {
  description = "Desired number of nodes"
  type        = number
  default     = 2
}

variable "node_min_size" {
  description = "Minimum number of nodes"
  type        = number
  default     = 1
}

variable "node_max_size" {
  description = "Maximum number of nodes"
  type        = number
  default     = 5
}

# MySQL Configuration
variable "mysql_version" {
  description = "MySQL version"
  type        = string
  default     = "8.0"
}

variable "mysql_replicas" {
  description = "Number of MySQL replicas"
  type        = number
  default     = 2
}

variable "mysql_memory_limit" {
  description = "Memory limit for MySQL containers"
  type        = string
  default     = "1Gi"
}

variable "mysql_cpu_limit" {
  description = "CPU limit for MySQL containers"
  type        = string
  default     = "1000m"
}

# RDS Configuration (Optional)
variable "create_rds" {
  description = "Whether to create RDS instance for MySQL"
  type        = bool
  default     = false
}

variable "mysql_engine_version" {
  description = "MySQL engine version for RDS"
  type        = string
  default     = "8.0.35"
}

variable "mysql_instance_class" {
  description = "RDS instance class"
  type        = string
  default     = "db.t3.micro"
}

variable "mysql_allocated_storage" {
  description = "Allocated storage for RDS"
  type        = number
  default     = 20
}

variable "mysql_max_allocated_storage" {
  description = "Maximum allocated storage for RDS"
  type        = number
  default     = 100
}

variable "mysql_db_name" {
  description = "Database name for RDS MySQL"
  type        = string
  default     = "mysql"
}

variable "mysql_username" {
  description = "Username for RDS MySQL"
  type        = string
  default     = "mysql"
}

variable "mysql_password" {
  description = "Password for RDS MySQL"
  type        = string
  sensitive   = true
  default     = ""
}

variable "mysql_backup_retention_period" {
  description = "Backup retention period for RDS"
  type        = number
  default     = 7
}

variable "mysql_backup_window" {
  description = "Backup window for RDS"
  type        = string
  default     = "03:00-04:00"
}

variable "mysql_maintenance_window" {
  description = "Maintenance window for RDS"
  type        = string
  default     = "sun:04:00-sun:05:00"
}

variable "mysql_skip_final_snapshot" {
  description = "Skip final snapshot for RDS"
  type        = bool
  default     = true
}

# Monitoring Configuration
variable "enable_cloudwatch_logs" {
  description = "Enable CloudWatch logs"
  type        = bool
  default     = true
}

variable "enable_cloudwatch_metrics" {
  description = "Enable CloudWatch metrics"
  type        = bool
  default     = true
}

variable "log_retention_days" {
  description = "Log retention days"
  type        = number
  default     = 7
}

# Security Configuration
variable "enable_encryption" {
  description = "Enable encryption at rest"
  type        = bool
  default     = true
}

variable "enable_network_encryption" {
  description = "Enable network encryption"
  type        = bool
  default     = true
}

# Backup Configuration
variable "enable_backup" {
  description = "Enable backup"
  type        = bool
  default     = true
}

variable "backup_schedule" {
  description = "Backup schedule (cron expression)"
  type        = string
  default     = "0 2 * * *"
}

variable "backup_retention_days" {
  description = "Backup retention days"
  type        = number
  default     = 30
}

# Auto Scaling Configuration
variable "enable_autoscaling" {
  description = "Enable auto scaling"
  type        = bool
  default     = true
}

variable "min_replicas" {
  description = "Minimum number of replicas"
  type        = number
  default     = 1
}

variable "max_replicas" {
  description = "Maximum number of replicas"
  type        = number
  default     = 10
}

variable "target_cpu_utilization" {
  description = "Target CPU utilization for auto scaling"
  type        = number
  default     = 70
}

variable "target_memory_utilization" {
  description = "Target memory utilization for auto scaling"
  type        = number
  default     = 80
}

# High Availability Configuration
variable "enable_ha" {
  description = "Enable high availability"
  type        = bool
  default     = true
}

variable "ha_replicas" {
  description = "Number of HA replicas"
  type        = number
  default     = 3
}

# Performance Configuration
variable "mysql_innodb_buffer_pool_size" {
  description = "MySQL InnoDB buffer pool size"
  type        = string
  default     = "256M"
}

variable "mysql_innodb_log_file_size" {
  description = "MySQL InnoDB log file size"
  type        = string
  default     = "64M"
}

variable "mysql_innodb_log_buffer_size" {
  description = "MySQL InnoDB log buffer size"
  type        = string
  default     = "8M"
}

variable "mysql_query_cache_size" {
  description = "MySQL query cache size"
  type        = string
  default     = "32M"
}

# Connection Configuration
variable "mysql_max_connections" {
  description = "Maximum number of connections"
  type        = number
  default     = 100
}

variable "mysql_connection_timeout" {
  description = "Connection timeout in seconds"
  type        = number
  default     = 30
}

# Tags
variable "tags" {
  description = "Additional tags"
  type        = map(string)
  default     = {}
}
