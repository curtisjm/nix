#!/usr/bin/env python3
import json
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

try:
    import yaml
except ImportError:
    sys.exit("Credential scan requires PyYAML. Enter nix develop before editing files.")


def git(*args):
    return subprocess.check_output(["git", *args], stderr=subprocess.DEVNULL)


def files(mode):
    if mode == "staged":
        records = iter(
            git(
                "diff",
                "--cached",
                "--raw",
                "-z",
                "--no-abbrev",
                "--no-renames",
                "--diff-filter=d",
            ).split(b"\0")[:-1]
        )
        for header in records:
            _, filemode, _, oid, _ = header.split()
            path = Path(os.fsdecode(next(records)))
            yield path, filemode.startswith(b"100"), git("cat-file", "blob", oid)
    else:
        for name in git(
            "ls-files", "-z", "--cached", "--others", "--exclude-standard"
        ).split(b"\0")[:-1]:
            path = Path(os.fsdecode(name))
            if path.is_symlink():
                yield path, False, os.fsencode(os.readlink(path))
            elif path.exists():
                yield path, True, path.read_bytes()


class SecretLoader(yaml.BaseLoader):
    def construct_mapping(self, node, deep=False):
        mapping = super().construct_mapping(node, deep)
        if len(mapping) != len(node.value):
            raise yaml.YAMLError("duplicate key")
        return mapping


CIPHERTEXT = re.compile(
    r"ENC\[AES256_GCM,data:[A-Za-z0-9+/=]+,iv:[A-Za-z0-9+/=]+,tag:[A-Za-z0-9+/=]+,type:\w+\]"
)


def encrypted(value):
    if isinstance(value, dict):
        value = list(value.values())
    if isinstance(value, list):
        return bool(value) and all(map(encrypted, value))
    return isinstance(value, str) and CIPHERTEXT.fullmatch(value)


def valid_secret(path):
    if path.suffix not in (".yaml", ".yml"):
        return False
    status = subprocess.run(
        ["sops", "filestatus", path], capture_output=True, check=False
    )
    if status.returncode or not json.loads(status.stdout)["encrypted"]:
        return False
    # filestatus alone accepts mixed ciphertext and plaintext.
    try:
        data = path.read_bytes()
        if any(isinstance(token, yaml.tokens.AliasToken) for token in yaml.scan(data)):
            return False
        payload = yaml.load(data, Loader=SecretLoader)
        metadata = payload.pop("sops")
        return (
            metadata.keys()
            <= {"age", "lastmodified", "mac", "unencrypted_suffix", "version"}
            and encrypted(metadata["mac"])
            and metadata["age"]
            and all(
                entry.keys() == {"recipient", "enc"}
                and entry["recipient"].startswith("age1pq1")
                and entry["enc"].startswith("-----BEGIN AGE ENCRYPTED FILE-----")
                and entry["enc"].rstrip().endswith("-----END AGE ENCRYPTED FILE-----")
                for entry in metadata["age"]
            )
            and encrypted(payload)
        )
    except (yaml.YAMLError, KeyError, TypeError, AttributeError, RecursionError):
        return False


AGE_IDENTITY = re.compile(rb"AGE-SECRET-KEY-(?:PQ-)?1[0-9A-Z]{20,}", re.IGNORECASE)
INLINE_HASH = re.compile(
    rb"""(?i)\b(?:(?:initial)?hashedPassword|password[-_]?hash)\b["']?\s*[:=](?!\s*\{)"""
)
WIFI_HASH = re.compile(rb"""(?i)\bpassword\s*=\s*["']?hash:[a-f0-9]{32}\b""")
SKILL_API_KEY = re.compile(
    rb"""(?i)(?:\b|_)api[_-]?key["']?\s*[:=]\s*["']?[a-z0-9_-]{20,}"""
)
SKILL_TOKEN = re.compile(
    rb"\b(?:gh[pousr]_[A-Za-z0-9]{36}|github_pat_\w{20,}|sk-[\w-]{20,}|AKIA[A-Z0-9]{16})\b"
)


def scan(mode, root):
    snapshot = root / "snapshot"
    snapshot.mkdir()
    for path, regular, data in files(mode):
        if path == Path(".gitleaksignore"):
            return "Repository-wide Gitleaks exclusions are disabled"
        if AGE_IDENTITY.search(data):
            return f"{str(path)!a} contains an age private key"
        target = snapshot / path
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(data)
        if path.parts[0] == "secrets":
            if not regular or not valid_secret(target):
                return f"{str(path)!a} requires fully encrypted SOPS YAML"
        elif INLINE_HASH.search(data) or WIFI_HASH.search(data):
            return f"{str(path)!a} contains an inline password hash assignment"
        if "skills" in path.parts and (
            SKILL_TOKEN.search(data) or SKILL_API_KEY.search(data)
        ):
            return f"{str(path)!a} contains a possible skill credential"

    (root / "rules.toml").write_text("[extend]\nuseDefault = true\n")
    result = subprocess.run(
        [
            "gitleaks",
            "dir",
            "snapshot",
            "--config",
            "rules.toml",
            "--redact",
            "--ignore-gitleaks-allow",
            "--exit-code",
            "3",
            "--report-format",
            "json",
            "--report-path",
            "-",
        ],
        cwd=root,
        capture_output=True,
        check=False,
    )
    if result.returncode == 3:
        finding = json.loads(result.stdout)[0]
        path = Path(finding["File"]).relative_to("snapshot")
        return (
            f"{str(path)!a} line {finding['StartLine']} contains a possible credential"
        )
    result.check_returncode()


if __name__ == "__main__":
    if sys.argv[1:] not in (["staged"], ["ci"]):
        sys.exit("usage: scan-credentials.py staged|ci")
    try:
        os.chdir(os.fsdecode(git("rev-parse", "--show-toplevel").rstrip(b"\n")))
        with tempfile.TemporaryDirectory() as directory:
            failure = scan(sys.argv[1], Path(directory))
    except (OSError, ValueError, subprocess.SubprocessError, KeyError, IndexError):
        sys.exit("Credential scan could not finish. Check Git, Gitleaks and SOPS.")
    if failure:
        sys.exit(f"Credential scan blocked: {failure}")
