# Nix fleet

This flake defines three NixOS machines and one Mac. Each host selects its roles and activates its Home Manager configuration with the system.

**Before installation**, verify the target disk and test recovery from backup. The checkout ships without enrolled credentials or SSH peers. Complete the [Linux provisioning steps](docs/provisioning.md) and review [ThinkPad boot signing](docs/secure-boot.md) before installing Linux. On the [MacBook](docs/macbook.md), preview Homebrew removals before activation.

## Machines

| Host | Platform | Role |
| --- | --- | --- |
| [thinkpad](modules/hosts/thinkpad/default.nix) | x86_64 Linux | Laptop workstation |
| [mbp](modules/hosts/mbp/default.nix) | Apple silicon | macOS workstation with an existing Nix daemon |
| [office-server](modules/hosts/office-server/default.nix) | x86_64 Linux | Office development server in a Proxmox VM |
| [home-server](modules/hosts/home-server/default.nix) | x86_64 Linux | Home development server with a Ryzen 7 3700X and one 500 GB NVMe SSD |

## Module structure

[flake.nix](flake.nix) loads every Nix module under [modules](modules) through import-tree. A path component that starts with an underscore excludes the file from discovery. Each Linux host imports its own hardware files directly.

[Roles](modules/roles) group settings that machines share. A host lists its roles in its system constructor. Both server hosts select `remote-server`. Only `office-server` enables the QEMU guest agent.

[Home Manager checks](modules/checks/home.nix) expose each user's activation package on the matching platform. The check builds the same package the system activates.

## Operations

- [Restore user data and verify first login](docs/recovery.md)
- [Storage layouts and recovery](docs/storage.md)
- [Rebuild locally or deploy to a server](docs/operations.md)
- [Enroll SOPS recipients](docs/secrets.md)
- [Connect over the tailnet](docs/ssh.md)
- [Review firewall and privilege settings](docs/security.md)

## Daily use

- [Use ThinkPad shortcuts and screen capture](docs/desktop.md)
- [Switch themes and retry failed reloads](docs/themes.md)
- [Check GTK and Qt theme support](docs/toolkit.md)
- [Change terminal and coding client colors](docs/cli-colors.md)
- [Configure agent integrations](docs/agent-integrations.md)
- [Navigate and format code in Neovim](docs/neovim.md)

## Contributing

- [Check a change](AGENTS.md)
- [Read the architecture decisions](docs/adr)
