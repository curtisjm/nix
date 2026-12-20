set -euo pipefail
: "${NIX_BUILD_TOP:?run inside the Nix check}"
export WLR_BACKENDS=headless WLR_RENDERER=pixman LIBGL_ALWAYS_SOFTWARE=1 GDK_BACKEND=wayland
export XDG_CURRENT_DESKTOP=sway XDG_SESSION_TYPE=wayland WAYLAND_DISPLAY=wayland-1
export TERM=xterm-256color COLORTERM=truecolor
mkdir -p "$HOME"/.config/{tmux,ghostty} "$HOME/.local/share/fleet"
ln -s "$catalog" "$HOME/.local/share/fleet/themes"
sed "s|$profileHome|$HOME|g" "$ghosttyConfig" > "$HOME/.config/ghostty/config"
sed "s|$profileHome|$HOME|g" "$tmuxConfig" > "$HOME/.config/tmux/tmux.conf"
export STARSHIP_CONFIG=${starshipConfig/#"$profileHome"/"$HOME"}
ghostty +validate-config
fleet-theme restore
ghostty +validate-config
ghostty +show-config >settings
grep -Fx 'font-family = JetBrainsMono Nerd Font' settings
grep -Fx 'palette = 4=#82aaff' settings
grep -Fx 'palette = 12=#9ab8ff' settings
grep -Fx 'background-opacity = 0.9' settings
trap 'tmux kill-server 2>/dev/null || true; kill $(jobs -pr) 2>/dev/null || true' EXIT
sway -c /dev/null >sway.log 2>&1 &
for i in {1..100}; do test -S "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" && break; sleep .05; done
test -S "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" || { cat sway.log; exit 1; }

tmux new-session -ds retained 'printf retained; exec sleep 120'
ghostty --command="tmux attach -t retained" >ghostty.log 2>&1 &
client() { tmux list-clients -F '#{client_pid} #{pane_pid} #{pane_current_command}'; }
for i in {1..100}; do [[ $(client) == *sleep ]] && break; sleep .1; done
attached=$(client)
[[ $attached == *sleep ]] || { cat ghostty.log; tmux capture-pane -p; exit 1; }
echo "Attached $attached"
tmux show-options -gv prefix | grep -Fx C-Space
tmux show-options -sv escape-time | grep -Fx 0
tmux set-option -g prefix2 C-a
tmux source-file "$HOME/.config/tmux/tmux.conf"
tmux show-options -gv prefix2 | grep -Fxi none
tmux show-options -gwv mode-keys | grep -Fx vi
wtype -s 500 -M ctrl -s 100 -k space -s 100 -m ctrl -s 100 -k bracketleft -s 100 -k 0 -k v -k dollar -k y -s 150
for i in {1..50}; do tmux show-buffer >/dev/null 2>&1 && break; sleep .05; done
test "$(tmux show-buffer)" = retained
echo "Local vi copy: $(tmux show-buffer)"

bash "$sshCheck"
ghostty --gtk-single-instance=false --class=com.mitchellh.ghostty.Dropdown --command="sleep 120" >dropdown.log 2>&1 &
for i in {1..100}; do
  swaymsg -s "$XDG_RUNTIME_DIR"/sway-ipc.*.sock -t get_tree | jq -r '.. | objects | .app_id // empty' >windows
  grep -qxF com.mitchellh.ghostty.Dropdown windows && break
  sleep .1
done
grep -Fx com.mitchellh.ghostty windows
grep -Fx com.mitchellh.ghostty.Dropdown windows || { cat dropdown.log; exit 1; }

pixel() {
  grim -t ppm -g "$1,360 10x10" - | tail -c 3 | od -An -tx1 | tr -d ' '
}
wait_for_both_window_backgrounds() {
  local expected=$1 first="" bg pid left right
  fleet-theme status
  for bg in 000000 ffffff; do
    swaybg -c "#$bg" >swaybg.log 2>&1 &
    pid=$!
    for i in {1..40}; do
      sleep .1
      left=$(pixel 320)
      right=$(pixel 960)
      [[ "$left" == "$right" ]] || continue
      if [[ $expected == transparent ]]; then
        [[ $left != "$first" ]] && break
      elif [[ $left == "$expected" ]]; then
        break
      fi
    done
    echo "$expected over #$bg, main and dropdown $left $right"
    test "$left" = "$right"
    if [[ $expected == transparent ]]; then
      test "$left" != "$first"
    else
      test "$left" = "$expected"
    fi
    first=$left
    kill "$pid"
    wait "$pid" || true
  done
}
colors() {
  tmux show-options -gwv pane-active-border-style | grep -Fx "fg=#$1"
  starship prompt --status=1 >prompt
  grep -qF "38;2;$2" prompt
  grep -qF "38;2;$3" prompt
  echo "Starship directory $2 and error $3"
}
colors 82aaff '130;170;255' '197;59;83'
wait_for_both_window_backgrounds transparent
fleet-theme toggle
wait_for_both_window_backgrounds 222436
fleet-theme select everforest
wait_for_both_window_backgrounds 2d353b
colors a7c080 '167;192;128' '230;126;128'
fleet-theme toggle
wait_for_both_window_backgrounds transparent
fleet-theme select tokyo-night-moon
fleet-theme toggle
wait_for_both_window_backgrounds 222436
colors 82aaff '130;170;255' '197;59;83'
fleet-theme select nord
tmux new-window -t retained -n editor "nvim -i NONE --listen $XDG_RUNTIME_DIR/theme-test -c 'call writefile([], \"editor-ready\")'"
for i in {1..100}; do test -f editor-ready && break; sleep .05; done
test -f editor-ready
wait_for_both_window_backgrounds 2e3440
fleet-theme toggle
wait_for_both_window_backgrounds transparent
nvim --headless --server "$XDG_RUNTIME_DIR/theme-test" --remote-expr \
  "empty(filter(['Normal', 'SignColumn', 'LineNr', 'WinSeparator'], {_,g -> has_key(nvim_get_hl(0, {'name':g,'link':v:false}), 'bg')}))" 2>&1 | grep -Fx 1
tmux kill-window -t retained:editor
test "$attached" = "$(client)"
echo "Retained $attached"
