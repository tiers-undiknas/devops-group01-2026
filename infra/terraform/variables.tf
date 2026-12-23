variable "environment" {
  description = "Lingkungan target. Hanya nilai yang sah yang diterima."
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "environment harus salah satu dari: dev, staging, prod."
  }
}

variable "project_name" {
  description = "Prefiks nama seluruh sumber daya."
  type        = string
  default     = "ope"

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,20}$", var.project_name))
    error_message = "project_name: huruf kecil/angka/tanda hubung, 2-21 karakter, diawali huruf."
  }
}

variable "docker_host" {
  description = "Endpoint Docker daemon. Kosong = default lingkungan."
  type        = string
  default     = ""
}

# --- Spesifikasi komputasi untuk 5 kontainer seed project -------------------
variable "cpu_count" {
  description = "Jumlah CPU untuk server target (api, worker, frontend, postgres, redis)."
  type        = number
  default     = 2

  validation {
    condition     = var.cpu_count >= 2 && var.cpu_count <= 8
    error_message = "cpu_count minimal 2 (build npm + 5 kontainer), maksimal 8."
  }
}

variable "memory_mb" {
  description = "Batas RAM server target (MB)."
  type        = number
  default     = 3072

  validation {
    condition     = var.memory_mb >= 2048
    error_message = "memory_mb minimal 2048 agar build frontend/backend dan 5 kontainer muat."
  }
}

# --- Akses SSH untuk Ansible -------------------------------------------------
variable "ssh_public_key" {
  description = "Isi kunci publik SSH (dipakai Ansible). Dibuat oleh scripts/deploy.sh."
  type        = string

  validation {
    condition     = can(regex("^(ssh-ed25519|ssh-rsa|ecdsa-sha2-nistp[0-9]+) ", var.ssh_public_key))
    error_message = "ssh_public_key harus berformat kunci publik OpenSSH."
  }
}

# --- Jaringan: default-deny --------------------------------------------------
variable "host_ssh_port" {
  description = "Port host yang diteruskan ke SSH (22) server target."
  type        = number
  default     = 2222
}

variable "host_http_port" {
  description = "Port host yang diteruskan ke HTTP (80) server target (Nginx frontend)."
  type        = number
  default     = 8080
}

variable "host_https_port" {
  description = "Port host yang diteruskan ke HTTPS (443) server target."
  type        = number
  default     = 8443
}

# --- Kredensial opsional (registry privat) -----------------------------------
variable "registry_address" {
  description = "Alamat registry privat (opsional)."
  type        = string
  default     = "registry-1.docker.io"
}

variable "registry_username" {
  description = "Username registry privat (opsional)."
  type        = string
  default     = ""
}

variable "registry_token" {
  description = "Token registry privat (opsional). Jangan commit nilai nyata."
  type        = string
  default     = ""
  sensitive   = true
}
