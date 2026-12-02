output "proxy_public_url" {
  description = "Public URL for ResourceTuner behind HAProxy failover proxy"
  value       = "http://${aws_instance.proxy.public_ip}"
}

output "haproxy_stats_url" {
  description = "HAProxy live status page showing active/backup node health"
  value       = "http://${aws_instance.proxy.public_ip}:8404/stats"
}

output "proxy_public_ip" {
  description = "Public IP of the HAProxy EC2 instance"
  value       = aws_instance.proxy.public_ip
}

output "node1_public_ip" {
  description = "Primary app node public IP (set as GitHub Secret NODE1_HOST)"
  value       = aws_instance.app_node[0].public_ip
}

output "node1_private_ip" {
  description = "Primary app node private IP used by HAProxy"
  value       = aws_instance.app_node[0].private_ip
}

output "node2_public_ip" {
  description = "Backup app node public IP (set as GitHub Secret NODE2_HOST)"
  value       = aws_instance.app_node[1].public_ip
}

output "node2_private_ip" {
  description = "Backup app node private IP used by HAProxy"
  value       = aws_instance.app_node[1].private_ip
}
