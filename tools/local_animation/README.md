# Last Haul local animation bench

Start reconstruction with [iterative reference matching](MATCHING.md). It includes a measured survivor example and an isolated game animator test. The older commands below cover extraction, Blender interchange and a limited planar fixture. Their original machine paths may be absent.

## Legacy arm raise and extraction

Run from the repository root on this Windows laptop. The default command creates an original 1.5 second lateral arm raise and checks it on a separate copy of the [survivor](../../assets/survivor/README.md).

```powershell
$p = 'C:/AI-Animation/.venv/Scripts/python.exe'
& $p tools/local_animation/run.py
& $p tools/local_animation/run.py --side Right
& $p tools/local_animation/run.py --video 'D:/capture/take.mp4' --rights 'Own recording, performer consent on file'
```

The last command is an example for authorized footage. It extracts only. Use an upright video with square pixels. Add `--planar --side Left` only for a 24 fps static front camera, unmirrored, starting in the survivor A pose, with a single visible performer raising one nearly straight arm sideways. Keep the take short. Other movements require their own calibration, mappings, constraints and tests. Missing or low-confidence required joints stop the solve. A successful extraction can still include empty frames.

## Outputs and checks

Each run prints a new ignored `.animation-local/YYYYMMDD-HHMMSS` folder. Keep the footage and outputs private. Check [the rights record](../../assets/survivor/LICENSE.txt) before any release. The test uses an original authored action with no gameplay events. It leaves the survivor library, separate first-person hands, runtime pose blending and procedural layers alone.

* Inspect `reference-sheet/manifest.json` for hash, timing and requested seeks. Inspect the overlay JPEGs before accepting the solve. Review raw `pose.jsonl` and `hand.jsonl` by decoded PTS. Each point is [x,y,z,visibility,presence] in MediaPipe order. Null means unknown. Image x/y are normalized right/down, z is relative depth. Model world estimates are in metres around the hips or each hand's centre. The two coordinate systems are independent. Hand list order can change.
* Coverage counts use pose visibility and presence at least 0.6, and any detected hand for each hand index. Check the detection histogram for missing hands. The solver checks handedness and proximity to the pose wrist. See `wrist-source.json` for pose fallback. It computes projected shoulder and elbow angle deltas from frame zero, limits apparent bend to 0.21 rad and applies a three-frame confidence-weighted average. `solved.json` contains seconds and local rotation deltas in radians. Blender maps the camera-plane axis into each rest bone and leaves depth, fingers and other joints at rest.
* Check `candidate.blend`, `candidate.glb`, rig JSON, normal-speed MP4s, frame PNGs and sheets. Godot loads the GLB through GLTFDocument in an isolated review project. Front and side are orthographic. Approach and near use the game's default 80 degree FOV at 2.4 and 1.25 m. The fixture checks 52 bones, clip name, duration, wrist trajectory, peak timing, step size and recovery. See `comparison.json` and `mcp.json`. Synthetic fixture thresholds in run.py only apply to this raise. Human approval, full game integration, co-op, finger articulation and contact are separate gates.
* Use `run.json` and stage logs for diagnostics. Peak MiB is for the launched process only. Windows Python and Godot launchers can exclude the actual worker. Use the extraction reports for the Python worker. Stages run serially. PyAV streams frames with two decoder threads and a 960 px inference limit. The two models run separately. Blender uses four threads, FFmpeg encoding three. Godot uses local OpenGL compatibility. Review PNGs grow with duration.

## Installed components

Python 3.12 in C:/AI-Animation/.venv uses requirements.txt plus Blender Animation MCP 0.1.0. The ignored local directory contains FFmpeg/FFprobe 9.1 copied from WinGet, the inspected [MCP checkout](https://github.com/kevindowling/blender_animation_mcp/tree/4d5484e8a27757c324b76d395de7ee6481d0b08e), base.blend and model bundles. Blender 5.3 is under Program Files. LH_BLENDER overrides its executable. Godot 4.7.2 is in the repository root. The reference and inspection helpers come from the installed Last Haul animation skill.

Model sources are [Pose Lite v1](https://storage.googleapis.com/mediapipe-models/pose_landmarker/pose_landmarker_lite/float16/1/pose_landmarker_lite.task) and [Hand v1](https://storage.googleapis.com/mediapipe-models/hand_landmarker/hand_landmarker/float16/1/hand_landmarker.task). extract.py checks the SHA-256 values recorded at installation. Review model and MCP distribution rights before sharing any dependencies. No network is needed to run.

The local project Codex configuration launches local_mcp.py over stdio. Tool discovery is lazy. The first Blender call starts the bridge on loopback with a random port and session token. Normal client shutdown closes the worker. No global Blender preferences are changed. The default scene is the imported base copy. For a specific candidate run the following with its actual run directory.

```powershell
& $p tools/local_animation/local_mcp.py --probe .animation-local/20261216-142311
```

The probe opens candidate.blend and records tool inventory, ping and rig inspection. Close other active Blender workers before a long batch on the 16 GB laptop.
