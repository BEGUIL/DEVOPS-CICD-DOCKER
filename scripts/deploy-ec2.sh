#!/usr/bin/env bash

set -euo pipefail

app_dir="$HOME/beguilzone"
cd "$app_dir"

if [[ ! -f docker-compose.yml || ! -f .env ]]; then
  echo "docker-compose.yml and .env must exist in $app_dir." >&2
  exit 1
fi

chmod 600 .env

run_root() {
  if [[ "$EUID" -eq 0 ]]; then
    "$@"
  else
    sudo -n "$@"
  fi
}

if ! command -v docker >/dev/null 2>&1 || ! run_root docker compose version >/dev/null 2>&1; then
  . /etc/os-release
  if [[ "${ID:-}" != "ubuntu" ]]; then
    echo "Automatic Docker installation requires Ubuntu; found ${PRETTY_NAME:-unknown}." >&2
    exit 1
  fi

  codename="${UBUNTU_CODENAME:-${VERSION_CODENAME:-}}"
  if [[ -z "$codename" ]]; then
    echo "Could not determine the Ubuntu release codename from /etc/os-release." >&2
    exit 1
  fi

  run_root apt-get update
  run_root apt-get install -y ca-certificates curl
  run_root install -m 0755 -d /etc/apt/keyrings
  run_root curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
  run_root chmod a+r /etc/apt/keyrings/docker.asc

  architecture="$(dpkg --print-architecture)"
  printf 'deb [arch=%s signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu %s stable\n' \
    "$architecture" "$codename" |
    run_root tee /etc/apt/sources.list.d/docker.list >/dev/null

  run_root apt-get update
  run_root apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
fi

run_root systemctl enable --now docker
run_root docker compose pull
run_root docker compose up -d --remove-orphans
run_root docker compose ps
