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
    theme, mode, wallpaper = restore_selection(manifest)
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
    return reload_apps(manifest, args.command)


def restore_selection(manifest):
    theme, mode, wallpaper = manifest["default"], "true", None
    if current.is_symlink():
        target = current.readlink()
        if target.is_relative_to(catalog):
            match target.relative_to(catalog).parts:
                case saved, ("true" | "false") as mode, image:
                    if saved in choices(catalog):
                        theme, wallpaper = saved, image
    return theme, mode, wallpaper


def reload_apps(manifest, event):
    failed = False
    for name, hook in manifest["hooks"].items():
        if event != "restore" and event not in hook["events"]:
            continue
        try:
            subprocess.run([hook["command"], str(current), event], check=True, timeout=8)
        except (OSError, subprocess.SubprocessError) as error:
            print(f"{name}: reload failed ({error}), retry with fleet-theme restore", file=sys.stderr)
            failed = True
    return 3 if failed else 0


sys.exit(main())
