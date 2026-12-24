"""Assemble matched benchmark --video captures with FFmpeg on Linux."""
import argparse
from pathlib import Path
import subprocess


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    parser.add_argument("route", choices=("walk", "drive", "flight"))
    parser.add_argument("out", type=Path)
    parser.add_argument("--balanced-directory", type=Path)
    args = parser.parse_args()
    source = args.directory
    labels = {"walk": "Station 07", "drive": "Meadow traverse", "flight": "Climb and descent"}
    command = ["ffmpeg", "-n", "-loglevel", "error"]
    filters = []
    for i, tier in enumerate(("reference", "balanced", "off")):
        folder = (args.balanced_directory or source) if tier == "balanced" else source
        pattern = f"{tier}_{args.route}_0_"
        if not all((folder / f"{pattern}{j:03}.jpg").exists() for j in range(0, 240, 3)):
            parser.error(f"Missing frames for {pattern} in {folder}")
        command.extend(["-framerate", "20", "-pattern_type", "glob", "-i", str(folder / f"{pattern}???.jpg")])
        title = ("Ultra", "Balanced", "Off")[i]
        filters.append(f"[{i}:v]scale=704:396:flags=lanczos,pad=704:444:0:48:color=0x131716,"
                       f"drawtext=text='{labels[args.route]}   /   {title}':x=18:y=13:fontsize=20:"
                       f"fontcolor=0xe2e8df[v{i}]")
    filters.append("[v0][v1][v2]hstack=inputs=3[out]")
    subprocess.run(command + ["-filter_complex", ";".join(filters), "-map", "[out]", "-an",
                              "-vcodec", "libx264", "-threads", "4", "-pix_fmt", "yuv420p",
                              "-crf", "20", "-movflags", "+faststart", str(args.out)], check=True)


if __name__ == "__main__":
    main()
