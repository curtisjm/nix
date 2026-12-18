import json
import os
import pwd
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

import yaml

command, scanner, template, tagtest = map(Path.resolve, map(Path, sys.argv[1:]))
# age ships this public test recipient and its matching software-only plugin.
tagged = re.search(r'const hybridRecipient = "(age1tagpq1\w+)"', tagtest.read_text())[1]
reference = "AGE-PLUGIN-TAGTEST-1CXM4UC\n"
hosts = ("thinkpad", "mbp", "office-server", "home-server")
matrix = {
    "shared": hosts,
    "work": hosts[:3],
    "personal": (*hosts[:2], "home-server"),
    **{f"hosts/{host}": (host,) for host in hosts},
}
before = b"value: disposable-before\n"
after = b"value: disposable-after\n"


def tool(*args, data=None, **extra):
    return subprocess.run(
        args,
        input=data,
        capture_output=True,
        check=True,
        env=env | extra,
    ).stdout


def stub(name, body):
    path = tools / name
    path.write_text(
        f"#!{sys.executable} -I\nimport os, sys\nfrom pathlib import Path\n"
        f"root = Path({str(root)!r})\n" + body
    )
    path.chmod(0o700)
    return str(path)


def enroll(include_token):
    base = re.sub(r"(?m)^  yubikey:.*\n|, \*yubikey", "", template.read_text())
    rules = re.sub(r"(?m)(: &([\w-]+) ).*$", lambda m: m[1] + public[m[2]], base)
    if include_token:
        rules = rules.replace(
            "creation_rules:", f"  yubikey: &yubikey {tagged}\n\ncreation_rules:"
        )
        rules = rules.replace("*recovery]", "*recovery, *yubikey]")
    config.write_text(rules)
    installed.write_text(rules)


def fixture(stem):
    target = Path(f"secrets/{stem}.yaml")
    target.write_bytes(
        tool("sops", "encrypt", "--filename-override", target, data=before)
    )
    return target


def invoke(
    stem,
    host=None,
    *,
    action="save",
    ok=False,
    sudo=False,
    editor=False,
    tty=True,
    flags=None,
):
    target = Path(f"secrets/{stem}.yaml")
    snapshot = target.read_bytes() if target.is_file() else None
    (root / "mode").write_text(action)
    for name in ("sudo", "editor", "denied"):
        (root / name).unlink(missing_ok=True)
    settings = runtime | {
        "host": host or "thinkpad",
        "keyFile": str(root / (host or "thinkpad")),
    }
    runtime_file.write_text(json.dumps(settings))
    args = flags if flags is not None else (["--host"] if host else [])
    master, slave = os.openpty()
    try:
        result = subprocess.run(
            [sys.executable, "-I", command, runtime_file, "edit", stem, *args],
            stdin=slave if tty else subprocess.DEVNULL,
            check=False,
            stderr=slave,
            stdout=slave,
            env=ambient,
            start_new_session=True,
            timeout=20,
        )
        os.set_blocking(master, False)
        try:
            log = os.read(master, 65536)
        except BlockingIOError:
            log = b""
    finally:
        os.close(slave)
        os.close(master)
    case = (stem, host, action)
    assert b"disposable-" not in log and b"AGE-SECRET-" not in log, case
    assert (result.returncode == 0) == ok, (case, log)
    assert (root / "sudo").exists() == sudo, case
    assert (root / "editor").exists() == editor, case
    assert not list(scratch.iterdir()), case
    if snapshot is not None:
        if action == "race":
            assert target.read_bytes() == b"concurrent revision", case
        elif not ok or action == "unchanged":
            assert target.read_bytes() == snapshot, case
        else:
            assert (
                target.read_bytes() != snapshot and after not in target.read_bytes()
            ), case
            assert (
                tool(
                    "sops", "decrypt", target, SOPS_AGE_KEY_FILE=str(root / "recovery")
                )
                == after
            ), case


