locals {
  name_prefix = "${var.project_name}-${var.environment}"
  labels = {
    project     = var.project_name
    environment = var.environment
    managed_by  = "terraform"
  }
}

# --- Jaringan --------------------------------------------------------------
resource "docker_network" "edge" {
  name   = "${local.name_prefix}-edge"
  driver = "bridge"

  dynamic "labels" {
    for_each = local.labels
    content {
      label = labels.key
      value = labels.value
    }
  }
}

# --- Penyimpanan -------------------------------------------------------------
# Data transaksi PostgreSQL (tabel orders, order_events). DILINDUNGI dari destroy.
resource "docker_volume" "postgres_data" {
  name = "${local.name_prefix}-postgres-data"

  dynamic "labels" {
    for_each = local.labels
    content {
      label = labels.key
      value = labels.value
    }
  }

  lifecycle {
    prevent_destroy = true
  }
}

# Penyimpanan Docker Engine di dalam server target (image & layer build).
# Dipisah agar overlay2 berjalan di atas filesystem volume, bukan overlay-on-overlay.
resource "docker_volume" "docker_engine" {
  name = "${local.name_prefix}-docker-engine"
}

# --- Image server target (Ubuntu 22.04 + systemd + sshd) -------------------
resource "docker_image" "target" {
  name = "${local.name_prefix}-target:1.0"

  build {
    context    = "${path.module}/docker"
    dockerfile = "Dockerfile"
  }

  triggers = {
    dockerfile_sha = filesha256("${path.module}/docker/Dockerfile")
  }
}

# --- Server target -----------------------------------------------------------
resource "docker_container" "target" {
  name     = "${local.name_prefix}-target"
  image    = docker_image.target.image_id
  hostname = "${local.name_prefix}-target"
  restart  = "unless-stopped"
  must_run = true

  # Syarat menjalankan systemd + Docker Engine di dalam kontainer.
  privileged    = true
  cgroupns_mode = "host"
  tmpfs = {
    "/run"      = "rw,exec"
    "/run/lock" = "rw"
  }

  cpu_shares = var.cpu_count * 1024
  memory     = var.memory_mb

  volumes {
    host_path      = "/sys/fs/cgroup"
    container_path = "/sys/fs/cgroup"
    read_only      = false
  }

  volumes {
    volume_name    = docker_volume.docker_engine.name
    container_path = "/var/lib/docker"
  }

  volumes {
    volume_name    = docker_volume.postgres_data.name
    container_path = "/srv/ope-data/postgres"
  }

  # Registrasi kunci publik SSH yang akan dipakai Ansible.
  upload {
    file    = "/root/.ssh/authorized_keys"
    content = "${trimspace(var.ssh_public_key)}\n"
  }

  # Hanya port dari aturan default-deny yang dipublikasikan.
  dynamic "ports" {
    for_each = local.ingress_rules
    content {
      internal = ports.value.internal
      external = ports.value.external
      ip       = "127.0.0.1"
    }
  }

  networks_advanced {
    name = docker_network.edge.name
  }

  dynamic "labels" {
    for_each = local.labels
    content {
      label = labels.key
      value = labels.value
    }
  }

  depends_on = [terraform_data.firewall_guardrail]
}
