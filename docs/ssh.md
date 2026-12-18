# Connect over the tailnet

Each enrolled machine can open a shell, copy files and forward TCP ports as `curtis` on the other three. Agents have the same access. A work integration omitted on the home server may still be reachable through a shell on the office server.

## Enroll a device

Keep console access during enrollment. On each device, generate a distinct Ed25519 client key at `~/.ssh/id_ed25519` if one does not already exist. Keep the private key on that device. Verify the public fingerprint locally and put only the key type and public value in the matching slot in [the SSH module](../modules/security/ssh.nix). Each host excludes its own key. Until a peer has enrolled, the fleet SSH service stays off.

Join each device to the tailnet and limit port 22 to the selected peers in tailnet policy. Confirm the destination host fingerprint at its console before accepting it from a client. Removing a client key takes effect on each destination after activation. Revoke the device in Tailscale immediately if it goes missing.

## Check the listener

Linux accepts port 22 through `tailscale0`. The SSH service requires the persistent host key at `/persist/etc/ssh/ssh_host_ed25519_key`.

On the MacBook, keep Apple Remote Login off. A launchd job runs OpenSSH on `127.0.0.1:222`. A second job uses [Tailscale Serve](https://tailscale.com/docs/reference/tailscale-cli/serve) to forward tailnet TCP port 22 to that listener. Check `tailscale serve status` and confirm that no other job owns port 22.

From each enrolled device, run `ssh <peer> id -un` against the other three. Expect `curtis`. Copy a disposable file with `scp`, compare its contents and remove it. Verify that an unenrolled peer cannot sign in and that direct LAN and public connections fail over IPv4 and IPv6. Repeat after reboot and after reconnecting Tailscale.
