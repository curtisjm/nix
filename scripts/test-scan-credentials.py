#!/usr/bin/env python3
import os
import secrets
import subprocess
import sys
import tempfile
from pathlib import Path

scanner = Path(__file__).resolve().with_name("scan-credentials.py")
marker = secrets.token_urlsafe(32).encode()


def run(*args, data=None, **extra):
    return subprocess.run(
        args, input=data, capture_output=True, check=True, env=env | extra
    ).stdout


def check(mode, blocked):
    result = subprocess.run(
        [sys.executable, scanner, mode], capture_output=True, env=env, check=False
    )
    output = result.stdout + result.stderr
    if result.returncode != int(blocked) or (blocked and b"scan blocked" not in output):
        raise AssertionError(f"{mode}: expected blocked={blocked} for {case}")
    if marker in output or b"A" * 36 in output or private_line in output:
        raise AssertionError(f"{mode}: leaked synthetic value for {case}")


with tempfile.TemporaryDirectory() as home:
    env = {
        "PATH": os.environ["PATH"],
        "HOME": home,
        "TMPDIR": home,
        "GIT_CONFIG_NOSYSTEM": "1",
    }
    repo = Path(home) / "repo"
    repo.mkdir()
    os.chdir(repo)
    run("git", "init", "-q")
    identity = run("age-keygen", "-pq")
    private_line = identity.splitlines()[-1]
    recipient = run("age-keygen", "-y", data=identity).strip()
    name = b"curtis-password-hash"
    plain = name + b": " + marker + b"\n"
    flags = ["--filename-override", "host.yaml"]
    cipher = run("sops", "encrypt", "--age", recipient, *flags, data=plain)
    if marker not in run(
        "sops", "decrypt", *flags, data=cipher, SOPS_AGE_KEY=identity.decode()
    ):
        raise AssertionError("SOPS round trip failed")

    host = Path("secrets/hosts/test.yaml")
    host.parent.mkdir(parents=True)
    host.write_bytes(cipher)
    Path("host.nix").write_bytes(
        b"sops.secrets." + name + b" = { neededForUsers = true; };\n"
        b"users.users.curtis.hashedPasswordFile = config.sops.secrets."
        + name
        + b".path;\n"
    )
    case = "encrypted fixture and runtime reference"
    run("git", "add", "-A")
    check("staged", False)
    check("ci", False)

    skill = Path("agents/skills/example skill/SKILL.md")
    skill.parent.mkdir(parents=True)
    case = "runtime key reference"
    skill.write_bytes(b'PROVIDER_API_KEY="$PROVIDER_API_KEY_FROM_ENVIRONMENT"')
    check("ci", False)
    run("git", "add", "--", skill)
    check("staged", False)
    skill.unlink()
    run("git", "add", "-A")
    for case, path, data in [
        ("hybrid age identity", Path("backup.txt"), private_line),
        ("skill credential", skill, b"api_key = " + marker),
        ("alphabetic key", skill, b'API_KEY: "' + b"A" * 36 + b'"'),
        ("provider key", skill, b"PROVIDER_API_KEY=" + b"A" * 36),
        ("camel case key", skill, b'providerApiKey: "' + b"A" * 36 + b'"'),
        ("low entropy token", skill, b"ghp_" + b"A" * 36),
        ("scanner exclusions", Path(".gitleaksignore"), b"sample.txt:generic-api-key:1"),
        ("Wi-Fi hash", Path("wifi.conf"), b"password=" + b"hash:" + b"a" * 32),
        ("plaintext file", Path("secrets/plain.txt"), marker),
        ("plaintext YAML", host, plain),
        ("mixed YAML", host, cipher + b"more:\n  - " + marker + b"\n"),
        ("duplicate YAML key", host, plain + cipher),
        ("unexpected metadata", host, cipher + b"    plaintext: " + marker + b"\n"),
        (
            "inline hash",
            Path("extra.nix"),
            b"hashedPassword" + b' = "' + marker + b'";',
        ),
        (
            "initial hash",
            Path("extra.nix"),
            b"initialHashedPassword" + b' = "' + marker + b'";',
        ),
    ]:
        path.write_bytes(data)
        check("staged", False)
        check("ci", True)
        run("git", "add", "--", path)
        if path == host:
            host.write_bytes(cipher)
        else:
            path.unlink()
        check("staged", True)
        check("ci", False)
        run("git", "add", "-A")
    os.chdir(home)
print("Credential checks passed for staged and CI inputs")
