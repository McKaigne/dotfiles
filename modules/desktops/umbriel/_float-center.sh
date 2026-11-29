# Float the focused window, sized from the tile it leaves and centered: a
# maximized tile becomes a 16:9 window at 70% of the screen width, anything
# narrower becomes half as wide (8:9). A floating window goes back to its tile.
window=$(umbriel focused-window --json)
if [ "$(jq -r .floating <<<"$window")" = true ]; then
  umbriel msg window-toggle-floating
  exit
fi

output=$(jq -r .output <<<"$window")
read -r uw uh < <(umbriel outputs --json |
  jq -r --arg o "$output" '.[] | select(.name == $o) | .usable_area | "\(.width) \(.height)"')
read -r width height x y < <(awk -v w="$(jq -r .w <<<"$window")" -v uw="$uw" -v uh="$uh" 'BEGIN {
  h = uw * 0.7 * 9 / 16
  if (h > uh * 0.9) h = uh * 0.9
  full = h * 16 / 9
  width = (w >= uw * 0.75) ? full : full / 2
  printf "%.4f %.4f %d %d\n", width / uw, h / uh, (uw - width) / 2, (uh - h) / 2
}')

umbriel msg window-toggle-floating
umbriel msg window-set-primary-extent "$width"
umbriel msg window-set-secondary-extent "$height"
# Place it from the target size: the app may not have shrunk yet, and
# window-center would center its old full height, up against the bar.
umbriel msg window-move-to top_left "$x" "$y" --window "$(jq -r .id <<<"$window")"
