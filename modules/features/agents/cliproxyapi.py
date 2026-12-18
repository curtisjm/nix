import json
import os
from pathlib import Path
import re
import secrets
import sys
import uuid

state = Path.home() / ".local/state/cliproxyapi"
auth = state / "auth"
config = state / "config.yaml"


def identity():
    try:
        data = json.loads(config.read_text())
        (key,) = data["access"]["api-keys"]
        server_id = uuid.UUID(str(data["server"]["server-id"]))
        if isinstance(key, str) and re.fullmatch("[0-9a-f]{64}", key):
            return key, str(server_id)
    except (OSError, ValueError, KeyError, TypeError):
        pass
    sys.exit("Cannot read the local CLIProxyAPI key. Check the cliproxyapi user service.")


for path in (state, auth, config):
    if path.is_symlink():
        sys.exit(f"CLIProxyAPI refuses symlink at {path}")

if sys.argv[1:] == ["key"]:
    print(identity()[0])
    sys.exit()

host, port, executable = sys.argv[1:]
os.umask(0o077)
for directory in (state, auth):
    directory.mkdir(parents=True, exist_ok=True)
    directory.chmod(0o700)
os.chdir(state)

key, server_id = identity() if config.exists() else (secrets.token_hex(32), str(uuid.uuid4()))
settings = {
    "server": {"host": host, "port": int(port), "server-id": server_id},
    "oauth": {"auth-dir": str(auth)},
    "access": {"api-keys": [key]},
}
pending = state / "config.tmp"
pending.unlink(missing_ok=True)
with pending.open("x") as output:
    json.dump(settings, output)
pending.replace(config)
os.execl(executable, executable, "-config", str(config))
