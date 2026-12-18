import fcntl
import json
import os
import pwd
import re
import resource
import runpy
import shutil
import signal
import stat
import subprocess
import sys
import tempfile
from pathlib import Path


def regular(path):
    with open(
        path, "rb", opener=lambda p, f: os.open(p, f | os.O_NOFOLLOW | os.O_NONBLOCK)
    ) as file:
        if not stat.S_ISREG(os.fstat(file.fileno()).st_mode):
            sys.exit("Expected a regular file.")
        return file.read()


def token_identity(path, plugin):
    lines = [
        line
        for line in regular(path).splitlines()
        if line and not line.startswith(b"#")
    ]
    if len(lines) != 1 or not re.fullmatch(
        rb"AGE-PLUGIN-" + plugin.encode() + rb"-1[A-Z0-9]+", lines[0]
    ):
        sys.exit("Expected one YubiKey identity reference.")
    return lines[0].decode("ascii")


def decrypt(runtime, host_mode, ciphertext, token):
    command = [
        shutil.which("sops"),
        "--config",
        "/dev/null",
        "decrypt",
        "--input-type",
        "yaml",
        "--output-type",
        "yaml",
    ]
    env = os.environ.copy()
    if host_mode:
        command = [
            runtime["sudo"],
            "-k",
            "--",
            runtime["env"],
            "-i",
            "HOME=/dev/null",
            "XDG_CONFIG_HOME=/dev/null",
            "PATH=/dev/null",
            "SOPS_AGE_KEY_FILE=" + runtime["keyFile"],
            *command,
        ]
    else:
        env["SOPS_AGE_KEY"] = token_identity(token, runtime["plugin"])
        print("Unlock and touch the YubiKey to edit.", file=sys.stderr)
    # sudo and age prompt via /dev/tty. Keep SOPS diagnostics out of logs.
    result = subprocess.run(
        command,
        input=ciphertext,
        check=False,
        stdout=subprocess.PIPE,
        cwd="/",
        env=env,
        stderr=subprocess.DEVNULL,
    )
    if result.returncode or not result.stdout:
        sys.exit("Decryption cancelled or unavailable. No changes saved.")
    return result.stdout


def edit(runtime, work, plain):
    buffer = work / "edit.yaml"
    buffer.write_bytes(plain)
    subprocess.run(
        [
            runtime["editor"],
            "-u",
            "NONE",
            "-i",
            "NONE",
            "-n",
            "--cmd",
            "set nomodeline nobackup nowritebackup noundofile noshelltemp",
            "--",
            buffer,
        ],
        cwd=work,
        env=dict(
            os.environ, HOME=str(work), XDG_CONFIG_HOME=str(work), TMPDIR=str(work)
        ),
        check=True,
    )
    edited = regular(buffer)
    buffer.unlink()
    if edited == plain:
        return None
    if not edited.strip():
        sys.exit("Refusing to save an empty file.")
    return edited


def encrypt(plain, recipients):
    return subprocess.run(
        [
            "sops",
            "--config",
            "/dev/null",
            "encrypt",
            "--filename-override",
            "secret.yaml",
            "--age",
            ",".join(recipients),
        ],
        input=plain,
        capture_output=True,
        cwd="/",
        check=True,
    ).stdout


def replace(path, ciphertext, original, rules):
    with tempfile.NamedTemporaryFile(dir=path.parent, delete=False) as output:
        pending = Path(output.name)
        try:
            output.write(ciphertext)
            output.flush()
            os.fsync(output.fileno())
            if regular(path) != original or regular(".sops.yaml") != rules:
                sys.exit("File or rules changed during editing. No changes saved.")
            os.replace(pending, path)
        finally:
            pending.unlink(missing_ok=True)


def main(runtime, args):
    if os.geteuid() == 0 or pwd.getpwuid(os.geteuid()).pw_name != runtime["user"]:
        sys.exit("Run secrets as Curtis.")
    token = Path.home() / ".config/sops/age/yubikey.txt"
    term = os.environ.get("TERM", "xterm-256color")
    os.environ.clear()
    os.environ.update(
        PATH=runtime["path"], HOME="/dev/null", XDG_CONFIG_HOME="/dev/null", TERM=term
    )
    policy = runpy.run_path(runtime["scanner"])
    if (
        len(args) not in (2, 3)
        or args[0] != "edit"
        or args[1] not in policy["ACCESS"]
        or args[2:] not in ([], ["--host"])
    ):
        sys.exit("usage: secrets edit shared|work|personal|hosts/<name> [--host]")
    if not all(stream.isatty() for stream in (sys.stdin, sys.stdout, sys.stderr)):
        sys.exit("An interactive terminal is required.")
    stem = args[1]
    host_mode = len(args) == 3
    if host_mode and runtime["host"] not in policy["ACCESS"][stem]:
        sys.exit("This host is not authorized for that file.")
    rules = regular(".sops.yaml")
    if rules != Path(runtime["rules"]).read_bytes():
        sys.exit("Checkout rules differ from the installed recipient policy.")
    path = Path("secrets") / (stem + ".yaml")
    expected = (policy["recipient_sets"](rules) or {}).get(path)
    if not expected:
        sys.exit("Invalid or unenrolled hybrid recipients.")
    if not host_mode and not any(key.startswith("age1tagpq1") for key in expected):
        sys.exit("YubiKey not enrolled. Use --host explicitly for local access.")
    if any(parent.is_symlink() for parent in path.parents):
        sys.exit("Refusing a symlinked secrets directory.")
    with tempfile.TemporaryDirectory(dir=runtime["tmp"]) as directory:
        work = Path(directory)
        snapshot = work / "cipher.yaml"
        original = regular(path)
        snapshot.write_bytes(original)
        if not policy["valid_secret"](snapshot, expected):
            sys.exit("Invalid ciphertext or recipients.")
        plain = decrypt(runtime, host_mode, original, token)
        edited = edit(runtime, work, plain)
        if edited is None:
            return
        ciphertext = encrypt(edited, expected)
        snapshot.write_bytes(ciphertext)
        if not policy["valid_secret"](snapshot, expected):
            sys.exit("Encryption did not produce the required hybrid recipients.")
        lock = os.open(path.parent, os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW)
        try:
            fcntl.flock(lock, fcntl.LOCK_EX)
            if any(parent.is_symlink() for parent in path.parents):
                sys.exit("Secrets directory changed during editing.")
            replace(path, ciphertext, original, rules)
        finally:
            os.close(lock)


def cancel(signum, frame):
    raise KeyboardInterrupt


if __name__ == "__main__":
    os.umask(0o077)
    resource.setrlimit(resource.RLIMIT_CORE, (0, 0))
    for sig in (signal.SIGHUP, signal.SIGTERM):
        signal.signal(sig, cancel)
    try:
        main(json.loads(Path(sys.argv[1]).read_bytes()), sys.argv[2:])
    except (
        KeyboardInterrupt,
        OSError,
        ValueError,
        KeyError,
        subprocess.SubprocessError,
    ):
        sys.exit(
            "Edit cancelled or failed. Check the identity, editor and encrypted file."
        )
