#!/usr/bin/env bash
# Orkestrasi satu perintah: Terraform (server target) -> inventaris -> Ansible -> verifikasi.
#   ./infra/scripts/deploy.sh                 deploy
#   ./infra/scripts/deploy.sh --idempotency   deploy lalu buktikan run kedua tanpa perubahan
set -euo pipefail

INFRA_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TF_DIR="$INFRA_DIR/terraform"
ANSIBLE_DIR="$INFRA_DIR/ansible"
SSH_KEY="$INFRA_DIR/.ssh/ope_ed25519"

log() { printf '\n==> %s\n' "$*"; }
die() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

CHECK_IDEMPOTENCY=false
case "${1:-}" in
  "") ;;
  --idempotency) CHECK_IDEMPOTENCY=true ;;
  *) die "Argumen tidak dikenal: $1" ;;
esac

log "Cek prasyarat"
for cmd in docker terraform ansible-playbook ansible-galaxy ssh ssh-keygen rsync curl; do
  command -v "$cmd" >/dev/null || die "'$cmd' belum terpasang (lihat infra/README.md)."
done
docker info >/dev/null 2>&1 || die "Docker daemon tidak bisa diakses. Nyalakan Docker Desktop + integrasi WSL."
[[ -f "$ANSIBLE_DIR/.vault_pass" ]] || die "infra/ansible/.vault_pass belum ada. Minta password Vault ke pembuat PR 2."

# Ansible mengabaikan ansible.cfg di folder world-writable, dan SSH menolak kunci
# yang izinnya terlalu longgar. Keduanya terjadi di /mnt/c dan /mnt/d pada WSL.
perm="$(stat -c '%a' "$ANSIBLE_DIR")"
(( (8#$perm & 2) == 0 )) || die "Folder ansible world-writable. Clone repo ke home WSL (~), bukan /mnt/c atau /mnt/d."
chmod 600 "$ANSIBLE_DIR/.vault_pass"

log "Siapkan kunci SSH"
mkdir -p "$INFRA_DIR/.ssh"
chmod 700 "$INFRA_DIR/.ssh"
[[ -f "$SSH_KEY" ]] || ssh-keygen -q -t ed25519 -N "" -C "ope-ansible" -f "$SSH_KEY"
chmod 600 "$SSH_KEY"
TF_VAR_ssh_public_key="$(cat "$SSH_KEY.pub")"
export TF_VAR_ssh_public_key

log "Terraform: provisi server target"
terraform -chdir="$TF_DIR" init -input=false
terraform -chdir="$TF_DIR" validate
terraform -chdir="$TF_DIR" apply -input=false -auto-approve

tf_out() { terraform -chdir="$TF_DIR" output -raw "$1"; }

log "Buat inventaris Ansible dari terraform output"
cat > "$ANSIBLE_DIR/inventory.ini" <<INV
# Dihasilkan otomatis oleh infra/scripts/deploy.sh - jangan di-commit.
[target]
$(tf_out container_name) ansible_host=$(tf_out target_host) ansible_port=$(tf_out ssh_port) ansible_ssh_private_key_file=../.ssh/ope_ed25519 bootstrap_user=$(tf_out bootstrap_user)

[target:vars]
ansible_ssh_common_args='-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null'
app_cors_origin=http://localhost:$(tf_out http_port)
INV

log "Ansible: pasang collection dan jalankan playbook"
cd "$ANSIBLE_DIR"
ansible-galaxy collection install -r requirements.yml
ansible-playbook site.yml

if [[ "$CHECK_IDEMPOTENCY" == true ]]; then
  log "Uji idempotensi: run kedua"
  run_log="$(mktemp)"
  trap 'rm -f "$run_log"' EXIT
  ANSIBLE_NOCOLOR=1 ansible-playbook site.yml | tee "$run_log"
  grep -Eq 'changed=0 ' "$run_log" || die "Ansible belum idempoten (changed > 0)."
  terraform -chdir="$TF_DIR" plan -input=false -detailed-exitcode \
    || die "Terraform masih mendeteksi perubahan atau gagal."
fi

log "Verifikasi"
"$INFRA_DIR/scripts/verify.sh"
