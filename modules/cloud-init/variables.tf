variable "network" {
  description = "Midnight network preset in midnight-node-docker: preview, preprod or mainnet."
  type        = string
  validation {
    condition     = contains(["preview", "preprod", "mainnet"], var.network)
    error_message = "network must be preview, preprod or mainnet."
  }
}

variable "kit_repo" {
  description = "Git URL of midnight-node-docker."
  type        = string
}

variable "kit_ref" {
  description = "Branch, tag or commit of midnight-node-docker. Pin a commit for repeatable roll-outs."
  type        = string
}

variable "data_mount" {
  description = "Mount point of the data disk. Docker's data root and the kit live here."
  type        = string
  default     = "/srv/midnight"
}

variable "monitoring" {
  description = "Also start compose-monitoring.yml (Prometheus, Alertmanager and Grafana on 127.0.0.1)."
  type        = bool
  default     = true
}
