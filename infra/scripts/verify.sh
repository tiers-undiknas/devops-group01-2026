#!/usr/bin/env bash
# Bukti bahwa hasil deploy sehat dan aturan keamanan berlaku.
set -euo pipefail

INFRA_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tf_out() { terraform -chdir="$INFRA_DIR/terraform" output -raw "$1"; }

name="$(tf_out container_name)"
http_port="$(tf_out http_port)"
ssh_port="$(tf_out ssh_port)"
failed=0
pass() { echo "[LULUS] $*"; }
fail() { echo "[GAGAL] $*"; failed=1; }

for probe in live ready; do
  if curl -fsS --retry 5 --retry-delay 3 --retry-all-errors \
      "http://127.0.0.1:$http_port/healthz/$probe" >/dev/null; then
    pass "/healthz/$probe merespons 2xx"
  else
    fail "/healthz/$probe tidak sehat"
  fi
done

ports="$(docker port "$name")"
echo "$ports"
if grep -Eq '^(3000|5432|6379)/' <<<"$ports"; then
  fail "Port internal terpublikasi ke host"
else
  pass "Port 3000/5432/6379 tidak terpublikasi"
fi

if ssh -i "$INFRA_DIR/.ssh/ope_ed25519" -p "$ssh_port" -o BatchMode=yes -o ConnectTimeout=10 \
    -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o IdentitiesOnly=yes \
    -o LogLevel=ERROR root@127.0.0.1 true 2>/dev/null; then
  fail "Login root via SSH masih diterima"
else
  pass "Login root via SSH ditolak"
fi

echo "--- UFW"
docker exec "$name" ufw status verbose || fail "UFW tidak bisa dibaca"
echo "--- Kontainer di server target"
docker exec "$name" docker ps --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}'

exit "$failed"
