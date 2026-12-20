"""Select native CI builds for the checked-out PR merge."""

import os
import re
import subprocess
import sys

LINUX = {"thinkpad", "office-server", "home-server"}
HOSTS = LINUX | {"mbp"}
HOST_FILES = {f"secrets/hosts/{host}.yaml": host for host in HOSTS}
EDITOR = {"neovim", "neovim-workflow"}
AGENTS = {"agent-deployment", "agent-helpers", "mcp-policy", "cliproxyapi", "roborev"}
LINUX_CHECKS = {
    "account",
    "containers",
    "deploy-activate",
    "deploy-vm",
    "desktop",
    "laptop",
    "roborev",
    "ssh",
    "storage",
    "terminal",
    "web-apps",
}
ALL = HOSTS | LINUX_CHECKS | EDITOR | AGENTS | {"deploy-schema", "secrets-edit", "theme-catalog"}


def git(*args):
    return subprocess.check_output(["git", *args])


def recipient_only(before, after, host):
    pattern = rf"(?m)^  {host}: &{host} (age1pq1[a-z0-9]+|UNENROLLED-{host})$".encode()
    old = re.findall(pattern, before)
    new = re.findall(pattern, after)
    return (
        len(old) == len(new) == 1
        and new[0].startswith(b"age1pq1")
        and old != new
        and re.sub(pattern, b"", before) == re.sub(pattern, b"", after)
    )


def select(paths, before=b"", after=b""):
    if not paths:
        return "check-ci", ALL
    targets = set()
    recipe = "check-scan"
    for path in paths:
        if path in {"README.md", "AGENTS.md"} or (
            path.startswith("docs/") and path.endswith(".md")
        ):
            continue
        recipe = "check-fast"
        if path == ".sops.yaml":
            if not any(
                recipient_only(before, after, HOST_FILES[file])
                for file in paths & HOST_FILES.keys()
            ):
                return "check-ci", ALL
        elif path in HOST_FILES:
            targets.update({HOST_FILES[path], "secrets-edit"})
        elif path.startswith("modules/hosts/"):
            host, _, filename = path.removeprefix("modules/hosts/").partition("/")
            if host not in HOSTS or not filename:
                return "check-ci", ALL
            targets.update({host, "mcp-policy"})
            if host == "thinkpad":
                targets.update({"desktop", "laptop", "storage"})
            elif "/_hardware/" in path:
                targets.add("storage")
        elif path.startswith("modules/features/neovim/"):
            targets.update(EDITOR)
            if path.endswith("/appearance.nix"):
                targets.add("theme-catalog")
        elif path.startswith(("modules/features/desktop/", "modules/checks/desktop.")):
            targets.update({"thinkpad", "desktop", "web-apps", "laptop"})
        elif path.startswith("modules/features/macos/"):
            targets.add("mbp")
        elif path.startswith(("modules/features/power/", "modules/features/virtualization/")):
            targets.update({"thinkpad", "laptop"})
        elif path.startswith(("modules/features/shell/", "modules/features/ghostty/")):
            targets.update({"terminal", "theme-catalog"})
        elif path.startswith(("themes/", "modules/features/theme/", "modules/checks/theme.")):
            targets.update({"theme-catalog", "desktop", "terminal"} | EDITOR)
        elif path.startswith(("agents/", "modules/features/agents/", "packages/roborev/")):
            targets.update(AGENTS)
        elif path == "modules/security/ssh.nix":
            targets.update(HOSTS | {"ssh", "terminal"})
        elif path == "modules/security/containers.nix":
            targets.update(LINUX | {"containers"})
        elif path.startswith("modules/features/storage/"):
            targets.update(LINUX | {"storage"})
            if path.endswith("/maintenance.nix"):
                targets.add("mbp")
        elif path.startswith("modules/deployment/") or path == "modules/checks/deploy-vm.nix":
            targets.update({"deploy-schema", "deploy-activate", "deploy-vm"})
            if path.startswith("modules/deployment/"):
                targets.update(HOSTS)
        elif path.startswith("modules/checks/") and path.endswith(".nix"):
            check = path.removeprefix("modules/checks/").removesuffix(".nix")
            if check not in ALL - HOSTS:
                return "check-ci", ALL
            targets.add(check)
        else:
            return "check-ci", ALL
    return recipe, targets


def plan(base):
    if not base:
        return "check-ci", ALL
    try:
        diff = git("diff", "--no-renames", "--name-only", "-z", base, "HEAD", "--")
        paths = set(os.fsdecode(diff).split("\0")[:-1])
        if ".sops.yaml" in paths:
            return select(paths, git("show", f"{base}:.sops.yaml"), git("show", "HEAD:.sops.yaml"))
        return select(paths)
    except subprocess.CalledProcessError:
        return "check-ci", ALL


def builds(targets, system):
    native = {"mbp"} if system == "aarch64-darwin" else LINUX
    for host in sorted(targets & native):
        if host == "mbp":
            yield ".#darwinConfigurations.mbp.system"
        else:
            yield f".#nixosConfigurations.{host}.config.system.build.toplevel"
        yield f".#checks.{system}.home-{host}"
    if system == "aarch64-darwin":
        targets = targets - LINUX_CHECKS
    for check in sorted(targets - HOSTS):
        yield f".#checks.{system}.{check}"


if __name__ == "__main__":
    recipe, targets = plan(os.environ.get("BASE"))
    system = {"linux": "x86_64-linux", "darwin": "aarch64-darwin"}[sys.platform]
    print(f"recipe={recipe}")
    print("targets=" + " ".join(builds(targets, system)))
