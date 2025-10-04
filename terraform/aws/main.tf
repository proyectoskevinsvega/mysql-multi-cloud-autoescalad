# Terraform configuration for MySQL on AWS EKS
# This file creates the infrastructure for MySQL cluster on Amazon EKS

terraform {
  required_version = ">= 1.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.20"
    }
    helm = {
      source  = "hashicorp/helm"
      version = "~> 2.10"
    }
  }
}

# Configure the AWS Provider
provider "aws" {
  region = var.aws_region
  
  default_tags {
    tags = {
      Project     = "mysql-ecosystem"
      Environment = var.environment
      ManagedBy  = "terraform"
    }
  }
}

# Data sources
data "aws_caller_identity" "current" {}
data "aws_availability_zones" "available" {
  state = "available"
}

# VPC Configuration
resource "aws_vpc" "mysql_vpc" {
  cidr_block           = var.vpc_cidr
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name = "${var.cluster_name}-vpc"
  }
}

# Internet Gateway
resource "aws_internet_gateway" "mysql_igw" {
  vpc_id = aws_vpc.mysql_vpc.id

  tags = {
    Name = "${var.cluster_name}-igw"
  }
}

# Public Subnets
resource "aws_subnet" "mysql_public_subnets" {
  count = length(var.availability_zones)

  vpc_id                  = aws_vpc.mysql_vpc.id
  cidr_block              = var.public_subnet_cidrs[count.index]
  availability_zone       = var.availability_zones[count.index]
  map_public_ip_on_launch = true

  tags = {
    Name = "${var.cluster_name}-public-${count.index + 1}"
    "kubernetes.io/role/elb" = "1"
  }
}

# Private Subnets
resource "aws_subnet" "mysql_private_subnets" {
  count = length(var.availability_zones)

  vpc_id            = aws_vpc.mysql_vpc.id
  cidr_block        = var.private_subnet_cidrs[count.index]
  availability_zone = var.availability_zones[count.index]

  tags = {
    Name = "${var.cluster_name}-private-${count.index + 1}"
    "kubernetes.io/role/internal-elb" = "1"
  }
}

# Route Table for Public Subnets
resource "aws_route_table" "mysql_public_rt" {
  vpc_id = aws_vpc.mysql_vpc.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.mysql_igw.id
  }

  tags = {
    Name = "${var.cluster_name}-public-rt"
  }
}

# Route Table Associations for Public Subnets
resource "aws_route_table_association" "mysql_public_rta" {
  count = length(aws_subnet.mysql_public_subnets)

  subnet_id      = aws_subnet.mysql_public_subnets[count.index].id
  route_table_id = aws_route_table.mysql_public_rt.id
}

# NAT Gateway
resource "aws_eip" "mysql_nat_eip" {
  count = length(var.availability_zones)

  domain = "vpc"
  depends_on = [aws_internet_gateway.mysql_igw]

  tags = {
    Name = "${var.cluster_name}-nat-eip-${count.index + 1}"
  }
}

resource "aws_nat_gateway" "mysql_nat_gw" {
  count = length(var.availability_zones)

  allocation_id = aws_eip.mysql_nat_eip[count.index].id
  subnet_id     = aws_subnet.mysql_public_subnets[count.index].id

  tags = {
    Name = "${var.cluster_name}-nat-gw-${count.index + 1}"
  }

  depends_on = [aws_internet_gateway.mysql_igw]
}

# Route Tables for Private Subnets
resource "aws_route_table" "mysql_private_rt" {
  count = length(var.availability_zones)

  vpc_id = aws_vpc.mysql_vpc.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.mysql_nat_gw[count.index].id
  }

  tags = {
    Name = "${var.cluster_name}-private-rt-${count.index + 1}"
  }
}

# Route Table Associations for Private Subnets
resource "aws_route_table_association" "mysql_private_rta" {
  count = length(aws_subnet.mysql_private_subnets)

  subnet_id      = aws_subnet.mysql_private_subnets[count.index].id
  route_table_id = aws_route_table.mysql_private_rt[count.index].id
}

# Security Groups
resource "aws_security_group" "mysql_eks_cluster" {
  name_prefix = "${var.cluster_name}-eks-cluster-"
  vpc_id      = aws_vpc.mysql_vpc.id

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.cluster_name}-eks-cluster-sg"
  }
}

resource "aws_security_group" "mysql_eks_node" {
  name_prefix = "${var.cluster_name}-eks-node-"
  vpc_id      = aws_vpc.mysql_vpc.id

  ingress {
    from_port = 0
    to_port   = 65535
    protocol  = "tcp"
    self      = true
  }

  ingress {
    from_port       = 1025
    to_port         = 65535
    protocol        = "tcp"
    security_groups = [aws_security_group.mysql_eks_cluster.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.cluster_name}-eks-node-sg"
  }
}

# EKS Cluster
resource "aws_eks_cluster" "mysql_cluster" {
  name     = var.cluster_name
  role_arn = aws_iam_role.mysql_cluster_role.arn
  version  = var.kubernetes_version

  vpc_config {
    subnet_ids              = concat(aws_subnet.mysql_public_subnets[*].id, aws_subnet.mysql_private_subnets[*].id)
    security_group_ids      = [aws_security_group.mysql_eks_cluster.id]
    endpoint_private_access = true
    endpoint_public_access  = true
    public_access_cidrs     = ["0.0.0.0/0"]
  }

  depends_on = [
    aws_iam_role_policy_attachment.mysql_cluster_policy,
    aws_cloudwatch_log_group.mysql_cluster_logs,
  ]

  tags = {
    Name = var.cluster_name
  }
}

