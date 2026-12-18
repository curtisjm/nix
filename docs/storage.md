# Linux storage

**Provisioning is blocked until you identify the target disk and size each layout.** The host configurations can build before installation. Building a disko provisioning script requires the inventory in that host's `_hardware/disko.nix`.

| Host | Root at boot | Durable storage |
| --- | --- | --- |
| [ThinkPad](../modules/hosts/thinkpad/_hardware/disko.nix) | A fresh Btrfs subvolume | One LUKS2 container holds the compressed Btrfs filesystem, swap and a separate ext4 scratch volume. |
| [Office server](../modules/hosts/office-server/_hardware/disko.nix) | Size-limited tmpfs | A new UEFI Proxmox guest uses separate ext4 partitions. Leave the existing guest intact. |
| [Home server](../modules/hosts/home-server/_hardware/disko.nix) | Size-limited tmpfs | The single-disk UEFI layout is provisional. Confirm the architecture, firmware and disk inventory first. |

## Before provisioning

1. Check the target console and recovery access. Compare `lsblk -o NAME,SIZE,MODEL,SERIAL,FSTYPE,MOUNTPOINTS` with `ls -l /dev/disk/by-id`. Record the whole disk's stable path. A valid path alone cannot establish that you chose the right disk.
2. Set each size in whole GiB. On the servers, size the memory-backed root separately from the disk partitions. The 4 GiB evaluation default does not reserve RAM. Allow for the 1 GiB EFI partition and verify that the remainder covers home directories. Budget container data under `/persist` and Nix builds under `/nix`.
3. On the ThinkPad, measure RAM and peak swap usage. Reserve disk swap for both existing use and a future hibernation image. Zram has higher priority. Hibernation stays disabled until encrypted resume and signed boot pass hardware tests.
4. Measure free space and inode use with `df -h` and `df -i` during concurrent jobs. Choose a scratch size that handles both peaks. Review the resulting layout and confirm backups before any destructive step.

## Before switching

Each Linux host reads its encrypted `curtis-password-hash` from `secrets/hosts/<hostname>.yaml`. SOPS decrypts it before account creation using the root-only identity at `/persist/var/lib/sops-nix/key.txt`. Change the encrypted hash to rotate the password. A local `passwd` change disappears on reboot.

The switch check requires the host file and a nonempty identity. It rejects an empty password file but permits an absent one because first activation creates it. Verify decryption separately before installation. Test interactive sudo after two reboots.

The Mac keeps its existing accounts. Its dedicated SOPS identity lives at `/var/db/sops-nix/key.txt`. Both platforms disable SSH key imports for age and GnuPG.

## What survives a reboot

All three machines keep `/home`, `/nix`, `/persist`, `/var/log`, `/tmp`, `/var/tmp` and `/scratch` outside the root reset. Temporary files still expire. On the ThinkPad, Btrfs subvolumes share free space. On servers, files left on the tmpfs root consume memory until removed or rebooted.

Add each persistent file or directory to `environment.persistence."/persist"` in the module that owns it. Test a reboot. A rebuild alone leaves the root intact.

The ThinkPad keeps retired roots for 30 days. They share the system disk and cannot replace a backup. Follow the [recovery steps](../AGENTS.md#recover-a-file-from-a-retired-thinkpad-root) before the retention period expires.

## Run a large job

Use `with-scratch pytest` or `with-scratch make test` for jobs that create large temporary trees. The command gives the process a short, private `TMPDIR` on a separate filesystem. Programs that hardcode `/tmp` still use the system pool.

Keep worktrees and outputs outside the job directory. The wrapper removes the directory when the command exits, including after a failure. A directory lock protects running jobs from age-based cleanup. Abandoned files become eligible for cleanup after one day.

Run `journalctl -u storage-pressure` to inspect free space and inode counts. The timer checks every 15 minutes and reports usage of 90% or higher. Nix builds use `/nix/var/nix/builds`.

## Docker data and access

The three Linux hosts keep Docker images, named volumes and containerd state under `/persist`. Docker requires that mount before startup. Include named volumes in your backup plan.

Curtis can use the system Docker socket from local and SSH sessions. That access grants effective root privileges. Only run trusted Compose files and give the socket to containers you trust with the host.

Docker and Compose bind published ports to IPv4 loopback by default on the built-in bridge and newly created bridge networks. For example, `8080:80` serves the host at `127.0.0.1:8080`. An explicit host IP overrides the default. Check the listener before sharing a service. Existing networks keep their original settings.
