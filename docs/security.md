# Fleet security boundaries

All four machines trust the same user. Agents run with Curtis’s account permissions. An agent with an enrolled SSH key can run commands and copy files as Curtis on another machine. The [MCP groups](agent-integrations.md) control local discovery. Treat access to any one account as potential access to the others.

## Linux

- Nix builds use the sandbox. Only root has explicit daemon trust. Administrative sudo requires authentication.
- **Docker access grants effective root privileges.** Curtis can run containers without sudo on all three Linux hosts. Keep untrusted code away from the Docker socket. The [Docker decision](adr/0007-system-docker.md) explains why the fleet accepts this tradeoff.
- The firewall permits SSH on the tailnet interface after peer enrollment. Both servers accept T3 Code connections on TCP 3773 through `tailscale0`. T3 pairing is independent of SSH enrollment. The ThinkPad also permits guest DNS and DHCP on the default libvirt bridge. Docker has separate [port publishing rules](storage.md). Check published ports independently of the host firewall.
- Reading kernel logs directly requires privilege. Use `sudo dmesg` when investigating hardware. The baseline leaves kernel module loading, virtualization and container networking available.

## MacBook

The macOS application firewall is on, guest login is off and Touch ID can authenticate sudo. The yabai scripting addition has a separate grant for its pinned loader command. Check the existing Nix daemon’s trust on the [MacBook](macbook.md) because its installer manages that daemon.

## Change the policy

Review the [baseline assertions](../modules/checks/baseline.nix) and [interface rules](../modules/security/firewall.nix) with any privilege or listener change. Run `just check` from the development shell. For network changes, test both an allowed connection and a denied connection on a disposable guest. Keep console recovery available when changing [remote access](ssh.md).

Configuration checks cannot establish which devices your tailnet admits, what a signed-in cloud account exposes or which services an application starts at runtime. Check those on the enrolled device.
