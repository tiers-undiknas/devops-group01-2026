#!/usr/bin/env bash
# Hapus server target, image, dan jaringan. Volume data sengaja dipertahankan.
set -euo pipefail

INFRA_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PUB="$INFRA_DIR/.ssh/ope_ed25519.pub"
[[ -f "$PUB" ]] || { echo "ERROR: $PUB tidak ada (belum pernah deploy dari folder ini)." >&2; exit 1; }
TF_VAR_ssh_public_key="$(cat "$PUB")"
export TF_VAR_ssh_public_key

read -r -p "Ketik 'hapus' untuk menghapus server target: " answer
[[ "$answer" == "hapus" ]] || { echo "Dibatalkan."; exit 0; }

# -target dipakai karena volume postgres ber-prevent_destroy akan menggagalkan destroy penuh.
terraform -chdir="$INFRA_DIR/terraform" destroy -auto-approve \
  -target=docker_container.target \
  -target=docker_image.target \
  -target=docker_network.edge
rm -f "$INFRA_DIR/ansible/inventory.ini"
