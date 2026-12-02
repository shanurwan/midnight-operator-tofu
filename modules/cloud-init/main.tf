# Renders the cloud-init user data shared by the AWS and GCP hosts.
locals {
  kit_dir = "${var.data_mount}/midnight-node-docker"
  provision_script = templatefile("${path.module}/provision.sh.tftpl", {
    kit_dir    = local.kit_dir
    kit_repo   = var.kit_repo
    kit_ref    = var.kit_ref
    network    = var.network
    data_mount = var.data_mount
    monitoring = var.monitoring
  })
}

output "user_data" {
  description = "cloud-init user data for a Midnight node host."
  value = templatefile("${path.module}/cloud-init.yaml.tftpl", {
    provision_script = local.provision_script
    network          = var.network
    data_mount       = var.data_mount
  })
}

output "provision_script" {
  description = "The rendered provisioning script, for tests and shellcheck."
  value       = local.provision_script
}
