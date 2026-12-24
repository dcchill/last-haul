#!/bin/sh
# Run the standalone district with the existing project imports.
set -eu
cd "$(dirname "$0")/../../.."
if [ -n "${GODOT:-}" ]; then
    exec "$GODOT" --path . res://scenes/puas/downtown.tscn -- puas-detail city-stream "$@"
fi
exec flatpak run org.godotengine.Godot --path . res://scenes/puas/downtown.tscn -- puas-detail city-stream "$@"
