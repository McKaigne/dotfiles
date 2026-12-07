# Screenshots that may include LibreWolf, which block_capture hides from
# screenshots and screen shares alike. Unless a screen share is running, the
# LibreWolf rule is lifted for one shot and put back as soon as the shot is
# taken, a share starts, or a minute passes.
#
#   umbriel-capture [--ocr] <noctalia screenshot action> [options...]
#     --ocr   copy the text in the shot instead of the image
#   umbriel-capture --taken [--ocr]
#     what Noctalia pipes the finished shot into

guard="${XDG_RUNTIME_DIR:-/tmp}/umbriel-capture-guard"

restore() {
  umbriel config unset window_rule >/dev/null
}

ocr=false
if [[ ${1:-} == --taken ]]; then
  [[ ${2:-} == --ocr ]] && ocr=true
  restore
  if [[ -f $guard ]]; then
    kill "$(cat "$guard")" 2>/dev/null || true
    rm -f "$guard"
  fi
  if $ocr; then
    text=$(tesseract - - -l eng 2>/dev/null)
    if [[ -n ${text//[[:space:]]/} ]]; then
      printf '%s' "$text" | wl-copy
      notify-send -a Screenshot "Text copied" "$(head -c 200 <<<"$text")"
    else
      notify-send -a Screenshot "No text found"
    fi
  else
    cat >/dev/null
  fi
  exit 0
fi

if [[ ${1:-} == --ocr ]]; then
  ocr=true
  shift
fi

share=$(timeout 1 umbriel subscribe screencast | head -n 1)
if [[ $share == *'"kind":"clear"'* ]]; then
  [[ -f $guard ]] && kill "$(cat "$guard")" 2>/dev/null
  umbriel config set window_rule "$(umbriel config get window_rule | jq -r '
    def toml:
      if type == "object" then "{" + (to_entries | map("\(.key | tojson) = \(.value | toml)") | join(", ")) + "}"
      elif type == "array" then "[" + (map(toml) | join(", ")) + "]"
      else tojson end;
    map(select((.block_capture == true and .match.app_id == "^librewolf$") | not)) | toml')" >/dev/null
  (
    while read -r event; do
      [[ $event == *'"kind":"clear"'* ]] || break
    done < <(timeout 60 umbriel subscribe screencast)
    restore
    rm -f "$guard"
  ) </dev/null >/dev/null 2>&1 &
  echo $! >"$guard"
fi

taken="$0 --taken"
$ocr && taken+=" --ocr"
noctalia msg "$@" --pipe-to-command --pipe-command "$taken" >/dev/null
