# Nix fleet

This flake defines three NixOS machines and one Mac. Each host selects its roles and activates its Home Manager configuration with the system.

**The configurations are under construction.** Disk layouts, credentials, and remote access are incomplete. Do not install or activate this revision.

## Machines

| Host | Platform | Role |
| --- | --- | --- |
| [thinkpad](modules/hosts/thinkpad/default.nix) | x86_64 Linux | Laptop workstation |
| [mbp](modules/hosts/mbp/default.nix) | Apple silicon | macOS workstation with an existing Nix daemon |
| [office-server](modules/hosts/office-server/default.nix) | x86_64 Linux | Office development server in a Proxmox VM |
| [home-server](modules/hosts/home-server/default.nix) | x86_64 Linux, provisional | Home development server pending hardware inventory |

## Module structure

[flake.nix](flake.nix) loads every Nix module under [modules](modules) through import-tree. A path component that starts with an underscore excludes the file from discovery. Each Linux host imports its own hardware files directly.

[Roles](modules/roles) group settings that machines share. A host lists its roles in its system constructor. Both server hosts select `remote-server`. Only `office-server` enables the QEMU guest agent.

[Home Manager checks](modules/checks/home.nix) expose each user's activation package on the matching platform. The check builds the same package the system activates.

## Further reading

- [Restore user data and verify first login](docs/recovery.md)
- [Switch themes and retry failed reloads](docs/themes.md)
- [Storage layouts and recovery](docs/storage.md)
- [Update a laptop or deploy to a server](docs/operations.md)
- [Enroll SOPS recipients](docs/secrets.md)
- [Connect over the tailnet](docs/ssh.md)
- [Navigate and format code in Neovim](docs/neovim.md)
- [How projects select their toolchains](docs/adr/0003-project-toolchains.md)
- [How to check a change](AGENTS.md)
- [Why hosts select named modules](docs/adr/0001-host-selection.md)
- [Why Home Manager runs with the system](docs/adr/0002-integrated-home.md)
- [Agent integrations by machine](docs/agent-integrations.md)
- [Why machines select integrations](docs/adr/0004-machine-integrations.md)
