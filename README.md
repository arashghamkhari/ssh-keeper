# VPN Lockout Guard

**VPN Lockout Guard** is a lightweight Linux service that helps prevent inbound
connections from breaking when a full-tunnel VPN changes the server's default
route.

It marks new inbound connections that arrive through the server's main
non-VPN network interface, restores that mark on the matching reply packets,
and uses Linux policy routing to send those replies back through the same
public path.

## Features

- Keeps inbound public connections stable while a full-tunnel VPN is active
- Supports common VPN interfaces such as `tun*` and `wg*`
- Uses `iptables` connection marks and packet marks
- Uses a dedicated policy routing table for marked replies
- Runs as a `systemd` service
- Uses a simple environment-style config file at `/etc/default/vpn-lockout-guard`
- Includes install and uninstall scripts

## How It Works

VPN Lockout Guard runs in a continuous loop. On every check interval, it:

1. Finds the IPv4 default route that does not go through a VPN interface such as `tun*` or `wg*`.
2. Extracts the server's main non-VPN gateway and network interface.
3. Adds an `iptables` mangle rule that saves a connection mark on new inbound connections entering through that interface.
4. Adds an `iptables` mangle rule that restores the saved connection mark onto locally generated reply packets.
5. Replaces the default route in a dedicated policy routing table.
6. Adds an `ip rule` so packets with the configured mark use that table.
7. Sleeps for `CHECK_INTERVAL` seconds and repeats.

```mermaid
flowchart TD
    A[Start vpn-lockout-guard service] --> B[Load /etc/default/vpn-lockout-guard]
    B --> C[Find non-VPN default IPv4 route]
    C --> D[Extract main gateway and interface]
    D --> E[Mark new inbound connections on main interface]
    E --> F[Restore connection mark on reply packets]
    F --> G[Update dedicated routing table]
    G --> H[Ensure fwmark policy rule exists]
    H --> I[Sleep CHECK_INTERVAL]
    I --> C
```

Example route effect:

```text
Main gateway: 192.0.2.1
Main interface: eth0
Routing table: 100
Mark: 22

ip route replace default via 192.0.2.1 dev eth0 table 100
ip rule add fwmark 22 table 100
```

## Requirements

- Linux with `systemd`
- Root privileges
- Required commands:
  - `bash`
  - `ip`
  - `iptables`
  - `awk`
  - `sleep`

## Installation

Clone or copy the project to your server, then run:

```bash
sudo ./install.sh
```

The installer will:

- Install the executable to:

```text
/usr/local/libexec/vpn-lockout-guard/vpn-lockout-guard
```

- Install the `systemd` service to:

```text
/etc/systemd/system/vpn-lockout-guard.service
```

- Install the default config file, if it does not already exist:

```text
/etc/default/vpn-lockout-guard
```

- Reload `systemd`
- Enable the service at boot
- Restart the service
- Print the service status

## Configuration

The main configuration file is:

```bash
sudo nano /etc/default/vpn-lockout-guard
```

Default values:

```bash
CHECK_INTERVAL=10
TABLE_ID=100
MARK_ID=22
```

| Option | Default | Description |
| --- | --- | --- |
| `CHECK_INTERVAL` | `10` | Number of seconds between route and firewall checks. |
| `TABLE_ID` | `100` | Dedicated policy routing table used for marked replies. |
| `MARK_ID` | `22` | `fwmark` and `connmark` value used to tag inbound connections and their replies. |

After changing the configuration, restart the service:

```bash
sudo systemctl restart vpn-lockout-guard.service
```

Follow logs:

```bash
sudo journalctl -u vpn-lockout-guard.service -f
```

## Uninstallation

To remove VPN Lockout Guard:

```bash
sudo ./uninstall.sh
```

The uninstall script will:

- Stop and disable `vpn-lockout-guard.service`
- Remove the installed `systemd` service file
- Remove the installed executable
- Remove `/usr/local/libexec/vpn-lockout-guard` if it is empty
- Remove `/etc/default/vpn-lockout-guard`
- Remove legacy `ssh-keeper` service, binary, and config files if they exist
- Reload `systemd`

## Troubleshooting

### The service does not start

Check the service status and logs:

```bash
sudo systemctl status vpn-lockout-guard.service
sudo journalctl -u vpn-lockout-guard.service -n 100 --no-pager
```

### No non-VPN route is found

Check the available default routes:

```bash
ip -4 route show default
```

VPN Lockout Guard intentionally ignores default routes through `tun*` and `wg*`
interfaces. It needs a non-VPN default route so it can send marked replies
through the server's original public network path.

### The mark or routing table conflicts

If another service already uses the same mark or routing table, update
`MARK_ID` or `TABLE_ID` in `/etc/default/vpn-lockout-guard`, then restart the
service.

## Security Notes

- This tool changes routing behavior for marked inbound connections; review your firewall policy separately.
- Choose `MARK_ID` and `TABLE_ID` values that do not conflict with other policy routing tools on the server.
- This tool currently focuses on IPv4.
