variable "name" {
  description = "Name prefix for every resource."
  type        = string
  default     = "midnight-node"
}

variable "network" {
  description = "Midnight network: preview, preprod or mainnet."
  type        = string
  default     = "preview"
  validation {
    condition     = contains(["preview", "preprod", "mainnet"], var.network)
    error_message = "network must be preview, preprod or mainnet."
  }
}

variable "subnet_id" {
  description = "Subnet for the host. It needs outbound internet (public IP or NAT)."
  type        = string
}

variable "kit_repo" {
  description = "Git URL of midnight-node-docker."
  type        = string
  default     = "https://github.com/midnightntwrk/midnight-node-docker.git"
}

variable "kit_ref" {
  description = "Branch, tag or commit of midnight-node-docker. Pin a commit for repeatable roll-outs."
  type        = string
}

variable "monitoring" {
  description = "Start the monitoring stack (Prometheus, Alertmanager, Grafana on 127.0.0.1)."
  type        = bool
  default     = true
}

variable "instance_type" {
  description = "Override the per-network default instance type."
  type        = string
  default     = null
}

variable "data_volume_gb" {
  description = "Override the per-network default data volume size in GB."
  type        = number
  default     = null
}

variable "tags" {
  description = "Extra tags for every resource."
  type        = map(string)
  default     = {}
}

variable "kms_key_id" {
  description = "ARN of a customer-managed KMS key for the root and data volumes. Null uses the AWS-managed key."
  type        = string
  default     = null
}
