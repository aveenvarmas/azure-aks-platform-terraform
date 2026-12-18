variable "project_name" {
  description = "Short name used as a prefix for resource names. Lowercase letters, numbers and hyphens only."
  type        = string
  default     = "aks-platform"

  validation {
    condition     = can(regex("^[a-z0-9-]{3,24}$", var.project_name))
    error_message = "project_name must be 3-24 characters: lowercase letters, numbers or hyphens."
  }
}

variable "environment" {
  description = "Environment name, for example dev, staging or prod."
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "environment must be one of: dev, staging, prod."
  }
}

variable "location" {
  description = "Azure region for all resources."
  type        = string
  default     = "eastus"
}

variable "kubernetes_version" {
  description = "AKS Kubernetes version. Null lets AKS pick its current default; pin this before running a shared environment."
  type        = string
  default     = null
}

variable "vnet_address_space" {
  description = "Address space for the platform virtual network."
  type        = list(string)
  default     = ["10.20.0.0/16"]
}

variable "aks_subnet_prefixes" {
  description = "Address prefixes for the AKS node subnet. Size this for nodes plus Azure CNI pod IPs."
  type        = list(string)
  default     = ["10.20.0.0/22"]
}

variable "private_endpoint_subnet_prefixes" {
  description = "Address prefixes for the private endpoints subnet."
  type        = list(string)
  default     = ["10.20.8.0/24"]
}

variable "system_node_vm_size" {
  description = "VM size for the AKS system node pool."
  type        = string
  default     = "Standard_D4s_v5"
}

variable "system_node_min_count" {
  description = "Minimum node count for the system node pool autoscaler."
  type        = number
  default     = 2
}

variable "system_node_max_count" {
  description = "Maximum node count for the system node pool autoscaler."
  type        = number
  default     = 5
}

variable "user_node_vm_size" {
  description = "VM size for the AKS user node pool, where application workloads run."
  type        = string
  default     = "Standard_D4s_v5"
}

variable "user_node_min_count" {
  description = "Minimum node count for the user node pool autoscaler. Zero lets it scale to nothing when idle."
  type        = number
  default     = 1

  validation {
    condition     = var.user_node_min_count >= 0
    error_message = "user_node_min_count must be zero or more."
  }
}

variable "user_node_max_count" {
  description = "Maximum node count for the user node pool autoscaler. Must be at least user_node_min_count."
  type        = number
  default     = 5

  validation {
    condition     = var.user_node_max_count >= 1
    error_message = "user_node_max_count must be at least 1."
  }
}

variable "acr_sku" {
  description = "Container registry SKU. Premium is required for private endpoints and geo-replication."
  type        = string
  default     = "Standard"

  validation {
    condition     = contains(["Basic", "Standard", "Premium"], var.acr_sku)
    error_message = "acr_sku must be one of: Basic, Standard, Premium."
  }
}

variable "log_retention_days" {
  description = "Log Analytics retention in days."
  type        = number
  default     = 30
}

variable "key_vault_public_network_access_enabled" {
  description = "Whether Key Vault allows public network access. Turn this off once private endpoints and DNS are in place."
  type        = bool
  default     = true
}

variable "tags" {
  description = "Extra tags merged onto every resource."
  type        = map(string)
  default     = {}
}
