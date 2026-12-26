"""Make a silent, frame-accurate review reel from motion_lab captures."""
import argparse
from html import escape
from pathlib import Path
import subprocess


def render(output, sources):
    command = ['ffmpeg', '-v', 'error', '-nostdin', '-n']
    lengths = []
    for folder in sources:
        frames = sorted(folder.glob('[0-9][0-9][0-9][0-9].jpg'))
        if not frames or any(p.stem != f'{i:04}' for i, p in enumerate(frames)):
            raise ValueError(f'Expected contiguous 60 Hz frames in {folder}')
        lengths.append(len(frames))
        command.extend(['-framerate', '60', '-i', str(folder/'%04d.jpg')])
    filters = []
    for i, length in enumerate(lengths):
        filters.append(f'[{i}:v]scale=768:432:flags=lanczos,setsar=1,'
                       f'tpad=stop_mode=clone:stop={max(lengths)-length}[v{i}]')
    labels = ''.join(f'[v{i}]' for i in range(len(lengths)))
    filters.append(f'{labels}hstack=inputs={len(lengths)}')
    subprocess.run(command + ['-filter_complex', ';'.join(filters), '-an', '-c:v', 'libx264',
                              '-crf', '16', '-pix_fmt', 'yuv420p', '-g', '15', str(output)], check=True)
    return lengths


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('output', type=Path)
    parser.add_argument('before', type=Path)
    parser.add_argument('candidate', type=Path)
    parser.add_argument('reference', nargs='?', type=Path)
    group = parser.add_mutually_exclusive_group()
    group.add_argument('--source', action='store_true', help='Label a raw Blender / Godot pair')
    group.add_argument('--labels', nargs=2, help='Name the first two columns')
    args = parser.parse_args()
    sources = [args.before, args.candidate]
    labels = ['Source · Blender', 'Source · Godot'] if args.source else ['Before', 'Candidate']
    if args.labels:
        labels = args.labels
    if args.reference:
        sources.append(args.reference)
        labels.append('Equipped AR-15')
    args.output.mkdir(parents=True, exist_ok=True)
    lengths = render(args.output/'comparison.mp4', sources)
    columns = ''.join(f'<b>{escape(name)} · {n} frames</b>' for name, n in zip(labels, lengths))
    page = """<!doctype html><meta charset="utf-8"><title>Last Haul | Motion review</title>
<style>body{background:#151919;color:#ebe8dc;font:16px system-ui;margin:3vw}
header{display:flex;text-align:center}b{flex:1}video,input{width:100%}
button,select{background:#35413c;color:inherit;padding:9px;border:none;margin:5px}</style>
<header>LABELS</header><video src="comparison.mp4" muted playsinline></video>
<input type="range" min="0" max="LAST" value="0" aria-label="Frame">
<button id="back">←</button><button id="play">Play / pause</button><button id="next">→</button>
<select aria-label="Speed"><option>1</option><option>0.5</option><option>0.25</option></select>
<output></output><p>60 Hz · Equal elapsed time · Shorter takes hold their final pose</p>
<script>
const video=document.querySelector("video"), bar=document.querySelector("input")
function show(i){bar.value=i;document.querySelector("output").value="Frame "+bar.value}
function seek(i){video.pause();show(i);video.currentTime=(Number(bar.value)+.1)/60}
function toggle(){if(video.paused)video.play();else video.pause()}
document.getElementById("play").onclick=toggle
document.getElementById("back").onclick=()=>seek(Number(bar.value)-1)
document.getElementById("next").onclick=()=>seek(Number(bar.value)+1)
video.onended=()=>show(bar.max)
bar.oninput=()=>seek(bar.value)
document.querySelector("select").onchange=e=>video.playbackRate=Number(e.target.value)
document.onkeydown=e=>{if(["ArrowLeft","ArrowRight"," "].includes(e.key)){
e.preventDefault();if(e.key===" ")toggle();else seek(Number(bar.value)+(e.key==="ArrowLeft"?-1:1))}}
function tick(){if(!video.paused)show(Math.floor(video.currentTime*60));requestAnimationFrame(tick)}
show(0);tick()
</script>"""
    (args.output/'index.html').write_text(page.replace('LAST', str(max(lengths)-1)).replace('LABELS', columns))


if __name__ == '__main__':
    main()
