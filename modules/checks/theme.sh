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
  test -s "$current"/wallpaper.*
}
published_colors() {
  test -f "$published" && test ! -L "$published" || exit 1
  jq -e --arg bg "#$1" --arg accent "#$2" --arg fg "#$3" '
    .name == "Fleet" and .canvas == $bg and .accent == $accent and
    ([.colors | .canvas, .chrome, .codeBackground, .sidebar, .terminalBackground] | all(. == $bg)) and
    .colors.focus == $accent and .colors.surfaceRaised == .colors.messageSurface and
    .colors.sidebarRowSelected == .colors.terminalSelection and
    ([.colors | .text, .messageForeground, .codeForeground, .sidebarForeground, .terminalForeground] | all(. == $fg))
  ' "$published"
}
install_catalog "$catalog"
test "$(fleet-theme list | wc -l)" -eq 11
status tokyo-night-moon true primary
published_colors 222436 82aaff c8d3f5
sock=$XDG_RUNTIME_DIR/editor
nvim --headless --listen "$sock" -i NONE -c "call setline(1, 'unsaved')" -c "call writefile([], 'ready')" &
pid=$!
trap 'kill "$pid" 2>/dev/null || true' EXIT
for i in {1..200}; do test -e ready && break; sleep .05; done
test -e ready
probe="json_encode([g:colors_name, &modified, getline(1), \
  map(['Normal','DiffAdd','Function','DiagnosticError'], {_,g -> nvim_get_hl(0, {'name':g,'link':v:false})}), \
  map(range(16), {_,i -> get(g:, 'terminal_color_' . i, '')})])"
editor() {
  local actual colors
  actual=$(nvim --headless --server "$sock" --remote-expr "$probe")
  echo "$actual" | jq -e ".[0:3]==[\"$1\",1,\"unsaved\"]"
  echo "$actual" | jq -e --slurpfile config "$current/neovim.json" '.[4] == $config[0].ansi'
  # Nord draws the added line with reverse video.
  colors=$(echo "$actual" | jq -r '.[3] | .[0].bg, .[0].fg,
    (.[1] | if .reverse then .fg else .bg end), .[2].fg, .[3].fg' | xargs printf '%06x ')
  echo "$1 Normal bg/fg, DiffAdd, Function, DiagnosticError: $colors"
  test "$colors" = "$2 "
  if [ "$1" = gruvbox ]; then
    echo "$actual" | jq -e '.[4] | [.[0], .[15], .[12], .[13]] == ["#242424", "#dfdccf", "#7daea3", "#e089a1"]'
  fi
  rm -f startup.json
  nvim --headless -i NONE -c "call writefile([$probe], 'startup.json')" -c 'qa!'
  echo "$actual" | jq -e --slurpfile startup startup.json '.[0] == $startup[0][0] and .[3:] == $startup[0][3:]'
}
editor tokyonight-moon "222436 c8d3f5 2a4556 82aaff c53b53"
fleet-theme toggle
while read -r id scheme colors; do
  fleet-theme select "$id"
  status "$id" false primary
  jq -e --slurpfile editor "$current/neovim.json" '
    .accent as $accent |
    (if $editor[0].colorscheme == "rose-pine-main" then $editor[0].palette.leaf else $editor[0].ansi[10] end) as $success |
    .colors.sidebarRowSelected as $selection |
    def function_color($selector):
      any(split("}")[]; contains(".chat-markdown-codeblock pre") and
        contains($selector) and contains("color: \($accent) !important"));
    .css | function_color("color:#9d6afb") and function_color("color: rgb(157, 106, 251)") and
      contains("--context-chip-mention: \($accent)") and
      contains("--trees-selected-bg-override: \($selection)") and
      contains("--trees-icon-green: \($success)") and
      contains("--color-indigo-300: \($accent)") and
      contains("--success-foreground: \($success)") and
      contains("--color-emerald-300: var(--success-foreground)") and
      contains("--chat-composer-contrast-outline: \($accent)")
  ' "$published"
  if [[ $id == hazy-peak ]]; then
    published_colors cccccc 333333 474747
    jq -e '.ansi[7] == "#535353" and .ansi[15] == "#4b4b4b"' "$current/neovim.json"
    jq -e '.appearance == "light"' "$published"
    jq -e '.base == "light"' "$current/claude.json"
    test "$(nvim --headless --server "$sock" --remote-expr '&background')" = light
  else
    jq -e '.appearance == "dark"' "$published"
    test "$(nvim --headless --server "$sock" --remote-expr '&background')" = dark
  fi
  if [[ $id == nord ]]; then
    published_colors 2e3440 88c0d0 d8dee9
    jq -e '(.css | contains("--radius: 0px")) and .colors.surfaceRaised == "#3b4252" and .colors.input == "#4c566a"' "$published"
  fi
  editor "$scheme" "$colors"
  fleet-theme cycle
  if [[ $id == hazy-peak ]]; then
    status "$id" false primary
  else
    status "$id" false secondary
  fi
done <<'THEMES'
ayu-dark ayu 0b0e14 bfbdb6 1d2214 ffb454 d95757
catppuccin-mocha catppuccin-mocha 1e1e2e cdd6f4 364143 89b4fa f38ba8
flexoki-dark flexoki 100f0f cecdc3 879a39 da702c d14d41
gruvbox-dark gruvbox 242424 dfdccf 62693e b8bb26 fb4934
hazy-peak quiet cccccc 474747 b4c4b6 474747 873f3f
kanagawa-wave kanagawa 1f1f28 dcd7ba 2b3328 7e9cd8 e82424
nord nord 2e3440 d8dee9 a3be8c 88c0d0 bf616a
one-dark onedark 282c34 abb2bf 31392b 61afef e86671
rose-pine-main rose-pine 191724 e0def4 333c48 ebbcba eb6f92
THEMES
install_catalog "$rollback"
editor rose-pine "191724 aaffcc 333c48 ebbcba eb6f92"
fleet-theme select one-dark
editor onedark "282c34 aaffcc 31392b 61afef e86671"
install_catalog "$catalog"
fleet-theme select everforest
status everforest false primary
published_colors 2d353b a7c080 d3c6aa
editor everforest "2d353b d3c6aa 425047 a7c080 e67e80"
cp "$current"/wallpaper.* first.png
fleet-theme cycle
if cmp -s first.png "$current"/wallpaper.*; then exit 1; fi
install_catalog "$catalog"
if fleet-theme select ../bogus 2>/dev/null; then exit 1; fi
status everforest false secondary
install_catalog "$rollback"
status tokyo-night-moon false primary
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
status tokyo-night-moon true secondary
jq -e '.bar.opacity==0.86 and .bar.blur and .fullscreen.opacity==1 and .panel.mode=="soft"' "$current/surfaces.json"
install_catalog "$catalog"
status tokyo-night-moon true secondary
touch blocked
result=0
T3CODE_HOME=$PWD/blocked fleet-theme select everforest 2>failure || result=$?
test "$result" = 3
grep -F 't3: reload failed' failure
status everforest true primary
fleet-theme restore
published_colors 2d353b a7c080 d3c6aa