# CloudWatch Log Group
resource "aws_cloudwatch_log_group" "mysql_cluster_logs" {
  name              = "/aws/eks/${var.cluster_name}/cluster"
  retention_in_days = 7

  tags = {
    Name = "${var.cluster_name}-logs"
  }
}

# EKS Node Group
resource "aws_eks_node_group" "mysql_nodes" {
  cluster_name    = aws_eks_cluster.mysql_cluster.name
  node_group_name = "${var.cluster_name}-nodes"
  node_role_arn   = aws_iam_role.mysql_node_role.arn
  subnet_ids      = aws_subnet.mysql_private_subnets[*].id

  capacity_type  = "ON_DEMAND"
  instance_types = var.node_instance_types

  scaling_config {
    desired_size = var.node_desired_size
    max_size     = var.node_max_size
    min_size     = var.node_min_size
  }

  update_config {
    max_unavailable = 1
  }

  depends_on = [
    aws_iam_role_policy_attachment.mysql_node_policy,
    aws_iam_role_policy_attachment.mysql_cni_policy,
    aws_iam_role_policy_attachment.mysql_ecr_policy,
  ]

  tags = {
    Name = "${var.cluster_name}-nodes"
  }
}

# IAM Roles
resource "aws_iam_role" "mysql_cluster_role" {
  name = "${var.cluster_name}-cluster-role"

  assume_role_policy = jsonencode({
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = {
        Service = "eks.amazonaws.com"
      }
    }]
    Version = "2012-10-17"
  })
}

resource "aws_iam_role" "mysql_node_role" {
  name = "${var.cluster_name}-node-role"

  assume_role_policy = jsonencode({
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = {
        Service = "ec2.amazonaws.com"
      }
    }]
    Version = "2012-10-17"
  })
}

# IAM Role Policy Attachments
resource "aws_iam_role_policy_attachment" "mysql_cluster_policy" {
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSClusterPolicy"
  role       = aws_iam_role.mysql_cluster_role.name
}

resource "aws_iam_role_policy_attachment" "mysql_node_policy" {
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy"
  role       = aws_iam_role.mysql_node_role.name
}

resource "aws_iam_role_policy_attachment" "mysql_cni_policy" {
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy"
  role       = aws_iam_role.mysql_node_role.name
}

resource "aws_iam_role_policy_attachment" "mysql_ecr_policy" {
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
  role       = aws_iam_role.mysql_node_role.name
}

# ECR Repository for MySQL
resource "aws_ecr_repository" "mysql_repo" {
  name                 = "mysql"
  image_tag_mutability = "MUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }

  tags = {
    Name = "mysql-ecr-repo"
  }
}

# ECR Repository for MySQL Replica
resource "aws_ecr_repository" "mysql_replica_repo" {
  name                 = "mysql-replica"
  image_tag_mutability = "MUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }

  tags = {
    Name = "mysql-replica-ecr-repo"
  }
}

# S3 Bucket for MySQL Backups
resource "aws_s3_bucket" "mysql_backups" {
  bucket = "${var.cluster_name}-mysql-backups-${random_id.bucket_suffix.hex}"

  tags = {
    Name = "${var.cluster_name}-mysql-backups"
  }
}

resource "aws_s3_bucket_versioning" "mysql_backups_versioning" {
  bucket = aws_s3_bucket.mysql_backups.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "mysql_backups_encryption" {
  bucket = aws_s3_bucket.mysql_backups.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# Random ID for S3 bucket suffix
resource "random_id" "bucket_suffix" {
  byte_length = 4
}

# RDS Subnet Group for MySQL (if using RDS)
resource "aws_db_subnet_group" "mysql_subnet_group" {
  count = var.create_rds ? 1 : 0

  name       = "${var.cluster_name}-mysql-subnet-group"
  subnet_ids = aws_subnet.mysql_private_subnets[*].id

  tags = {
    Name = "${var.cluster_name}-mysql-subnet-group"
  }
}

# RDS Instance for MySQL (if using RDS)
resource "aws_db_instance" "mysql_rds" {
  count = var.create_rds ? 1 : 0

  identifier = "${var.cluster_name}-mysql-rds"

  engine         = "mysql"
  engine_version = var.mysql_engine_version
  instance_class = var.mysql_instance_class

  allocated_storage     = var.mysql_allocated_storage
  max_allocated_storage = var.mysql_max_allocated_storage
  storage_type          = "gp2"
  storage_encrypted     = true

  db_name  = var.mysql_db_name
  username = var.mysql_username
  password = var.mysql_password

  vpc_security_group_ids = [aws_security_group.mysql_rds[0].id]
  db_subnet_group_name   = aws_db_subnet_group.mysql_subnet_group[0].name

  backup_retention_period = var.mysql_backup_retention_period
  backup_window          = var.mysql_backup_window
  maintenance_window     = var.mysql_maintenance_window

  skip_final_snapshot = var.mysql_skip_final_snapshot

  tags = {
    Name = "${var.cluster_name}-mysql-rds"
  }
}

# Security Group for RDS
resource "aws_security_group" "mysql_rds" {
  count = var.create_rds ? 1 : 0

  name_prefix = "${var.cluster_name}-mysql-rds-"
  vpc_id      = aws_vpc.mysql_vpc.id

  ingress {
    from_port       = 3306
    to_port         = 3306
    protocol        = "tcp"
    security_groups = [aws_security_group.mysql_eks_node.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.cluster_name}-mysql-rds-sg"
  }
}
