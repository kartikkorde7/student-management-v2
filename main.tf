# ----------------------------------------
# Terraform Configuration
# ----------------------------------------

terraform {
  required_version = ">= 1.10"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "6.26.0"
    }
  }

  backend "s3" {
    bucket       = "mayurcbzzz.space"
    key          = "student-management/eks/terraform.tfstate"
    region       = "us-west-2"
    use_lockfile = true
  }
}

# ----------------------------------------
# AWS Provider
# ----------------------------------------

provider "aws" {
  region = "us-west-2"
}

# ----------------------------------------
# Variables
# ----------------------------------------

variable "cluster_name" {
  type    = string
  default = "my-eks-cluster"
}

variable "kubernetes_version" {
  type    = string
  default = "1.36"
}

# ----------------------------------------
# Fetch Default VPC
# ----------------------------------------

data "aws_vpc" "default" {
  default = true
}

# ----------------------------------------
# Fetch Default VPC Subnets
# ----------------------------------------

data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }
}

# ----------------------------------------
# EKS Cluster IAM Role
# ----------------------------------------

resource "aws_iam_role" "eks_cluster_role" {
  name = "eks-cluster-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [{
      Effect = "Allow"

      Principal = {
        Service = "eks.amazonaws.com"
      }

      Action = "sts:AssumeRole"
    }]
  })
}

# ----------------------------------------
# Attach Four EKS Cluster Policies
# ----------------------------------------

resource "aws_iam_role_policy_attachment" "eks_cluster_policies" {

  for_each = toset([
    "arn:aws:iam::aws:policy/AmazonEKSClusterPolicy",
    "arn:aws:iam::aws:policy/AmazonEKSComputePolicy",
    "arn:aws:iam::aws:policy/AmazonEKSNetworkingPolicy",
    "arn:aws:iam::aws:policy/AmazonEKSLoadBalancingPolicy"
  ])

  role       = aws_iam_role.eks_cluster_role.name
  policy_arn = each.value
}

# ----------------------------------------
# EKS Worker Node IAM Role
# ----------------------------------------

resource "aws_iam_role" "node_role" {
  name = "eks-node-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [{
      Effect = "Allow"

      Principal = {
        Service = "ec2.amazonaws.com"
      }

      Action = "sts:AssumeRole"
    }]
  })
}

# ----------------------------------------
# Attach Worker Node Policies
# ----------------------------------------

resource "aws_iam_role_policy_attachment" "node_policies" {

  for_each = toset([
    "arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy",
    "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy",
    "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
  ])

  role       = aws_iam_role.node_role.name
  policy_arn = each.value
}

# ----------------------------------------
# EKS Cluster
# ----------------------------------------

resource "aws_eks_cluster" "mycluster" {

  name     = var.cluster_name
  role_arn = aws_iam_role.eks_cluster_role.arn

  version = var.kubernetes_version

  access_config {
    authentication_mode                         = "API_AND_CONFIG_MAP"
    bootstrap_cluster_creator_admin_permissions = true
  }

  vpc_config {
    subnet_ids = data.aws_subnets.default.ids

    endpoint_public_access  = true
    endpoint_private_access = false

    # Temporary lab setting.
    # Restrict to Jenkins worker's public IP for security.
    public_access_cidrs = ["0.0.0.0/0"]
  }

  depends_on = [
    aws_iam_role_policy_attachment.eks_cluster_policies
  ]
}

# ----------------------------------------
# EKS Managed Node Group
# ----------------------------------------

resource "aws_eks_node_group" "nodegroup" {

  cluster_name    = aws_eks_cluster.mycluster.name
  node_group_name = "default-node-group"

  node_role_arn = aws_iam_role.node_role.arn

  subnet_ids = data.aws_subnets.default.ids

  version = var.kubernetes_version

  instance_types = ["c7i-flex.large"]

  scaling_config {
    desired_size = 2
    min_size     = 1
    max_size     = 3
  }

  depends_on = [
    aws_iam_role_policy_attachment.node_policies
  ]
}

# ----------------------------------------
# Outputs
# ----------------------------------------

output "cluster_name" {
  value = aws_eks_cluster.mycluster.name
}

output "cluster_endpoint" {
  value = aws_eks_cluster.mycluster.endpoint
}

output "cluster_version" {
  value = aws_eks_cluster.mycluster.version
}

output "node_group_name" {
  value = aws_eks_node_group.nodegroup.node_group_name
}

output "vpc_id" {
  value = data.aws_vpc.default.id
}