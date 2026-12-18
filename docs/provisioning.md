# Install a NixOS host

Use a clean, committed checkout in `nix develop`. Each invocation runs one stage. **Formatting destroys the selected disk.** Verify backups and a working recovery console first. Rehearse on a disposable guest before touching hardware.

## Choose the installer

- **ThinkPad** — Boot a trusted UEFI NixOS installer. Work locally as root. Keep an independent LUKS passphrase available. Prepare [boot signing](secure-boot.md) after formatting and before installation.
- **office-server** — Start a new UEFI Proxmox guest with a blank virtual disk and the NixOS installer. Leave the existing guest alone.
- **home-server** — Check the single-disk layout against the actual hardware. Prefer the UEFI installer. The optional `kexec` stage can replace a running Linux kernel with the installer. It interrupts all services and needs working root SSH outside Tailscale. If reconnection fails, return to the console and boot the ISO.

Commit the verified whole-disk by-id path and measured sizes in the host's `_hardware/disko.nix`. Compare the model, serial, size and partitions with `lsblk` at the console. Verify that no other attached disk has matching partition labels.

For servers, use a laptop with key-based root access to the installer. Get its Ed25519 fingerprint from the trusted console with `ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub -E sha256`. Check again after kexec. The installer needs network access to fetch age and SOPS from the locked Nixpkgs revision. SSH uses the default identity or agent and ignores your SSH config.

## Select one stage at a time

Run `python3 scripts/provision.py HOST STAGE --disk BY_ID`. For a server, append `--address IPV4 --installer SHA256:FINGERPRINT` every time. Use an address reachable without Tailscale.

1. **format** — Check the printed host, disk and commit before typing the confirmation. Disko mounts the new filesystems under `/mnt`. The helper creates the persistent identities there and prints their public values.
2. **verify** — Derive both values independently at the console with the commands below. Append `--ssh SHA256:FINGERPRINT --age RECIPIENT` to this and subsequent stages. The SSH fingerprint here belongs to the installed system. Keep using the installer fingerprint for `--installer`.
3. On the trusted laptop, [enroll the recipient](secrets.md), encrypt the host's `curtis-password-hash`, update affected ciphertext and [enroll a peer](ssh.md) for server access. Commit these changes. Use that exact revision on the controller or local installer. Verify the recovery key separately.
4. **install** — The helper checks committed recipients and target decryption before asking for confirmation. Servers reboot automatically. Reboot the ThinkPad from the console. Retain recovery access until two reboots preserve identity, interactive sudo, SSH and expected persistent data.

Run these commands as root on the installer with the pinned age package available.

```sh
ssh-keygen -y -f /mnt/persist/etc/ssh/ssh_host_ed25519_key | ssh-keygen -lf - -E sha256
age-keygen -y /mnt/persist/var/lib/sops-nix/key.txt
```

## Recover an interrupted install

If the filesystems are mounted, use **verify**. Use **keys** only to finish interrupted initial key creation before enrollment. After an installer reboot, use **resume** with the recorded public values. It mounts existing storage and checks both keys. Reestablish any signing bind mounts before installing. If an enrolled key is missing or differs, stop and recover the identity or repeat enrollment from trusted recovery material. Never repeat **format** to resume.

The Linux rehearsal in `python3 scripts/test-provision.py` uses synthetic disks and transport. It exercises real key creation and encryption. It cannot confirm console access, firmware behavior or the first boot.