with tempfile.TemporaryDirectory() as directory:
    root = Path(directory).resolve()
    repo = root / "checkout"
    tools = root / "tools"
    scratch = root / "scratch"
    home = root / "home"
    token = home / ".config/sops/age/yubikey.txt"
    for d in (repo / "secrets/hosts", tools, scratch, token.parent):
        d.mkdir(parents=True)
    os.chdir(repo)
    env = {"HOME": str(root), "PATH": os.environ["PATH"], "TMPDIR": str(root)}
    config = Path(".sops.yaml")
    installed = root / "rules"
    runtime_file = root / "runtime.json"
    public = {}
    for who in (*hosts, "recovery"):
        tool("age-keygen", "-pq", "-o", root / who)
        public[who] = tool("age-keygen", "-y", root / who).decode().strip()
    # An ambient recovery identity must never satisfy either authentication path.
    recovery = root / "recovery"
    shutil.copy(recovery, token.with_name("keys.txt"))
    ambient = env | {
        "HOME": str(home),
        "XDG_CONFIG_HOME": str(home / ".config"),
        "SOPS_AGE_KEY": recovery.read_text(),
        "SOPS_AGE_KEY_FILE": str(recovery),
        "SOPS_AGE_KEY_CMD": "false",
        "SOPS_AGE_RECIPIENTS": public["recovery"],
        "SOPS_AGE_SSH_PRIVATE_KEY_FILE": str(recovery),
        "SSH_AUTH_SOCK": str(recovery),
    }
    runtime = {
        "user": pwd.getpwuid(os.getuid()).pw_name,
        "plugin": "TAGTEST",
        "rules": str(installed),
        "scanner": str(scanner),
        "tmp": str(scratch),
        "path": str(tools)
        + os.pathsep
        + os.pathsep.join(str(Path(shutil.which(x)).parent) for x in ("age", "sops")),
        "env": shutil.which("env"),
        "sudo": stub(
            "sudo",
            """
(root/"sudo").touch()
assert sys.argv[1:3] == ["-k", "--"] and sys.stdin.isatty() is False
assert "decrypt" in sys.argv and all("AGE-SECRET-" not in arg for arg in sys.argv)
assert not any(k.startswith("SOPS") for k in os.environ)
if (root/"mode").read_text() == "cancel":
    sys.exit(1)
os.execv(sys.argv[3], sys.argv[3:])
""",
        ),
        "editor": stub(
            "editor",
            f"""
target = Path(sys.argv[-1])
assert os.geteuid() == {os.getuid()} != 0
assert not any(k.startswith(("SOPS", "SSH")) for k in os.environ)
assert target.parent.parent == root/"scratch"
assert target.stat().st_mode & 0o777 == 0o600 and target.parent.stat().st_mode & 0o777 == 0o700
assert target.read_bytes() == {before!r}
assert all("AGE-SECRET-" not in arg for arg in [*sys.argv, *os.environ.values()])
(root/"editor").touch()
mode = (root/"mode").read_text()
if mode == "cancel-editor":
    target.write_bytes({after!r})
    sys.exit(1)
if mode == "signal":
    os.kill(os.getppid(), 15)
    sys.exit(0)
if mode == "race":
    (root/"checkout/secrets/work.yaml").write_bytes(b"concurrent revision")
if mode == "unchanged":
    sys.exit(0)
if mode == "invalid":
    target.write_bytes(b"value: [disposable-invalid")
    sys.exit(0)
if mode == "partial":
    target.write_bytes(b"value_unencrypted: disposable-invalid")
    sys.exit(0)
nvim = {shutil.which("nvim")!r}
os.execv(nvim, [nvim, "--headless", "-c", "%s/before/after/", "-c", "wq", *sys.argv[1:]])
""",
        ),
    }
    enroll(False)
    fixture("work")
    invoke("work")
    invoke("work", "thinkpad", ok=True, sudo=True, editor=True)
    print("Unenrolled token stops. Explicit host edit and recovery passed.")
    enroll(True)
    target = fixture("work")
    invoke("work")
    shutil.copy(recovery, token)
    invoke("work")
    token.write_text(reference)
    deny = stub("age-plugin-tagtest", '(root/"denied").touch()\nsys.exit(1)\n')
    invoke("work")
    assert (root / "denied").exists()
    Path(deny).unlink()
    invoke("work", "thinkpad", action="cancel", sudo=True)
    invoke("work", "thinkpad", tty=False)
    # A host that cannot decrypt must never reuse the ambient recovery key.
    (root / "thinkpad").rename(root / "removed")
    invoke("work", "thinkpad", sudo=True)
    (root / "removed").rename(root / "thinkpad")
    invoke("work", flags=["--host", "--host"])
    invoke("../work", "thinkpad")
    for mode in ("cancel-editor", "invalid", "partial", "unchanged", "signal", "race"):
        invoke("work", action=mode, ok=mode == "unchanged", editor=True)
    print(
        "Missing or denied token, ambient keys, prompt and editor cancellation, malformed edits, signals and concurrent update passed."
    )
    for stem, allowed in matrix.items():
        for who in hosts:
            target = fixture(stem)
            permit = who in allowed
            invoke(stem, who, ok=permit, sudo=permit, editor=permit)
            if permit:
                assert (
                    tool("sops", "decrypt", target, SOPS_AGE_KEY_FILE=str(root / who))
                    == after
                )
                assert tool("sops", "decrypt", target, SOPS_AGE_KEY=reference) == after
        fixture(stem)
        invoke(stem, ok=True, editor=True)
    print("All 28 host decisions and seven tagged token edits passed with recovery.")
    target = fixture("work")
    fake = stub(
        "sops",
        f"""
if "encrypt" in sys.argv:
    sys.stdout.buffer.write((root / "checkout/secrets/personal.yaml").read_bytes())
    sys.exit(0)
os.execv({shutil.which("sops")!r}, sys.argv)
""",
    )
    invoke("work", editor=True)
    Path(fake).unlink()
    original = target.read_bytes()
    payload = yaml.safe_load(original)
    recipients = payload["sops"]["age"]
    classical = (
        tool("age-keygen", "-y", data=tool("age-keygen", "-pq=false")).decode().strip()
    )
    for recipient in (classical, public["home-server"]):
        recipients[-1]["enc"] = tool(
            "age", "-a", "-r", recipient, data=b"fixture"
        ).decode()
        target.write_text(yaml.safe_dump(payload))
        invoke("work", "thinkpad")
    target.write_bytes(
        original.replace(tagged.encode(), public["home-server"].encode())
    )
    invoke("work")
    target.write_bytes(original)
    config.write_text(
        installed.read_text().replace(public["recovery"], public["home-server"])
    )
    invoke("work", "thinkpad")
    config.write_text(installed.read_text())
    for invalid in (classical, public["home-server"]):
        bad = installed.read_text().replace(tagged, invalid)
        installed.write_text(bad)
        config.write_text(bad)
        invoke("work", "thinkpad")
        enroll(True)
    target.unlink()
    target.symlink_to("shared.yaml")
    invoke("work", "thinkpad")
    print(
        "Classical and mislabeled wraps, unexpected recipients, changed policy and symlink rejected."
    )
