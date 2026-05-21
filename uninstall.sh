#!/bin/bash

set -euo pipefail

echo "Uninstalling VPN Lockout Guard..."

if [ "$EUID" -ne 0 ]; then
  echo "Please run as root" >&2
  exit 1
fi

SERVICE_NAME="vpn-lockout-guard"
SERVICE_FILE="/etc/systemd/system/${SERVICE_NAME}.service"
BINARY_FILE="/usr/local/libexec/vpn-lockout-guard/vpn-lockout-guard"
BINARY_DIR="/usr/local/libexec/vpn-lockout-guard"
CONFIG_FILE="/etc/default/vpn-lockout-guard"
LEGACY_SERVICE_NAME="ssh-keeper"
LEGACY_SERVICE_FILE="/etc/systemd/system/${LEGACY_SERVICE_NAME}.service"
LEGACY_BINARY_FILE="/usr/local/libexec/ssh-keeper/ssh-keeper"
LEGACY_BINARY_DIR="/usr/local/libexec/ssh-keeper"
LEGACY_BIN_BINARY_FILE="/usr/local/bin/ssh-keeper"
LEGACY_SH_BINARY_FILE="/usr/local/bin/ssh-keeper.sh"
LEGACY_CONFIG_FILE="/etc/default/ssh-keeper"

if systemctl is-active --quiet "$SERVICE_NAME"; then
  echo "Stopping service..."
  systemctl stop "$SERVICE_NAME"
fi

if systemctl is-active --quiet "$LEGACY_SERVICE_NAME" 2>/dev/null; then
  echo "Stopping legacy service..."
  systemctl stop "$LEGACY_SERVICE_NAME"
fi

if systemctl is-enabled --quiet "$SERVICE_NAME" 2>/dev/null; then
  echo "Disabling service..."
  systemctl disable "$SERVICE_NAME"
fi

if systemctl is-enabled --quiet "$LEGACY_SERVICE_NAME" 2>/dev/null; then
  echo "Disabling legacy service..."
  systemctl disable "$LEGACY_SERVICE_NAME"
fi

if [ -f "$SERVICE_FILE" ]; then
  echo "Removing systemd service..."
  rm -f "$SERVICE_FILE"
fi

if [ -f "$LEGACY_SERVICE_FILE" ]; then
  echo "Removing legacy systemd service..."
  rm -f "$LEGACY_SERVICE_FILE"
fi

if [ -f "$BINARY_FILE" ]; then
  echo "Removing binary..."
  rm -f "$BINARY_FILE"
fi

if [ -d "$BINARY_DIR" ]; then
  echo "Removing binary directory..."
  rmdir "$BINARY_DIR" 2>/dev/null || true
fi

if [ -f "$LEGACY_BINARY_FILE" ]; then
  echo "Removing legacy binary..."
  rm -f "$LEGACY_BINARY_FILE"
fi

if [ -d "$LEGACY_BINARY_DIR" ]; then
  echo "Removing legacy binary directory..."
  rmdir "$LEGACY_BINARY_DIR" 2>/dev/null || true
fi

if [ -f "$LEGACY_BIN_BINARY_FILE" ]; then
  echo "Removing legacy binary..."
  rm -f "$LEGACY_BIN_BINARY_FILE"
fi

if [ -f "$LEGACY_SH_BINARY_FILE" ]; then
  echo "Removing legacy binary..."
  rm -f "$LEGACY_SH_BINARY_FILE"
fi

if [ -f "$CONFIG_FILE" ]; then
  echo "Removing config..."
  rm -f "$CONFIG_FILE"
fi

if [ -f "$LEGACY_CONFIG_FILE" ]; then
  echo "Removing legacy config..."
  rm -f "$LEGACY_CONFIG_FILE"
fi

echo "Reloading systemd daemon..."
systemctl daemon-reload
systemctl reset-failed "$SERVICE_NAME" 2>/dev/null || true
systemctl reset-failed "$LEGACY_SERVICE_NAME" 2>/dev/null || true

echo "Uninstall complete."
