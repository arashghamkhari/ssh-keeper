# SSH Keeper

**SSH Keeper** is a lightweight Linux service that keeps external SSH access reachable on servers where a VPN is installed and all traffic is routed through the VPN.

It is built for a common server administration problem: after enabling a full-tunnel VPN, the server's default route changes, and SSH connections from outside the VPN can break or become unreachable. SSH Keeper continuously detects the connected SSH client, adds a direct host route for that client through the server's original network gateway, and keeps the configured SSH port allowed in `iptables` when available.

## Table of Contents

- [Features](#features)
- [How It Works](#how-it-works)
- [Requirements](#requirements)
- [Installation](#installation)
- [Configuration](#configuration)
- [Service Management](#service-management)
- [Uninstallation](#uninstallation)
- [Troubleshooting](#troubleshooting)
- [Security Notes](#security-notes)
- [Project Structure](#project-structure)

## Features

- Keeps SSH reachable when a full-tunnel VPN changes the server's default route
- Supports VPN interfaces such as WireGuard `wg*` and tunnel `tun*`
- Detects the active SSH client IP on the configured SSH port
- Adds or replaces a `/32` host route for the SSH client through the main gateway
- Ensures an `iptables` rule exists for the configured SSH port when `iptables` is installed
- Runs as a `systemd` service
- Uses a simple environment-style config file at `/etc/default/ssh-keeper`
- Includes install and uninstall scripts

## How It Works

SSH Keeper runs in a continuous loop. On every check interval, it:

1. Finds the IPv4 default route that does not go through a VPN interface such as `tun*` or `wg*`.
2. Extracts the server's main gateway and network interface from that route.
3. Detects an established SSH connection on the configured SSH port.
4. Extracts the external SSH client's IPv4 address.
5. Adds or replaces a dedicated `/32` route for that SSH client through the original gateway.
6. Ensures the configured SSH port is allowed in the `iptables` `INPUT` chain, if `iptables` exists.
7. Sleeps for `CHECK_INTERVAL` seconds and repeats.

```mermaid
flowchart TD
    A[Start ssh-keeper service] --> B[Load /etc/default/ssh-keeper]
    B --> C[Find non-VPN default IPv4 route]
    C --> D[Extract main gateway and interface]
    D --> E[Find established SSH client IP]
    E --> F{Client IP and main route found?}
    F -- Yes --> G[Replace client /32 route via main gateway]
    F -- No --> H[Skip route update]
    G --> I{iptables available?}
    H --> I
    I -- Yes --> J[Ensure SSH INPUT rule exists]
    I -- No --> K[Skip firewall update]
    J --> L[Sleep CHECK_INTERVAL]
    K --> L
    L --> C
```

Example route effect:

```text
SSH client IP: 203.0.113.10
Main gateway: 192.0.2.1
Main interface: eth0

ip -4 route replace 203.0.113.10/32 via 192.0.2.1 dev eth0
```

This means the server can still reply to the external SSH client through the normal public network path, even when general outbound traffic is routed through the VPN.

## Requirements

- Linux with `systemd`
- Root privileges
- Required commands:
  - `bash`
  - `ip`
  - `ss`
  - `awk`
  - `sleep`
- Optional command:
  - `iptables`, used to keep the SSH port allowed in the firewall

## Installation

Clone or copy the project to your server, then run:

```bash
sudo ./install.sh
```

The installer will:

- Install the main executable to:

```text
/usr/local/libexec/ssh-keeper/ssh-keeper
```

- Install the `systemd` service to:

```text
/etc/systemd/system/ssh-keeper.service
```

- Install the default config file, if it does not already exist:

```text
/etc/default/ssh-keeper
```

- Reload `systemd`
- Enable the service at boot
- Restart the service
- Print the service status

## Configuration

The main configuration file is:

```bash
sudo nano /etc/default/ssh-keeper
```

Default values:

```bash
SSH_PORT=22
CHECK_INTERVAL=10
```

| Option | Default | Description |
| --- | --- | --- |
| `SSH_PORT` | `22` | The local SSH server port that should remain reachable. |
| `CHECK_INTERVAL` | `10` | Number of seconds between route and firewall checks. |

After changing the configuration, restart the service:

```bash
sudo systemctl restart ssh-keeper.service
```

Follow logs:

```bash
sudo journalctl -u ssh-keeper.service -f
```

## Uninstallation

To remove SSH Keeper:

```bash
sudo ./uninstall.sh
```

The uninstall script will:

- Stop the service if it is running
- Disable the service at boot
- Remove the `systemd` service file
- Remove the installed executable
- Remove `/usr/local/libexec/ssh-keeper` if it is empty
- Remove `/etc/default/ssh-keeper`
- Remove legacy binary paths from older versions if they exist
- Reload `systemd`

## Troubleshooting

### The service does not start

Check the service status and logs:

```bash
sudo systemctl status ssh-keeper.service
sudo journalctl -u ssh-keeper.service -n 100 --no-pager
```

### The SSH port is wrong

If your SSH server does not listen on port `22`, update `SSH_PORT` in `/etc/default/ssh-keeper`:

```bash
SSH_PORT=2222
```

Then restart the service:

```bash
sudo systemctl restart ssh-keeper.service
```

### No route is created

Make sure an SSH connection is established on the configured port:

```bash
ss -Htn state established
```

Also check the available default routes:

```bash
ip -4 route show default
```

SSH Keeper intentionally ignores default routes through `tun*` and `wg*` interfaces. It needs a non-VPN default route so it can send SSH replies through the server's original public network path.

### The iptables rule is not added

If `iptables` is not installed, this step is skipped automatically. If it is installed, check the `INPUT` rules:

```bash
sudo iptables -S INPUT
```

## Security Notes

- SSH Keeper allows the configured SSH port in `iptables`. Make sure `SSH_PORT` matches the SSH service you actually want to expose.
- Use SSH key authentication, disable password login where possible, and harden your `sshd` configuration.
- This tool is not a replacement for a complete firewall policy. Its purpose is to preserve administrative SSH access when routing changes.
- If multiple SSH clients are connected at the same time, the script uses the first valid IPv4 client it finds.
- SSH Keeper currently focuses on IPv4.
