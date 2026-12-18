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


def indexed_sops_files():
    for record in git("ls-files", "-sz", "--", ".sops.yaml", "secrets").split(
        b"\0"
    )[:-1]:
        header, name = record.split(b"\t", 1)
        filemode, oid, stage = header.split()
        regular = filemode.startswith(b"100") and stage == b"0"
        yield (
            Path(os.fsdecode(name)),
            regular,
            git("cat-file", "blob", oid) if regular else b"",
        )


def files(mode):
    if mode == "staged":
        yield from indexed_sops_files()
        records = iter(
            git(
                "diff",
                "--cached",
                "--raw",
                "-z",
                "--no-abbrev",
                "--no-renames",
                "--diff-filter=d",
                "--",
                ":!.sops.yaml",
                ":!secrets",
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


LAPTOPS = ("thinkpad", "mbp")
HOSTS = (*LAPTOPS, "office-server", "home-server")
ACCESS = {
    "shared": HOSTS,
    "work": (*LAPTOPS, "office-server"),
    "personal": (*LAPTOPS, "home-server"),
    **{f"hosts/{host}": (host,) for host in HOSTS},
}


def recipient_sets(data):
    try:
        config = yaml.load(data, Loader=SecretLoader)
        keys = config["keys"]
        extra = ("yubikey",) if "yubikey" in keys else ()
        if keys.keys() != {*HOSTS, "recovery", *extra} or len(
            set(keys.values())
        ) != len(keys):
            return None
        for name, key in keys.items():
            if name != "yubikey" and key == f"UNENROLLED-{name}":
                continue
            prefix = "age1tagpq1" if name == "yubikey" else "age1pq1"
            if (
                not re.fullmatch(prefix + r"[a-z0-9]+", key)
                or subprocess.run(
                    ["age", "-r", key], input=b"", capture_output=True, check=False
                ).returncode
            ):
                return None
        rules = []
        allowed = {}
        for stem, hosts in ACCESS.items():
            recipients = [keys[name] for name in (*hosts, "recovery", *extra)]
            rules.append(
                {
                    "path_regex": rf"^secrets/{stem}\.yaml$",
                    "key_groups": [{"age": recipients}],
                }
            )
            if all(key.startswith(("age1pq1", "age1tagpq1")) for key in recipients):
                allowed[Path(f"secrets/{stem}.yaml")] = sorted(recipients)
        if config == {"keys": keys, "creation_rules": rules}:
            return allowed
    except (yaml.YAMLError, KeyError, TypeError, AttributeError, RecursionError):
        return None


def hybrid_wrap(enc, recipient):
    result = subprocess.run(
        ["age-inspect", "--json"], input=enc.encode(), capture_output=True, check=False
    )
    if result.returncode:
        return False
    info = json.loads(result.stdout)
    stanza = (
        "mlkem768p256tagv2" if recipient.startswith("age1tagpq1") else "mlkem768x25519"
    )
    return info["armor"] and info["stanza_types"] == [stanza]


def valid_secret(path, expected):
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
            and sorted(entry["recipient"] for entry in metadata["age"]) == expected
            and all(
                entry.keys() == {"recipient", "enc"}
                and hybrid_wrap(entry["enc"], entry["recipient"])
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
    rb"""(?i)api[_-]?key["']?\s*[:=]\s*["']?[a-z0-9_-]{20,}"""
)
SKILL_TOKEN = re.compile(
    rb"\b(?:gh[pousr]_[A-Za-z0-9]{36}|github_pat_\w{20,}|sk-[\w-]{20,}|AKIA[A-Z0-9]{16})\b"
)


def scan(mode, root):
    snapshot = root / "snapshot"
    snapshot.mkdir()
    allowed = None
    secrets = []
    for path, regular, data in files(mode):
        if path == Path(".gitleaksignore"):
            return "Repository-wide Gitleaks exclusions are disabled"
        if AGE_IDENTITY.search(data):
            return f"{str(path)!a} contains an age private key"
        target = snapshot / path
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(data)
        if path == Path(".sops.yaml"):
            allowed = recipient_sets(data) if regular else None
        if path.parts[0] == "secrets":
            if not regular:
                return f"{str(path)!a} requires a regular file"
            secrets.append(path)
        elif INLINE_HASH.search(data) or WIFI_HASH.search(data):
            return f"{str(path)!a} contains an inline password hash assignment"
        if "skills" in path.parts and (
            SKILL_TOKEN.search(data) or SKILL_API_KEY.search(data)
        ):
            return f"{str(path)!a} contains a possible skill credential"

    if allowed is None:
        return "Missing or invalid .sops.yaml hybrid recipient rules"
    for path in secrets:
        if path not in allowed or not valid_secret(snapshot / path, allowed[path]):
            return f"{str(path)!a} requires fully encrypted SOPS YAML with exact hybrid recipients"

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
