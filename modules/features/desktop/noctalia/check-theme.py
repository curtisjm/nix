import math
import subprocess
import sys
import tomllib

command = [sys.argv[1], "config", "export", "merged", "--credentials", "omit"]
merged = tomllib.loads(subprocess.check_output(command, text=True))


def check(expected, active, path=""):
    for key, value in expected.items():
        if isinstance(value, dict):
            check(value, active.get(key, {}), path + key + ".")
        elif isinstance(value, float) and isinstance(active.get(key), float) and math.isclose(value, active[key], abs_tol=1e-6):
            continue
        elif active.get(key) != value:
            sys.exit(f"noctalia: saved override masks {path}{key}")


with open(sys.argv[2], "rb") as theme:
    check(tomllib.load(theme), merged)
