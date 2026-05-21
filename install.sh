#!/bin/bash

set -euo pipefail

echo "Installing VPN Lockout Guard..."

if [ "$EUID" -ne 0 ]; then
  echo "Please run as root" >&2
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

BINARY_SRC="$SCRIPT_DIR/src/vpn-lockout-guard"
SERVICE_SRC="$SCRIPT_DIR/systemd/vpn-lockout-guard.service"
CONFIG_SRC="$SCRIPT_DIR/config/vpn-lockout-guard.default"

BINARY_DIR="/usr/local/libexec/vpn-lockout-guard"
BINARY_DEST="$BINARY_DIR/vpn-lockout-guard"
SERVICE_NAME="vpn-lockout-guard"
SERVICE_DEST="/etc/systemd/system/${SERVICE_NAME}.service"
CONFIG_DEST="/etc/default/vpn-lockout-guard"

for path in "$BINARY_SRC" "$SERVICE_SRC" "$CONFIG_SRC"; do
  if [ ! -f "$path" ]; then
    echo "Required project file not found: $path" >&2
    exit 1
  fi
done

install -d -m 755 "$BINARY_DIR" /etc/systemd/system /etc/default
install -m 755 "$BINARY_SRC" "$BINARY_DEST"
install -m 644 "$SERVICE_SRC" "$SERVICE_DEST"

if [ ! -f "$CONFIG_DEST" ]; then
  install -m 644 "$CONFIG_SRC" "$CONFIG_DEST"
else
  echo "Keeping existing config: $CONFIG_DEST"
fi

systemctl daemon-reload
systemctl enable "${SERVICE_NAME}.service"
systemctl restart "${SERVICE_NAME}.service"

echo "Installation complete."
echo "Service status:"
systemctl status "${SERVICE_NAME}.service" --no-pager
