# ------------------------------------------------------------------------------
# Kebijakan keamanan jaringan: DEFAULT-DENY
#
# Di cloud, ini adalah security group / cloud firewall. Pada target lokal berbasis
# Docker, "firewall" adalah daftar port yang boleh dipublikasikan ke host. Port
# yang tidak ada di daftar ini TIDAK dipetakan sama sekali -> tidak terjangkau.
# ------------------------------------------------------------------------------
locals {
  # Port internal seed project yang dilarang terbuka ke publik.
  forbidden_public_ports = {
    3000 = "REST API (Express)"
    5432 = "PostgreSQL"
    6379 = "Redis"
  }

  # Satu-satunya ingress publik yang diizinkan.
  ingress_rules = {
    ssh   = { internal = 22, external = var.host_ssh_port, desc = "SSH (Ansible)" }
    http  = { internal = 80, external = var.host_http_port, desc = "HTTP (Nginx frontend)" }
    https = { internal = 443, external = var.host_https_port, desc = "HTTPS" }
  }
}

# Guardrail: plan GAGAL bila ada aturan ingress yang membuka port internal seed project.
resource "terraform_data" "firewall_guardrail" {
  input = local.ingress_rules

  lifecycle {
    precondition {
      condition = length([
        for r in values(local.ingress_rules) : r
        if contains(keys(local.forbidden_public_ports), tostring(r.internal))
      ]) == 0
      error_message = "Port internal (3000/5432/6379) dilarang dibuka ke publik."
    }
  }
}
