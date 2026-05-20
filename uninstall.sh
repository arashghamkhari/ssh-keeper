#!/bin/bash

set -e

echo "Uninstalling SSH Keeper..."

if [ "$EUID" -ne 0 ]; then
  echo "Please run as root"
  exit 1
fi

SERVICE_NAME="ssh-keeper"
SERVICE_FILE="/etc/systemd/system/${SERVICE_NAME}.service"
BINARY_FILE="/usr/local/bin/ssh-keeper.sh"

if systemctl is-active --quiet $SERVICE_NAME; then
  echo "Stopping service..."
  systemctl stop $SERVICE_NAME
fi

if systemctl is-enabled --quiet $SERVICE_NAME 2>/dev/null; then
  echo "Disabling service..."
  systemctl disable $SERVICE_NAME
fi

if [ -f "$SERVICE_FILE" ]; then
  echo "Removing systemd service..."
  rm -f "$SERVICE_FILE"
fi

if [ -f "$BINARY_FILE" ]; then
  echo "Removing binary..."
  rm -f "$BINARY_FILE"
fi

echo "Reloading systemd daemon..."
systemctl daemon-reload

echo "Uninstall complete."
