#!/usr/bin/env python3
import base64
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

import yaml

scanner = Path(__file__).resolve().with_name("scan-credentials.py")
template = (scanner.parents[1] / ".sops.yaml").read_text()
template = re.sub(r"(?m)^  yubikey:.*\n|, \*yubikey", "", template)
marker = base64.urlsafe_b64encode(b"disposable credential fixture 012345")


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


def rules(keys):
    def replace(match):
        name = match[2]
        return match[1] + keys.get(name, f"UNENROLLED-{name}")

    return re.sub(r"(?m)(: &([\w-]+) ).*$", replace, template)


def encrypt(path, *recipients):
    args = ["sops", "encrypt"]
    if recipients:
        args = [
            "sops",
            "--config",
            os.devnull,
            "encrypt",
            "--age",
            ",".join(recipients),
        ]
    return run(*args, "--filename-override", path, data=plain)


def reject(path, data):
    original = path.read_bytes() if path.exists() else None
    path.write_bytes(data)
    check("staged", False)
    check("ci", True)
    run("git", "add", "--", path)
    if original is None:
        path.unlink()
    else:
        path.write_bytes(original)
    check("staged", True)
    check("ci", False)
    run("git", "add", "--", path)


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
    hosts = ("thinkpad", "mbp", "office-server", "home-server")
    identities = {name: run("age-keygen", "-pq") for name in (*hosts, "recovery")}
    private_line = identities["thinkpad"].splitlines()[-1]
    keys = {
        name: run("age-keygen", "-y", data=identity).decode().strip()
        for name, identity in identities.items()
    }
    config = Path(".sops.yaml")
    config.write_text(rules({}))
    case = "empty enrollment"
    run("git", "add", "-A")
    check("staged", False)
    check("ci", False)
    recovery = keys["recovery"]
    laptop = keys["thinkpad"]
    classical = (
        run("age-keygen", "-y", data=run("age-keygen", "-pq=false")).decode().strip()
    )
    other = run("age-keygen", "-y", data=run("age-keygen", "-pq")).decode().strip()
    case = "invalid public key"
    reject(config, rules(keys | {"recovery": "age1pq1invalid"}).encode())
    case = "reused recovery key"
    reject(config, rules(keys | {"recovery": laptop}).encode())
    case = "broadened work rule"
    reject(
        config,
        config.read_bytes().replace(
            b"*office-server, *recovery", b"*home-server, *recovery"
        ),
    )
    case = "classical public key"
    reject(config, rules(keys | {"recovery": classical}).encode())
    name = b"curtis-password-hash"
    plain = name + b": " + marker + b"\n"
    host = Path("secrets/hosts/thinkpad.yaml")
    host.parent.mkdir(parents=True)
    case = "ciphertext before enrollment"
    reject(host, encrypt(host, laptop, recovery))
    config.write_text(rules({k: keys[k] for k in ("thinkpad", "recovery")}))
    cipher = encrypt(host)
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
        (
            "scanner exclusions",
            Path(".gitleaksignore"),
            b"sample.txt:generic-api-key:1",
        ),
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
        reject(path, data)

    config.write_text(rules(keys))
    matrix = {
        "shared": hosts,
        "work": ("thinkpad", "mbp", "office-server"),
        "personal": ("thinkpad", "mbp", "home-server"),
        **{f"hosts/{host}": (host,) for host in hosts},
    }
    for stem, permitted in matrix.items():
        path = Path(f"secrets/{stem}.yaml")
        path.write_bytes(encrypt(path))
        for who, identity in identities.items():
            result = subprocess.run(
                ["sops", "decrypt", path],
                env=env | {"SOPS_AGE_KEY": identity.decode()},
                capture_output=True,
                check=False,
            )
            if who in (*permitted, "recovery"):
                if result.returncode or result.stdout != plain:
                    raise AssertionError(f"{who} could not recover {path}")
            elif result.returncode != 128 or result.stdout:
                raise AssertionError(f"expected key denial for {who} on {path}")
    case = "full recipient matrix"
    run("git", "add", "-A")
    run(
        "git",
        "-c",
        "user.name=Fixture",
        "-c",
        "user.email=test@example.invalid",
        "commit",
        "-qm",
        "synthetic baseline",
    )
    check("staged", False)
    check("ci", False)

    case = "password hash in a rules comment"
    reject(config, config.read_bytes() + b'\n# hashedPassword' + b' = "synthetic"\n')
    case = "rules-only replacement without rewrap"
    reject(config, rules(keys | {"recovery": other}).encode())
    case = "work with home server"
    reject(Path("secrets/work.yaml"), Path("secrets/personal.yaml").read_bytes())
    case = "personal with office server"
    reject(Path("secrets/personal.yaml"), Path("secrets/work.yaml").read_bytes())
    case = "unknown path"
    reject(host.with_name("other.yaml"), cipher)
    case = "reordered exact recipients"
    host.write_bytes(encrypt(host, recovery, laptop))
    check("ci", False)
    host.write_bytes(cipher)
    case = "wrong host"
    reject(host, encrypt(host, keys["mbp"], recovery))
    case = "missing recovery"
    reject(host, encrypt(host, laptop))
    case = "extra hybrid"
    reject(host, encrypt(host, laptop, recovery, other))
    case = "duplicate recipient"
    reject(
        host,
        encrypt(host, laptop, recovery, other).replace(other.encode(), laptop.encode()),
    )
    case = "second recipient in a single wrap"
    payload = yaml.safe_load(cipher)
    payload["sops"]["age"][0]["enc"] = run(
        "age", "-a", "-r", laptop, "-r", other, data=marker
    ).decode()
    reject(host, yaml.safe_dump(payload).encode())
    case = "classical recipient"
    reject(host, encrypt(host, laptop, recovery, classical))
    case = "classical wrap relabeled hybrid"
    reject(
        host,
        encrypt(host, laptop, classical).replace(classical.encode(), recovery.encode()),
    )
    check("staged", False)
    check("ci", False)
    os.chdir(home)
print("Credential checks and all SOPS recipient and recovery combinations passed")
