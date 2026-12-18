import http.client
import json
from pathlib import Path
import shlex
import socket
from stat import S_IMODE
import subprocess
import sys
import tempfile
import time
import uuid


def check_service(command, home, helper, key, config, server_id):
    with socket.socket() as sock:
        sock.bind(("127.0.0.1", 0))
        port = sock.getsockname()[1]
    command = [*command[:-2], str(port), command[-1]]
    env = {"HOME": str(home)}
    for _ in range(2):
        with subprocess.Popen(command, env=env, stdout=subprocess.DEVNULL) as process:
            try:
                for attempt in range(100):
                    assert process.poll() is None
                    conn = http.client.HTTPConnection("127.0.0.1", port, timeout=3)
                    try:
                        conn.request("GET", "/v1/models")
                        break
                    except ConnectionRefusedError:
                        time.sleep(0.1)
                else:
                    raise TimeoutError("CLIProxyAPI did not start")
                response = conn.getresponse()
                assert response.status == 401
                response.read()
                assert json.loads(config.read_text())["server"]["server-id"] == server_id
                assert subprocess.check_output(helper, env=env, text=True).strip() == key
                conn.request("GET", "/v1/models", headers={"Authorization": f"Bearer {key}"})
                assert conn.getresponse().status == 200
                conn.close()
            finally:
                process.terminate()
                try:
                    process.wait(timeout=5)
                except subprocess.TimeoutExpired:
                    process.kill()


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
    assert data["server"]["host"] == "127.0.0.1" and data["server"]["port"] == 8317
    server_id = str(uuid.UUID(data["server"]["server-id"]))
    assert data["oauth"]["auth-dir"] == str(auth)
    assert data["access"]["api-keys"] == [key]

    marker = auth / "fixture"
    marker.write_text("synthetic")
    (state / "config.tmp").write_text("interrupted")
    data["server"]["port"] = 1234
    config.write_text(json.dumps(data))
    run(case["command"])
    assert json.loads(config.read_text())["server"]["port"] == 8317
    assert json.loads(config.read_text())["server"]["server-id"] == server_id
    assert marker.read_text() == "synthetic"
    assert run(helper) == key
    if case["service"]:
        check_service(case["service"], home, helper, key, config, server_id)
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
