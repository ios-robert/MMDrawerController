#!/usr/bin/env python3
"""Compare two folders of KitchenSink screenshots, one PNG per scenario.

A pixel is different when one of its channels differs by more than --channel-threshold.
A scenario passes when the ratio of different pixels is at most --max-diff-ratio.
Images with different sizes, or a scenario missing in one folder, fail.

Usage: compare_screenshots.py <dir_a> <dir_b> [--channel-threshold N] [--max-diff-ratio R]
Exit code 1 when a scenario fails. Requires Pillow.
"""
import argparse
import sys
from pathlib import Path

from PIL import Image, ImageChops

DEFAULT_CHANNEL_THRESHOLD = 8
DEFAULT_MAX_DIFF_RATIO = 0.005
IMAGE_SUFFIX = ".png"
COMPARE_MODE = "RGB"


def diff_ratio(path_a: Path, path_b: Path, channel_threshold: int):
    """Returns the ratio of different pixels, or None when the sizes differ."""
    with Image.open(path_a) as image_a, Image.open(path_b) as image_b:
        if image_a.size != image_b.size:
            return None
        difference = ImageChops.difference(image_a.convert(COMPARE_MODE), image_b.convert(COMPARE_MODE))
        channel_masks = [band.point(lambda value: 255 if value > channel_threshold else 0) for band in difference.split()]
        mask = channel_masks[0]
        for channel_mask in channel_masks[1:]:
            mask = ImageChops.lighter(mask, channel_mask)
        width, height = mask.size
        different = mask.histogram()[255]
        return different / float(width * height)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("dir_a", type=Path)
    parser.add_argument("dir_b", type=Path)
    parser.add_argument("--channel-threshold", type=int, default=DEFAULT_CHANNEL_THRESHOLD)
    parser.add_argument("--max-diff-ratio", type=float, default=DEFAULT_MAX_DIFF_RATIO)
    args = parser.parse_args()

    names_a = {path.stem for path in args.dir_a.glob(f"*{IMAGE_SUFFIX}")}
    names_b = {path.stem for path in args.dir_b.glob(f"*{IMAGE_SUFFIX}")}
    failures = 0
    print(f"{'scenario':<28} | {'diff ratio':>10} | result")
    for name in sorted(names_a | names_b):
        if name not in names_a or name not in names_b:
            print(f"{name:<28} | {'missing':>10} | FAIL")
            failures += 1
            continue
        ratio = diff_ratio(args.dir_a / f"{name}{IMAGE_SUFFIX}", args.dir_b / f"{name}{IMAGE_SUFFIX}", args.channel_threshold)
        if ratio is None:
            print(f"{name:<28} | {'size':>10} | FAIL")
            failures += 1
            continue
        passed = ratio <= args.max_diff_ratio
        failures += 0 if passed else 1
        print(f"{name:<28} | {ratio:>10.5f} | {'PASS' if passed else 'FAIL'}")
    total = len(names_a | names_b)
    print(f"{total - failures}/{total} PASS")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
