#!/usr/bin/env python3
"""Run one operator-selected installation stage, from a committed fleet checkout."""

import argparse
import ipaddress
import json
import os
import re
import runpy
import shlex
import subprocess
import sys
import tempfile
from pathlib import Path

import yaml


def require(condition, message):
    if not condition:
        sys.exit(message)


def output(*args, data=None):
    return subprocess.check_output(args, input=data).decode().strip()


def connection(args, directory):
    if args.host == "thinkpad":
        require(not args.address and not args.installer, "ThinkPad installation is local")
        return []
    require(
        args.address and args.installer,
        "Need --address and --installer from the console",
    )
    ip = ipaddress.IPv4Address(args.address)
    require(
        not (ip.is_loopback or ip.is_unspecified or ip in ipaddress.ip_network("100.64.0.0/10")),
        "Use an address reachable independently of Tailscale",
    )
    line = output("ssh-keyscan", "-q", "-T", "5", "-t", "ed25519", args.address)
    require(
        re.fullmatch(re.escape(args.address) + r" ssh-ed25519 [A-Za-z0-9+/=]+", line),
        "Expected exactly one Ed25519 installer key",
    )
    key = line.split(" ", 1)[1]
    fingerprint = output("ssh-keygen", "-lf", "-", "-E", "sha256", data=key.encode()).split()[1]
    require(fingerprint == args.installer, "Installer console fingerprint mismatch")
    known = directory / "known_hosts"
    require(not re.search(r"\s", str(known)), "Use a temporary directory without spaces")
    known.write_text(line + "\n")
    os.environ["FLEET_KNOWN_HOSTS"] = str(known)
    os.environ.pop("SSH_PRIVATE_KEY", None)
    return [
        "ssh",
        "-F",
        "/dev/null",
        "-o",
        "BatchMode=yes",
        "-o",
        "StrictHostKeyChecking=yes",
        "-o",
        "GlobalKnownHostsFile=/dev/null",
        "-o",
        f"UserKnownHostsFile={known}",
        f"root@{ip}",
    ]


def enrollment(revision, host, recipient, directory):
    scan = runpy.run_path("scripts/scan-credentials.py")
    files = {}
    records = output("git", "ls-tree", "-rz", revision, "--", ".sops.yaml", "secrets")
    for record in records.split("\0")[:-1]:
        header, name = record.split("\t", 1)
        mode, kind, oid = header.split()
        require(
            mode.startswith("100") and kind == "blob",
            "Expected regular encrypted files",
        )
        files[Path(name)] = subprocess.check_output(["git", "cat-file", "blob", oid])
    policy = files.pop(Path(".sops.yaml"))
    allowed = scan["recipient_sets"](policy)
    require(
        allowed and yaml.safe_load(policy)["keys"][host] == recipient,
        "Commit the verified hybrid recipient in .sops.yaml",
    )
    password = Path(f"secrets/hosts/{host}.yaml")
    require(password in files, f"Commit {password} with the encrypted password hash")
    for path, data in files.items():
        fixture = directory / path
        fixture.parent.mkdir(parents=True, exist_ok=True)
        fixture.write_bytes(data)
        require(
            path in allowed and scan["valid_secret"](fixture, allowed[path]),
            f"Invalid hybrid ciphertext or recipients for {path}",
        )
    return {path: data for path, data in files.items() if recipient in allowed[path]}


