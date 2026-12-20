set -euo pipefail
export HOME="$TMPDIR/home" XDG_RUNTIME_DIR="$TMPDIR/runtime" SHELL="$BASH"
export XDG_CONFIG_HOME="$HOME/.config" XDG_STATE_HOME="$HOME/.local/state"
mkdir -m 700 "$HOME" "$XDG_RUNTIME_DIR"
mkdir -p "$HOME/.local/state/fleet" "$HOME/.local/share/fleet"
ln -s "$catalog" "$HOME/.local/share/fleet/themes"
cp -rL --no-preserve=mode "$configFiles" "$XDG_CONFIG_HOME"
sed -i "s|$account|$HOME|g" "$XDG_CONFIG_HOME/noctalia/fleet.toml"
noctalia --version
for entry in "$catalog"/*; do
  [[ -d $entry ]] || continue
  theme=${entry##*/}
  for transparent in true false; do
    images=("$catalog/$theme/$transparent"/*)
    ln -sfnT "${images[0]}" "$HOME/.local/state/fleet/current"
    noctalia config validate
    python3 "$verifyTheme" noctalia "$HOME/.local/state/fleet/current/noctalia.toml"
    noctalia config export full --credentials omit > merged.toml
    python3 - "$theme" "$transparent" "$greeterConfig" <<'PY'
import sys, tomllib

with open(sys.argv[3], "rb") as f:
    assert tomllib.load(f) == {"session": {"default": "Hyprland"}}
with open("merged.toml", "rb") as f:
    config = tomllib.load(f)
assert config["bar"]["main"]["position"] == "right"
assert config["bar"]["order"] == ["main"]
assert config["theme"]["custom_palette"] == "fleet-" + sys.argv[1]
assert config["shell"]["greeter_sync"]["auto_sync"]
assert config["shell"]["clipboard_enabled"]
capture = config["shell"]["screenshot"]
assert capture["copy_to_clipboard"] and capture["save_to_file"] and capture["annotate"]
assert capture["directory"].endswith("/Pictures/Screenshots")
assert config["lockscreen"]["lock_before_suspend"] and config["lockscreen"]["fingerprint"]
assert config["keybinds"]["up"] == ["Up", "Ctrl+p"]
assert config["keybinds"]["down"] == ["Down", "Ctrl+n"]
for provider in ["panels", "session", "windows"]:
    assert config["shell"]["launcher"]["providers"][provider]["global"]
if sys.argv[2] == "false":
    assert config["bar"]["main"]["background_opacity"] == 1
    assert not config["bar"]["main"]["compositor_blur"]
    assert config["shell"]["panel"]["transparency_mode"] == "solid"
PY
    Hyprland --verify-config -c "$XDG_CONFIG_HOME/hypr/hyprland.lua" > hypr.log 2>&1 || {
      cat hypr.log
      exit 1
    }
    grep 'config ok' hypr.log
    echo "$theme transparency=$transparent"
  done
done
