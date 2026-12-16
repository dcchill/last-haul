"""Load the inspected bridge in this Blender session only."""
import os
import sys
import time
from pathlib import Path
import bpy

sys.path.insert(0,str(Path(__file__).resolve().parents[2]/".animation-local/mcp"))
from blender_addon import bridge

prefs = bridge.preferences()
prefs.host = "127.0.0.1"
prefs.port = int(os.environ["BLENDER_MCP_PORT"])
prefs.token = os.environ["BLENDER_MCP_TOKEN"]
bpy.context.scene.render.engine = "CYCLES"
bpy.context.scene.cycles.device = "CPU"
bpy.context.scene.cycles.samples = 4
bpy.context.scene.render.resolution_percentage = 35
bridge.start_server()
try:
    marker = Path(os.environ["LH_MCP_MARKER"])
    marker.touch()
    while marker.exists():
        bridge._drain()
        time.sleep(0.02)
finally:
    bridge.stop_server()
