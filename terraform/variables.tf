variable "location" {
  description = "Azure region"
  type        = string
  default     = "westeurope"
}

variable "prefix" {
  description = "Prefix for all resources"
  type        = string
  default = "synapse-demo-buddhima"
}

variable "sql_admin_login" {
  description = "Synapse SQL admin username"
  type        = string
  default     = "synapseadmin"
}

variable "sql_admin_password" {
  description = "Synapse SQL admin password"
  type        = string
  sensitive   = true
}

variable "client_ip" {
  description = "Your public IP address (without /32)"
  type        = string
  default     = "116.206.244.46"
}
