import json
from pathlib import Path
import shlex
from stat import S_IMODE
import subprocess
import sys
import tempfile


def check(case, home):
    settings = json.loads(Path(case["settings"]).read_text())
    assert settings["env"]["ANTHROPIC_BASE_URL"] == "http://127.0.0.1:8317"
    assert {"ANTHROPIC_API_KEY", "ANTHROPIC_AUTH_TOKEN"}.isdisjoint(settings["env"])
    helper = shlex.split(settings["apiKeyHelper"])

    def run(args, success=True):
        result = subprocess.run(args, env={"HOME": str(home)}, capture_output=True, text=True)
        assert (result.returncode == 0) == success, "Unexpected launcher exit status"
        if not success:
            assert not result.stdout and "CLIProxyAPI" in result.stderr
        return result.stdout.strip()

    run(helper, False)
    config = Path(run(case["command"]))
    state = home / ".local/state/cliproxyapi"
    auth = state / "auth"
    assert config == state / "config.yaml"
    for path, mode in [(state, 0o700), (auth, 0o700), (config, 0o600)]:
        assert S_IMODE(path.stat().st_mode) == mode
    key = run(helper)
    assert key and key not in json.dumps(settings)
    data = json.loads(config.read_text())
    assert data["server"] == {"host": "127.0.0.1", "port": 8317}
    assert data["oauth"]["auth-dir"] == str(auth)
    assert data["access"]["api-keys"] == [key]

    marker = auth / "fixture"
    marker.write_text("synthetic")
    (state / "config.tmp").write_text("interrupted")
    data["server"]["port"] = 1234
    config.write_text(json.dumps(data))
    run(case["command"])
    assert json.loads(config.read_text())["server"]["port"] == 8317
    assert marker.read_text() == "synthetic"
    assert run(helper) == key
    config.write_text("{}")
    run(helper, False)
    run(case["command"], False)
    config.unlink()
    config.symlink_to(marker)
    run(helper, False)
    run(case["command"], False)
    assert marker.read_text() == "synthetic"
    return key


seen = set()
for name, case in json.loads(Path(sys.argv[1]).read_text()).items():
    with tempfile.TemporaryDirectory() as directory:
        key = check(case, Path(directory))
        assert key not in seen
        seen.add(key)
        print(f"{name} verified local Claude endpoint and private restart state")
