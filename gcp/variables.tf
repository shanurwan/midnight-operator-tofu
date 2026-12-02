variable "project" {
  description = "GCP project ID."
  type        = string
}

variable "region" {
  description = "GCP region."
  type        = string
  default     = "europe-west1"
}

variable "zone_suffix" {
  description = "Zone letter within the region."
  type        = string
  default     = "b"
}

variable "name" {
  description = "Name of the VM; also the prefix of the disk and firewall rule."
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

variable "network_name" {
  description = "VPC network for the VM and firewall rule."
  type        = string
  default     = "default"
}

variable "subnetwork" {
  description = "Subnetwork, if the VPC uses custom-mode subnets."
  type        = string
  default     = null
}

variable "service_account_email" {
  description = "Service account for the VM. Give it only logging and monitoring writer roles."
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

variable "machine_type" {
  description = "Override the per-network default machine type."
  type        = string
  default     = null
}

variable "data_disk_gb" {
  description = "Override the per-network default data disk size in GB."
  type        = number
  default     = null
}

variable "labels" {
  description = "Extra labels for the VM and disk."
  type        = map(string)
  default     = {}
}

variable "kms_key_self_link" {
  description = "Cloud KMS key for the data disk. Null uses Google-managed encryption."
  type        = string
  default     = null
}
