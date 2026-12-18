set -euo pipefail
export HOME=$TMPDIR/home XDG_RUNTIME_DIR=$TMPDIR/runtime
export XDG_STATE_HOME=$HOME/state XDG_DATA_HOME=$HOME/share
mkdir -m700 -p "$XDG_RUNTIME_DIR" "$XDG_DATA_HOME/fleet"
current=$XDG_STATE_HOME/fleet/current
published=$HOME/.t3/userdata/themes/fleet.json
install_catalog() {
  ln -sfnT "$1" "$XDG_DATA_HOME/fleet/themes"
  fleet-theme restore
}
status() {
  fleet-theme status | jq -e ".theme==\"$1\" and .transparency==$2 and .wallpaper==\"$3\""
  test -s "$current/wallpaper.png"
}
published_colors() {
  test -f "$published" && test ! -L "$published" || exit 1
  jq -e ".name==\"Fleet\" and .canvas==\"#$1\" and .accent==\"#$2\"" "$published"
}
install_catalog "$catalog"
test "$(fleet-theme list)" = $'everforest\ntokyo-night-moon'
status tokyo-night-moon true orbit
published_colors 222436 82aaff
sock=$XDG_RUNTIME_DIR/editor
nvim --headless --listen "$sock" -i NONE -c "call setline(1, 'unsaved')" -c "call writefile([], 'ready')" &
pid=$!
trap 'kill "$pid" 2>/dev/null || true' EXIT
for i in {1..200}; do test -e ready && break; sleep .05; done
test -e ready
editor() {
  actual=$(nvim --headless --server "$sock" --remote-expr \
    "json_encode([g:colors_name, &modified, getline(1), map(['Normal','DiffAdd','Function','DiagnosticError'], {_,g -> nvim_get_hl(0, {'name':g,'link':v:false})})])")
  echo "$actual" | jq -e ".[0:3]==[\"$1\",1,\"unsaved\"]"
  colors=$(echo "$actual" | jq -r '.[3] | .[0].bg,.[0].fg,.[1].bg,.[2].fg,.[3].fg' | xargs printf '%06x ')
  echo "$1 Normal bg/fg, DiffAdd, Function, DiagnosticError: $colors"
  test "$colors" = "$2 "
}
editor tokyonight-moon "222436 c8d3f5 2a4556 82aaff c53b53"
fleet-theme toggle
fleet-theme select everforest
status everforest false orbit
published_colors 2d353b a7c080
editor everforest "2d353b d3c6aa 425047 a7c080 e67e80"
cp "$current/wallpaper.png" first.png
fleet-theme cycle
if cmp -s first.png "$current/wallpaper.png"; then exit 1; fi
install_catalog "$catalog"
if fleet-theme select ../bogus 2>/dev/null; then exit 1; fi
status everforest false tide
install_catalog "$rollback"
status tokyo-night-moon false orbit
test ! -e "$current/fleet.json"
editor tokyonight-moon "222436 c8d3f5 2a4556 91bbff c53b53"
test "$(nvim --headless --server "$sock" --remote-expr 'luaeval("require(\"tokyonight.colors\").setup({style=\"moon\"}).bg_float")')" = "#112233"
test "$(nvim --headless --server "$sock" --remote-expr 'printf("%06x", nvim_get_hl(0, {"name":"Visual","link":v:false}).bg)')" = "334455"
ln -s "$sock" "$XDG_STATE_HOME/fleet/editors/99999999"
fleet-theme restore
test ! -L "$XDG_STATE_HOME/fleet/editors/99999999"
nvim --headless --server "$sock" --remote-send '<Cmd>qa!<CR>'
wait "$pid"
trap - EXIT
jq -e 'all(.[]; (.opacity // 1)==1 and .blur!=true) and .panel.mode=="solid"' "$current/surfaces.json"
fleet-theme cycle
fleet-theme toggle
status tokyo-night-moon true tide
jq -e '.bar.opacity==0.88 and .bar.blur and .fullscreen.opacity==1 and .panel.mode=="soft"' "$current/surfaces.json"
install_catalog "$catalog"
status tokyo-night-moon true tide
touch blocked
result=0
T3CODE_HOME=$PWD/blocked fleet-theme select everforest 2>failure || result=$?
test "$result" = 3
grep -F 't3: reload failed' failure
status everforest true orbit
fleet-theme restore
published_colors 2d353b a7c080
