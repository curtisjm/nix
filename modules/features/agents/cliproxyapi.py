import json
import os
from pathlib import Path
import re
import secrets
import sys

state = Path.home() / ".local/state/cliproxyapi"
auth = state / "auth"
config = state / "config.yaml"


def read_key():
    try:
        (key,) = json.loads(config.read_text())["access"]["api-keys"]
        if isinstance(key, str) and re.fullmatch("[0-9a-f]{64}", key):
            return key
    except (OSError, ValueError, KeyError, TypeError):
        pass
    sys.exit("Cannot read the local CLIProxyAPI key. Check the cliproxyapi user service.")


for path in (state, auth, config):
    if path.is_symlink():
        sys.exit(f"CLIProxyAPI refuses symlink at {path}")

if sys.argv[1:] == ["key"]:
    print(read_key())
    sys.exit()

host, port, executable = sys.argv[1:]
os.umask(0o077)
for directory in (state, auth):
    directory.mkdir(parents=True, exist_ok=True)
    directory.chmod(0o700)
os.chdir(state)

settings = {
    "server": {"host": host, "port": int(port)},
    "oauth": {"auth-dir": str(auth)},
    "access": {"api-keys": [read_key() if config.exists() else secrets.token_hex(32)]},
}
pending = state / "config.tmp"
pending.unlink(missing_ok=True)
with pending.open("x") as output:
    json.dump(settings, output)
pending.replace(config)
os.execl(executable, executable, "-config", str(config))
