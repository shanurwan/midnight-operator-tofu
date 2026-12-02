# One Midnight node host on GCP: Shielded VM plus a separate pd-balanced data disk, a firewall rule
# that opens only Midnight p2p (30333) to the tagged VM, OS Login and no SSH rule.
terraform {
  required_version = ">= 1.8"
  required_providers {
    google = { source = "hashicorp/google", version = ">= 5.40, < 7.0" }
  }
}

locals {
  # Same sizing as aws/: Preview measured, Preprod and Mainnet estimated.
  sizes = {
    preview = { machine_type = "n2-standard-4", data_gb = 250 }
    preprod = { machine_type = "n2-standard-4", data_gb = 500 }
    mainnet = { machine_type = "n2-highmem-4", data_gb = 2000 }
  }
  size         = local.sizes[var.network]
  machine_type = coalesce(var.machine_type, local.size.machine_type)
  data_gb      = coalesce(var.data_disk_gb, local.size.data_gb)
  labels       = merge({ midnight-network = var.network, managed-by = "opentofu" }, var.labels)
  zone         = "${var.region}-${var.zone_suffix}"
}

module "cloud_init" {
  source     = "../modules/cloud-init"
  network    = var.network
  kit_repo   = var.kit_repo
  kit_ref    = var.kit_ref
  monitoring = var.monitoring
}

resource "google_compute_disk" "data" {
  #checkov:skip=CKV_GCP_37:Google-managed encryption unless kms_key_self_link names a Cloud KMS key; CSEK would put key custody on every restart.
  project = var.project
  name    = "${var.name}-data"
  zone    = local.zone
  type    = "pd-balanced"
  size    = local.data_gb
  labels  = local.labels

  dynamic "disk_encryption_key" {
    for_each = var.kms_key_self_link == null ? [] : [var.kms_key_self_link]
    content {
      kms_key_self_link = disk_encryption_key.value
    }
  }
}

resource "google_compute_instance" "node" {
  #checkov:skip=CKV_GCP_38:See CKV_GCP_37 on the data disk.
  #checkov:skip=CKV_GCP_40:Peers must reach tcp/30333, so the VM needs a public address.
  project      = var.project
  name         = var.name
  zone         = local.zone
  machine_type = local.machine_type
  tags         = ["midnight-node"]
  labels       = local.labels

  boot_disk {
    initialize_params {
      image = "ubuntu-os-cloud/ubuntu-2404-lts-amd64"
      size  = 30
      type  = "pd-balanced"
    }
  }

  attached_disk {
    source      = google_compute_disk.data.id
    device_name = "midnight-data"
  }

  network_interface {
    network    = var.network_name
    subnetwork = var.subnetwork
    access_config {}
  }

  metadata = {
    user-data              = module.cloud_init.user_data
    enable-oslogin         = "TRUE"
    block-project-ssh-keys = "TRUE"
  }

  shielded_instance_config {
    enable_secure_boot          = true
    enable_vtpm                 = true
    enable_integrity_monitoring = true
  }

  service_account {
    email  = var.service_account_email
    scopes = ["https://www.googleapis.com/auth/logging.write", "https://www.googleapis.com/auth/monitoring.write"]
  }

  lifecycle { ignore_changes = [metadata["user-data"], boot_disk[0].initialize_params[0].image] }
}

resource "google_compute_firewall" "p2p" {
  project       = var.project
  name          = "${var.name}-p2p"
  network       = var.network_name
  direction     = "INGRESS"
  source_ranges = ["0.0.0.0/0"]
  target_tags   = ["midnight-node"]

  allow {
    protocol = "tcp"
    ports    = ["30333"]
  }
}
