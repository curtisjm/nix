unit=desktop-recording.service
recording() {
  systemctl --user is-active --quiet "$unit"
}

choose() {
  local prompt=$1
  shift
  printf '%s\n' "$@" | noctalia dmenu -p "$prompt"
}

record() {
  if recording; then
    systemctl --user stop "$unit"
    return
  fi
  local audio camera source=portal
  local -a inputs=()
  audio=$(choose Audio "No audio" "Microphone" "System audio" "Microphone and system audio") || return 0
  case "$audio" in
    "No audio") ;;
    "Microphone") inputs=(-a default_input) ;;
    "System audio") inputs=(-a default_output) ;;
    "Microphone and system audio") inputs=(-a 'default_output|default_input') ;;
    *) return 0 ;;
  esac
  camera=$(choose Webcam "No overlay" "Bottom right") || return 0
  case "$camera" in
    "No overlay") ;;
    "Bottom right") source+='|/dev/video0;halign=end;valign=end;width=24%;height=24%' ;;
    *) return 0 ;;
  esac

  local directory="$HOME/Videos/Recordings"
  mkdir -p "$directory"
  # The portal provides the PipeWire stream shown by Noctalia's privacy widget.
  # A single recorder owns the camera and finalizes the file on SIGINT.
  local result=0
  systemd-run --user --wait --collect --unit="$unit" --service-type=exec \
    --property=PartOf=graphical-session.target --property=KillSignal=SIGINT \
    "$(command -v gpu-screen-recorder)" -w "$source" -f 60 "${inputs[@]}" \
    -o "$directory/Recording-$(date +%Y%m%d-%H%M%S-%N).mp4" || result=$?
  # gpu-screen-recorder returns 60 when the user cancels the portal picker.
  if (( result != 0 && result != 60 )); then
    notify-send "Recording failed" "Check journalctl --user -u $unit for details."
    return 1
  fi
}

action=$1
if [[ $action == menu ]]; then
  label="Start recording"
  if recording; then label="Stop recording"; fi
  action=$(choose Capture "Region" "Window" "Full screen" "Pick color" "Extract text" "$label") || exit 0
fi
case "$action" in
  region|Region) noctalia msg screenshot-region --annotate ;;
  window|Window) noctalia msg screenshot-window --annotate ;;
  screen|"Full screen") noctalia msg screenshot-fullscreen --no-annotate ;;
  color|"Pick color") noctalia msg color-pick ;;
  ocr|"Extract text")
    noctalia msg screenshot-region --no-annotate --no-save-to-file --no-copy-to-clipboard \
      --pipe-to-command --pipe-command "$OCR_COMMAND"
    ;;
  record|"Start recording"|"Stop recording") record ;;
  "") exit 0 ;;
  *) exit 2 ;;
esac
