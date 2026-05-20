#!/bin/bash

set -euo pipefail

echo "Uninstalling SSH Keeper..."

if [ "$EUID" -ne 0 ]; then
  echo "Please run as root" >&2
  exit 1
fi

SERVICE_NAME="ssh-keeper"
SERVICE_FILE="/etc/systemd/system/${SERVICE_NAME}.service"
BINARY_FILE="/usr/local/libexec/ssh-keeper/ssh-keeper"
BINARY_DIR="/usr/local/libexec/ssh-keeper"
LEGACY_BIN_BINARY_FILE="/usr/local/bin/ssh-keeper"
LEGACY_BINARY_FILE="/usr/local/bin/ssh-keeper.sh"
CONFIG_FILE="/etc/default/ssh-keeper"

if systemctl is-active --quiet "$SERVICE_NAME"; then
  echo "Stopping service..."
  systemctl stop "$SERVICE_NAME"
fi

if systemctl is-enabled --quiet "$SERVICE_NAME" 2>/dev/null; then
  echo "Disabling service..."
  systemctl disable "$SERVICE_NAME"
fi

if [ -f "$SERVICE_FILE" ]; then
  echo "Removing systemd service..."
  rm -f "$SERVICE_FILE"
fi

if [ -f "$BINARY_FILE" ]; then
  echo "Removing binary..."
  rm -f "$BINARY_FILE"
fi

if [ -d "$BINARY_DIR" ]; then
  echo "Removing binary directory..."
  rmdir "$BINARY_DIR" 2>/dev/null || true
fi

if [ -f "$LEGACY_BIN_BINARY_FILE" ]; then
  echo "Removing legacy binary..."
  rm -f "$LEGACY_BIN_BINARY_FILE"
fi

if [ -f "$LEGACY_BINARY_FILE" ]; then
  echo "Removing legacy binary..."
  rm -f "$LEGACY_BINARY_FILE"
fi

if [ -f "$CONFIG_FILE" ]; then
  echo "Removing config..."
  rm -f "$CONFIG_FILE"
fi

echo "Reloading systemd daemon..."
systemctl daemon-reload
systemctl reset-failed "$SERVICE_NAME" 2>/dev/null || true

echo "Uninstall complete."
