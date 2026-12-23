# "VM" target: Ubuntu 22.04 + systemd + OpenSSH (multi-arsitektur: amd64 dan arm64).
# Docker Engine, UFW, user deploy dan konfigurasi lain TIDAK dipasang di sini - itu tugas Ansible.
FROM ubuntu:22.04

ENV container=docker \
    DEBIAN_FRONTEND=noninteractive

RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      systemd systemd-sysv dbus \
      openssh-server python3 python3-apt sudo ca-certificates iproute2 iptables \
 && rm -rf /var/lib/apt/lists/* \
 && mkdir -p /root/.ssh /run/sshd \
 && chmod 700 /root/.ssh \
 && systemctl enable ssh \
 && systemctl mask getty.target console-getty.service systemd-udevd.service \
      systemd-udev-trigger.service systemd-remount-fs.service \
      systemd-logind.service

# Akses awal (bootstrap) hanya dengan kunci publik; password root tidak diset.
RUN printf 'PermitRootLogin prohibit-password\nPasswordAuthentication no\n' > /etc/ssh/sshd_config.d/99-bootstrap.conf

STOPSIGNAL SIGRTMIN+3
EXPOSE 22 80 443
CMD ["/lib/systemd/systemd"]
