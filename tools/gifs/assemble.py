#!/usr/bin/env python3
"""Assemble the frames that record.el captured into a captioned GIF.

Usage:
    python3 tools/gifs/assemble.py FRAMES_DIR OUT.gif [--width 1000] [--colors 160]

FRAMES_DIR holds frame-NNNN.png files and frames.tsv, which has one line per
frame: the file name, the time to show it in milliseconds, and the caption.
Each frame is scaled to the given width, which also halves a Retina
screenshot, and gets a caption bar underneath.  Needs Pillow.
"""
import argparse
import os
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFont

COMMENT = (b"writing-habit figures by Blaine H. M. Mooers, licensed under "
           b"CC BY 4.0. https://github.com/MooersLab/writing-habit-el")
BAR_BG, BAR_FG = (38, 50, 72), (255, 255, 255)
FONTS = [
    "/System/Library/Fonts/Supplemental/Arial Bold.ttf",
    "/Library/Fonts/Arial Bold.ttf",
    "/System/Library/Fonts/Helvetica.ttc",
    "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
]


def caption_font(size):
    """Return a bold font of SIZE for the caption bar."""
    for path in FONTS:
        if os.path.exists(path):
            try:
                return ImageFont.truetype(path, size)
            except OSError:
                continue
    try:
        return ImageFont.load_default(size)
    except TypeError:  # Pillow older than 10.1
        return ImageFont.load_default()


def read_manifest(frames_dir):
    """Return (path, milliseconds, caption) for each line of frames.tsv."""
    rows = []
    with open(os.path.join(frames_dir, "frames.tsv"), encoding="utf-8") as fh:
        for line in fh:
            parts = line.rstrip("\n").split("\t")
            if len(parts) >= 2:
                caption = parts[2] if len(parts) > 2 else ""
                rows.append((os.path.join(frames_dir, parts[0]), int(parts[1]), caption))
    return rows


def compose(path, caption, width, font, bar):
    """Return the frame at PATH scaled to WIDTH with CAPTION underneath."""
    shot = Image.open(path).convert("RGB")
    if shot.width != width:
        height = round(shot.height * width / shot.width)
        shot = shot.resize((width, height), Image.LANCZOS)
    out = Image.new("RGB", (width, shot.height + bar), BAR_BG)
    out.paste(shot, (0, 0))
    if caption:
        draw = ImageDraw.Draw(out)
        size = font
        # Shrink a caption that is wider than the frame.
        while draw.textlength(caption, font=size) > width - 20 and getattr(size, "size", 0) > 9:
            size = caption_font(size.size - 1)
        draw.text((10, shot.height + (bar - getattr(size, "size", 12)) // 2 - 1),
                  caption, font=size, fill=BAR_FG)
    return out


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("frames_dir")
    parser.add_argument("out")
    parser.add_argument("--width", type=int, default=1000)
    parser.add_argument("--colors", type=int, default=160)
    args = parser.parse_args()

    rows = read_manifest(args.frames_dir)
    if not rows:
        sys.exit(f"No frames listed in {args.frames_dir}/frames.tsv")
    width = min(args.width, Image.open(rows[0][0]).width)
    bar = max(24, width // 32)
    font = caption_font(max(11, width // 62))

    frames, durations = [], []
    for path, ms, caption in rows:
        frame = compose(path, caption, width, font, bar)
        if frames and frame.size == frames[-1].size and \
                ImageChops.difference(frame, frames[-1]).getbbox() is None:
            durations[-1] += ms          # merge a frame equal to the last one
        else:
            frames.append(frame)
            durations.append(ms)

    # One palette for the whole GIF, taken from a sample of the frames.
    sample = frames[::max(1, len(frames) // 12)]
    mosaic = Image.new("RGB", (width, sum(f.height for f in sample)))
    y = 0
    for f in sample:
        mosaic.paste(f, (0, y))
        y += f.height
    palette = mosaic.quantize(colors=args.colors, method=Image.MEDIANCUT, dither=Image.NONE)
    quantized = [f.quantize(palette=palette, dither=Image.NONE) for f in frames]
    quantized[0].save(args.out, save_all=True, append_images=quantized[1:],
                      duration=durations, loop=0, disposal=1, comment=COMMENT)
    print(f"{args.out}: {len(quantized)} frames, {sum(durations) / 1000:.1f} s, "
          f"{os.path.getsize(args.out) // 1024} KB")


if __name__ == "__main__":
    main()
