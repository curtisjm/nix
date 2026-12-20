# Connect over the tailnet

Each enrolled machine can open a shell, copy files and forward TCP ports as `curtis` on the other three. Agents have the same access. A work integration omitted on the home server may still be reachable through a shell on the office server.

Only the ThinkPad accepts the current `cm-server` key. Processes running as `curtis` there, including T3 agents, can connect with `ssh curtis@thinkpad-1` while the laptop is online. When enrolling the replacement `office-server`, remove the ThinkPad-only block in the SSH module in the same change.

## Enroll a device

Keep console access during enrollment. On each device, generate a distinct Ed25519 client key at `~/.ssh/id_ed25519` if one does not already exist. Keep the private key on that device. Verify the public fingerprint locally and put only the key type and public value in the matching slot in [the SSH module](../modules/security/ssh.nix). Each host excludes its own key. Until a peer has enrolled, the fleet SSH service stays off.

Join each device to the tailnet and limit port 22 to the selected peers in tailnet policy. Confirm the destination host fingerprint at its console before accepting it from a client. Removing a client key takes effect on each destination after activation. Revoke the device in Tailscale immediately if it goes missing.

## Check the listener

Linux accepts port 22 through `tailscale0`. The SSH service requires the persistent host key at `/persist/etc/ssh/ssh_host_ed25519_key`.

On the MacBook, keep Apple Remote Login off. A launchd job runs OpenSSH on `127.0.0.1:222`. A second job uses [Tailscale Serve](https://tailscale.com/docs/reference/tailscale-cli/serve) to forward tailnet TCP port 22 to that listener. Check `tailscale serve status` and confirm that no other job owns port 22.

From each enrolled device, run `ssh <peer> id -un` against the other three. Expect `curtis`. Copy a disposable file with `scp`, compare its contents and remove it. Verify that an unenrolled peer cannot sign in and that direct LAN and public connections fail over IPv4 and IPv6. Repeat after reboot and after reconnecting Tailscale.

## Share a web preview

Bind the application to `127.0.0.1`. For an HTTP server on port 3000, run `preview 3000` and authenticate with sudo. [Tailscale Serve](https://tailscale.com/docs/features/tailscale-serve) prints the HTTPS URL and keeps the session open. The tailnet needs HTTPS certificates enabled. Anyone allowed to reach that port by tailnet policy can use the preview. For a private connection, use SSH forwarding instead.

Press Ctrl+C to stop sharing. If the tailnet port is occupied, choose another local port. Leave other Serve routes in place. The command does not change the application's own listener or enable public Funnel.

To verify isolation, open two previews on different ports from an authorized laptop. Check that direct LAN connections fail. Stop one preview and confirm the other, any open Plannotator session and existing SSH routes still work.
