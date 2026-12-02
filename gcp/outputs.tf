output "instance_name" {
  description = "VM name."
  value       = google_compute_instance.node.name
}

output "public_ip" {
  description = "Ephemeral public IP of the VM."
  value       = google_compute_instance.node.network_interface[0].access_config[0].nat_ip
}

output "grafana_tunnel" {
  description = "Open Grafana on localhost:3000 through IAP (needs an IAP firewall rule for 35.235.240.0/20 on port 22)."
  value       = "gcloud compute ssh ${google_compute_instance.node.name} --zone ${local.zone} --tunnel-through-iap -- -L 3000:127.0.0.1:3000"
}
