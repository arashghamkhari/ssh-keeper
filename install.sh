#!/bin/bash

set -euo pipefail

echo "Installing SSH Keeper..."

if [ "$EUID" -ne 0 ]; then
  echo "Please run as root" >&2
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

BINARY_SRC="$SCRIPT_DIR/ssh-keeper"
SERVICE_SRC="$SCRIPT_DIR/ssh-keeper.service"
CONFIG_SRC="$SCRIPT_DIR/ssh-keeper.default"

BINARY_DEST="/usr/local/libexec/ssh-keeper/ssh-keeper"
SERVICE_DEST="/etc/systemd/system/ssh-keeper.service"
CONFIG_DEST="/etc/default/ssh-keeper"

for path in "$BINARY_SRC" "$SERVICE_SRC" "$CONFIG_SRC"; do
  if [ ! -f "$path" ]; then
    echo "Required project file not found: $path" >&2
    exit 1
  fi
done

install -d -m 755 /usr/local/libexec/ssh-keeper /etc/systemd/system /etc/default
install -m 755 "$BINARY_SRC" "$BINARY_DEST"
install -m 644 "$SERVICE_SRC" "$SERVICE_DEST"

if [ ! -f "$CONFIG_DEST" ]; then
  install -m 644 "$CONFIG_SRC" "$CONFIG_DEST"
else
  echo "Keeping existing config: $CONFIG_DEST"
fi

systemctl daemon-reload
systemctl enable ssh-keeper.service
systemctl restart ssh-keeper.service

echo "Installation complete."
echo "Service status:"
systemctl status ssh-keeper.service --no-pager
