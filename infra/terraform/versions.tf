# Versi Terraform & provider. Target lokal = kontainer Docker (kreuzwerker/docker)
# yang berperan sebagai "VM" Ubuntu + systemd + sshd.
terraform {
  required_version = ">= 1.5.0"

  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.0"
    }
  }
}

provider "docker" {
  # Kosong = pakai DOCKER_HOST / socket bawaan. Windows (Docker Desktop):
  # jalankan dari WSL2, atau isi npipe:////./pipe/docker_engine.
  host = var.docker_host != "" ? var.docker_host : null

  # Registry privat opsional: aktif bila registry_username diisi (token = sensitive).
  dynamic "registry_auth" {
    for_each = var.registry_username != "" ? [1] : []
    content {
      address  = var.registry_address
      username = var.registry_username
      password = var.registry_token
    }
  }
}
