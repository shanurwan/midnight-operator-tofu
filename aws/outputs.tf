output "instance_id" {
  description = "EC2 instance ID."
  value       = aws_instance.node.id
}

output "public_ip" {
  description = "Public IP, if the subnet assigns one."
  value       = aws_instance.node.public_ip
}

output "grafana_tunnel" {
  description = "Open Grafana on localhost:3000 through Session Manager (no inbound port needed)."
  value       = "aws ssm start-session --target ${aws_instance.node.id} --document-name AWS-StartPortForwardingSession --parameters portNumber=3000,localPortNumber=3000"
}