def run(args, directory):
    host, stage = args.host, args.stage
    require(stage != "kexec" or host == "home-server", "Only home-server supports kexec")
    require(not output("git", "status", "--porcelain"), "Use a clean committed checkout")
    revision = output("git", "rev-parse", "--verify", "HEAD^{commit}")
    flake = "git+" + Path.cwd().as_uri() + "?rev=" + revision
    config = f"{flake}#nixosConfigurations.{host}.config"
    disk = output(
        "nix",
        "eval",
        "--no-update-lock-file",
        "--raw",
        f"{config}.disko.devices.disk.{host}.device",
    )
    require(disk == args.disk, "Console disk does not match committed inventory")
    if stage in ("verify", "install", "resume"):
        require(args.ssh and args.age, "Supply --ssh and --age from the console")
    ssh = connection(args, directory)
    script = Path("scripts/provision-target.sh").read_text()

    def target(action, data=None):
        command = ["bash", "-c", script, "provision", action, host, disk, "/mnt"]
        if ssh and action != "kexec":
            lock = json.loads(Path("flake.lock").read_text())["nodes"]
            rev = lock[lock["root"]["inputs"]["nixpkgs"]]["locked"]["rev"]
            pin = f"github:NixOS/nixpkgs/{rev}"
            command = [
                "nix", "--extra-experimental-features", "nix-command flakes",
                "shell", f"{pin}#age", f"{pin}#sops", "-c", *command,
            ]
        return output(*(ssh + [shlex.join(command)] if ssh else command), data=data)

    def confirm():
        print(f"{host}  {args.address or 'local'}  {disk}  {revision}")
        if host == "office-server":
            print("Confirm a NEW Proxmox guest and disk at the ISO console.")
        print("Confirm backups, recovery console, disk serial and access between stages.")
        phrase = f"{stage} {host} {disk}"
        require(input(f"Type '{phrase}' to continue: ") == phrase, "Cancelled")

    def anywhere(phases, *extra):
        subprocess.run(
            [
                "nix",
                "run",
                "--no-update-lock-file",
                f"{flake}#provision-installer",
                "--",
                "--flake",
                f"{flake}#{host}",
                "--target-host",
                ssh[-1],
                "--phases",
                phases,
                *extra,
            ],
            check=True,
        )

    if stage == "kexec":
        target(stage)
        confirm()
        anywhere("kexec")
        return
    if stage in ("format", "resume"):
        target(stage)
        if stage == "format":
            confirm()
        mode = "disko" if stage == "format" else "mount"
        if ssh:
            anywhere("disko", "--disko-mode", mode)
        else:
            exe = output(
                "nix",
                "build",
                "--no-update-lock-file",
                "--no-link",
                "--print-out-paths",
                f"{config}.system.build.{mode}Script",
            )
            subprocess.run([exe], check=True)

    public = target("keys" if stage in ("format", "keys") else "check")
    fingerprint, recipient = public.splitlines()
    require(
        re.fullmatch(r"SHA256:[A-Za-z0-9+/]{43}", fingerprint)
        and re.fullmatch(r"age1pq1[a-z0-9]+", recipient),
        "Malformed identities",
    )
    require(fingerprint != args.installer, "Do not reuse the installer host key")
    if stage in ("format", "keys"):
        print(public)
        print("Compare both values independently at the console before updating SOPS.")
        return
    require(args.ssh == fingerprint, "Persistent SSH console fingerprint mismatch")
    require(args.age == recipient, "Persistent age console recipient mismatch")
    if stage != "install":
        print("Persistent storage and both console identities verified.")
        return

    files = enrollment(revision, host, recipient, directory)
    for path, data in files.items():
        target(
            "password" if path == Path(f"secrets/hosts/{host}.yaml") else "decrypt",
            data,
        )
    if ssh:
        enabled = output(
            "nix",
            "eval",
            "--no-update-lock-file",
            "--json",
            f"{config}.services.openssh.enable",
        )
        require(enabled == "true", "Enroll a peer SSH key before installing the server")
    confirm()
    require(target("check") == public, "Target identities changed")
    if ssh:
        anywhere("install,reboot")
    else:
        cache_options = []
        for setting in ("substituters", "trusted-public-keys"):
            value = output(
                "nix", "eval", "--no-update-lock-file", "--raw", "--apply", "builtins.toString",
                f"{config}.nix.settings.{setting}",
            )
            cache_options.extend(["--option", f"extra-{setting}", value])
        subprocess.run(
            ["nixos-install", *cache_options, "--no-root-passwd", "--flake", f"{flake}#{host}"],
            check=True,
        )
        print("Reboot the ThinkPad from the console.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("host", choices=["thinkpad", "office-server", "home-server"])
    parser.add_argument("stage", choices=["kexec", "format", "keys", "verify", "resume", "install"])
    parser.add_argument("--disk", required=True, help="whole disk by-id path verified at console")
    parser.add_argument("--address", help="installer IPv4 address, independent of Tailscale")
    parser.add_argument("--installer", help="console SHA256 fingerprint of installer Ed25519 key")
    parser.add_argument("--ssh", help="console SHA256 fingerprint of persistent SSH key")
    parser.add_argument("--age", help="console recipient derived from persistent age identity")
    os.chdir(Path(__file__).resolve().parents[1])
    try:
        with tempfile.TemporaryDirectory() as tmp:
            run(parser.parse_args(), Path(tmp))
    except (
        EOFError,
        OSError,
        ValueError,
        KeyError,
        IndexError,
        subprocess.CalledProcessError,
        yaml.YAMLError,
    ):
        sys.exit(
            "Provisioning stopped. Check the stage and inventory. Never retry formatting to resume."
        )
