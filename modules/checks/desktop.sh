set -euo pipefail
export HOME="$TMPDIR/home" XDG_RUNTIME_DIR="$TMPDIR/runtime" SHELL="$BASH"
export XDG_CONFIG_HOME="$HOME/.config" XDG_STATE_HOME="$HOME/.local/state"
mkdir -m 700 "$HOME" "$XDG_RUNTIME_DIR"
mkdir -p "$HOME/.local/state/fleet" "$HOME/.local/share/fleet"
ln -s "$catalog" "$HOME/.local/share/fleet/themes"
cp -rL --no-preserve=mode "$configFiles" "$XDG_CONFIG_HOME"
sed -i "s|$account|$HOME|g" "$XDG_CONFIG_HOME/noctalia/fleet.toml"
verify_hyprland() {
  Hyprland --verify-config -c "$XDG_CONFIG_HOME/hypr/hyprland.lua" > hypr.log 2>&1 || {
    cat hypr.log
    exit 1
  }
  grep 'config ok' hypr.log
}
# A running compositor can reload before activation repairs a retired wallpaper.
ln -s "$catalog/tokyo-night-moon/true/removed-wallpaper" "$XDG_STATE_HOME/fleet/current"
test ! -e "$XDG_STATE_HOME/fleet/current"
verify_hyprland
noctalia --version
for entry in "$catalog"/*; do
  [[ -d $entry ]] || continue
  theme=${entry##*/}
  for transparent in true false; do
    images=("$catalog/$theme/$transparent"/*)
    ln -sfnT "${images[0]}" "$HOME/.local/state/fleet/current"
    noctalia config validate
    python3 "$verifyTheme" noctalia "$HOME/.local/state/fleet/current/noctalia.toml"
    verify_hyprland
    echo "$theme transparency=$transparent"
  done
done
