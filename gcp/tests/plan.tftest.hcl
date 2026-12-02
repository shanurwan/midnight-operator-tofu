# Plan-time checks with a mocked Google provider: no project needed.
mock_provider "google" {}

variables {
  project               = "example-project"
  service_account_email = "midnight-node@example-project.iam.gserviceaccount.com"
  kit_ref               = "main"
}

run "only_p2p_is_reachable" {
  command = plan
  assert {
    condition     = length(google_compute_firewall.p2p.allow) == 1 && one(google_compute_firewall.p2p.allow).ports == tolist(["30333"])
    error_message = "the firewall must open only tcp/30333"
  }
}

run "host_is_hardened" {
  command = plan
  assert {
    condition     = google_compute_instance.node.shielded_instance_config[0].enable_secure_boot
    error_message = "secure boot must be on"
  }
  assert {
    condition     = google_compute_instance.node.metadata["enable-oslogin"] == "TRUE" && google_compute_instance.node.metadata["block-project-ssh-keys"] == "TRUE"
    error_message = "OS Login on and project SSH keys blocked"
  }
}

run "mainnet_defaults" {
  command = plan
  variables {
    network = "mainnet"
  }
  assert {
    condition     = google_compute_instance.node.machine_type == "n2-highmem-4" && google_compute_disk.data.size == 2000
    error_message = "mainnet should default to n2-highmem-4 and 2000 GB"
  }
}

run "unknown_network_is_rejected" {
  command = plan
  variables {
    network = "testnet-02"
  }
  expect_failures = [var.network]
}
