#!/usr/bin/env bash
# Run on a dedicated virtual X display from the imported repository.
set -eu
: "${DISPLAY:?Use a virtual display}"
out="$PWD/.godot/gap"
mode=${1:-export}
scene=$mode
folder=probes
size=2560x1440
extra=()
case $mode in
  export) size=1920x1080; folder=trial ;;
  uhd|tiles4k) size=3840x2160; folder=uhd ;;
  pilot|tiles) ;;
  fixture) size=960x540 ;;
  portal|reflection|transfer)
    size=1440x810
    extra=(--fixed-fps 60)
    if [[ $mode != transfer ]]; then scene=walk; fi ;;
  *) exit 2 ;;
esac
args=("$out/$folder" woodlands high range select district town sites city-profile regional-roads redevelopment fidelity roads deane-review preview deane_corner market_front market_in)
if ((${#extra[@]})); then args=(district-walk market-walk walk-frames district-meter deane-review daylight "$mode"); fi
mkdir -p "$out/user"
exec 9>"$out/lock"
flock -n 9
nice -n 15 taskset -c 2-13 flatpak run --filesystem="$PWD" --nosocket=wayland --socket=x11 \
    --env=DISPLAY="$DISPLAY" --command=env org.godotengine.Godot XDG_DATA_HOME="$out/user" \
    APPDATA="$out/user" /app/bin/godot-bin --path . --audio-driver Dummy --display-driver x11 \
    --disable-vsync --resolution "$size" --max-fps 45 "${extra[@]}" "res://.godot/gap/$scene.tscn" -- "${args[@]}"
