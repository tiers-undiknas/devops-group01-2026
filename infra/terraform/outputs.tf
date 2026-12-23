# Metadata dinamis yang dikonsumsi scripts/deploy.sh -> inventaris Ansible.
output "target_host" {
  description = "Alamat host untuk SSH (loopback; port dipetakan oleh Docker)."
  value       = "127.0.0.1"
}

output "ssh_port" {
  description = "Port SSH di host."
  value       = var.host_ssh_port
}

output "bootstrap_user" {
  description = "User awal (sebelum hardening menutup login root)."
  value       = "root"
}

output "container_name" {
  description = "Nama kontainer server target."
  value       = docker_container.target.name
}

output "http_port" {
  description = "Port HTTP publik (frontend) di host."
  value       = var.host_http_port
}

output "postgres_volume" {
  description = "Volume persisten data PostgreSQL (prevent_destroy)."
  value       = docker_volume.postgres_data.name
}

output "environment" {
  description = "Lingkungan target."
  value       = var.environment
}
