import argparse
import fcntl
import json
import os
from pathlib import Path
import subprocess
import sys

home = Path.home()
catalog = Path(os.getenv("XDG_DATA_HOME", home / ".local/share")) / "fleet/themes"
state = Path(os.getenv("XDG_STATE_HOME", home / ".local/state")) / "fleet"
current = state / "current"


def choices(path):
    return sorted(p.name for p in path.iterdir() if p.is_dir())


def main():
    parser = argparse.ArgumentParser()
    commands = parser.add_subparsers(dest="command", required=True)
    commands.add_parser("select").add_argument("theme", choices=choices(catalog))
    for command in ("status", "restore", "toggle", "cycle", "list"):
        commands.add_parser(command)
    args = parser.parse_args()
    if args.command == "list":
        print(*choices(catalog), sep="\n")
        return

    state.mkdir(parents=True, exist_ok=True)
    lock = (state / "lock").open("a")
    fcntl.flock(lock, fcntl.LOCK_EX)
    manifest = json.loads((catalog / "catalog.json").read_text())
    theme, mode, wallpaper = manifest["default"], "true", None
    # Read the link text even after rollback has removed its target.
    if current.is_symlink():
        target = current.readlink()
        if target.is_relative_to(catalog):
            match target.relative_to(catalog).parts:
                case saved, ("true" | "false") as mode, image:
                    if saved in choices(catalog):
                        theme, wallpaper = saved, image
    if args.command == "select" and args.theme != theme:
        theme, wallpaper = args.theme, None
    if args.command == "toggle":
        mode = "false" if mode == "true" else "true"
    directory = catalog / theme / mode
    images = choices(directory)
    if wallpaper not in images:
        wallpaper = images[0]
    if args.command == "cycle":
        wallpaper = images[(images.index(wallpaper) + 1) % len(images)]
    if args.command == "status":
        print(json.dumps(dict(theme=theme, transparency=mode == "true", wallpaper=wallpaper)))
        return

    pending = state / "pending"
    pending.unlink(missing_ok=True)
    pending.symlink_to(directory / wallpaper)
    pending.replace(current)
    failed = False
    for name, hook in manifest["hooks"].items():
        if args.command != "restore" and args.command not in hook["events"]:
            continue
        try:
            subprocess.run([hook["command"], str(current), args.command], check=True, timeout=8)
        except (OSError, subprocess.SubprocessError) as error:
            print(f"{name}: reload failed ({error}), retry with fleet-theme restore", file=sys.stderr)
            failed = True
    # A valid selection survives a failed reload, including during activation.
    return 3 if failed else 0


sys.exit(main())
