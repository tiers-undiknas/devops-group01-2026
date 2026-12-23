# Infrastructure as Code — Order Processing Engine

Terraform membuat "VM" lokal berupa kontainer Docker (Ubuntu 22.04 + systemd + sshd).
Ansible lalu melakukan hardening, memasang Docker, dan menjalankan seluruh layanan di dalamnya.

```
deploy.sh -> Terraform -> inventory.ini -> Ansible (hardening, docker, app) -> verify.sh
```

## Struktur

| Folder | Isi |
|---|---|
| `terraform/` | Jaringan, volume, image dan kontainer target, guardrail port |
| `ansible/` | Role `hardening`, `docker`, `app`; kredensial di Ansible Vault |
| `scripts/` | `deploy.sh`, `verify.sh`, `destroy.sh` |

## Prasyarat

- Linux atau WSL2 Ubuntu, dengan Docker yang bisa diakses (`docker info`)
- Terraform >= 1.5, Ansible (ansible-core terbaru, disarankan lewat `pipx`)
- `rsync`, `curl`, `openssh-client`
- Password Ansible Vault di `infra/ansible/.vault_pass` (jangan di-commit)
- Port host 2222, 8080, 8443 kosong
- Repo berada di filesystem Linux (`~`), bukan `/mnt/c` atau `/mnt/d`

## Penggunaan

Jalankan dari akar repo.

```bash
./infra/scripts/deploy.sh                 # deploy
./infra/scripts/deploy.sh --idempotency   # deploy + uji idempotensi
./infra/scripts/verify.sh                 # verifikasi ulang
./infra/scripts/destroy.sh                # hapus server target
```

Aplikasi: <http://localhost:8080>

## Keamanan

- Hanya port 22, 80, 443 target yang dipetakan, ke `127.0.0.1` (2222, 8080, 8443).
- Terraform menolak aturan ingress untuk port 3000, 5432, 6379.
- UFW default-deny; login root dan password SSH dimatikan setelah provisi.
- `.vault_pass`, `inventory.ini`, `infra/.ssh/`, dan state Terraform di-ignore Git.

## Data

`destroy.sh` mempertahankan volume `ope-dev-docker-engine` dan `ope-dev-postgres-data`.
Data PostgreSQL saat ini tersimpan di volume Compose `pgdata`, di dalam `ope-dev-docker-engine`.
Volume `ope-dev-postgres-data` (`prevent_destroy`) belum dipakai oleh Compose.

## Troubleshooting

| Gejala | Solusi |
|---|---|
| `Decryption failed` | Isi `.vault_pass` salah |
| `port is already allocated` | Hentikan proses/kontainer yang memakai port, atau ubah `host_*_port` di `terraform.tfvars` |
| UFW gagal di dalam kontainer | Set `hardening_ufw_enabled: false` dan catat di laporan |
| `ansible.cfg` diabaikan / kunci SSH ditolak | Pindahkan repo ke `~` |
