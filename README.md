# Homelab worker workspace

Local workspace for Cursor Cloud Agent on this server.

## Reconnect after reboot

The Cursor worker is managed by systemd so it comes back after reboots and
restarts itself after failures:

- `cursor-agent-worker.service` starts the `homelab` worker from this workspace.
- `cursor-agent-worker-reconnect.timer` runs a watchdog check shortly after boot
  and every five minutes after that.
- `scripts/health-check.sh` verifies the service, restart policy, network-online
  ordering, Cursor login, Git remote, and API reachability.

Install or repair the reconnect setup with:

```bash
sudo /DATA/projects/my-app/scripts/install-worker-reconnect.sh
```

Check it at any time with:

```bash
/DATA/projects/my-app/scripts/health-check.sh
```
