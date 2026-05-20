#!/bin/bash

set -e

echo "Installing SSH Keeper..."

if [ "$EUID" -ne 0 ]; then
  echo "Please run as root"
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

install -m 755 "$SCRIPT_DIR/bin/ssh-keeper.sh" /usr/local/bin/ssh-keeper.sh
install -m 644 "$SCRIPT_DIR/systemd/ssh-keeper.service" /etc/systemd/system/ssh-keeper.service

systemctl daemon-reload
systemctl enable ssh-keeper.service
systemctl start ssh-keeper.service

echo "Installation complete."
echo "Service status:"
systemctl status ssh-keeper.service --no-pager
