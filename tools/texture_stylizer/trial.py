"""Process one texture into an isolated trial, without modifying its source."""
import argparse
import json
from pathlib import Path

from PIL import Image

if __package__:
    from .engine import CHANNELS, Profile
    from .workspace import create_trial
else:
    from engine import CHANNELS, Profile
    from workspace import create_trial


def main():
    defaults = Profile()
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("--channel", required=True, choices=CHANNELS)
    parser.add_argument("--output", type=Path, help="directory for a new isolated trial")
    parser.add_argument("--dry-run", action="store_true")
    parser.add_argument("--detail-reduction", type=float, default=defaults.detail_reduction,
                        help="albedo noise reduction strength, 0 disables (default: 0.15)")
    parser.add_argument("--color-simplification", type=float, default=defaults.color_simplification)
    parser.add_argument("--normal-strength", type=float, default=defaults.normal_strength)
    parser.add_argument("--roughness-simplification", type=float, default=defaults.roughness_simplification)
    parser.add_argument("--resolution", type=int, default=defaults.default_resolution)
    parser.add_argument("--flip-normal-y", action="store_true")
    args = parser.parse_args()
    if not args.dry_run and args.output is None:
        parser.error("--output is required unless --dry-run is set")
    try:
        profile = Profile(args.detail_reduction, args.color_simplification, args.normal_strength,
                          args.roughness_simplification, args.resolution)
        result = create_trial(args.source, args.output, args.channel, profile, args.flip_normal_y, dry_run=args.dry_run)
        print(json.dumps(result, indent=2) if args.dry_run else result)
    except (OSError, ValueError, Image.DecompressionBombError) as exc:
        parser.exit(1, f"Error: {exc}\n")
    except KeyboardInterrupt:
        parser.exit(130, "Cancelled.\n")


if __name__ == "__main__":
    main()
