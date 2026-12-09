#!/usr/bin/env python3
"""Build a seamless looping version of milli-splashes' lights.lua animation."""

from __future__ import annotations

import math
from pathlib import Path
import re
import sys

BRAILLE_BASE = 0x2800
COLS = 50
ROWS = 25
GRID_W = COLS * 2
GRID_H = ROWS * 4
EXPECTED_FRAMES = 501
BRIDGE_COUNT = 16
TAIL_KEEP_END = 495
HEAD_KEEP_START = 14
OPENING_INDEX = 3

# Subpixel dot positions inside each 2x4 Braille cell: (mask, dx, dy).
BIT_POS = (
    (0x01, 0, 0),
    (0x02, 0, 1),
    (0x04, 0, 2),
    (0x40, 0, 3),
    (0x08, 1, 0),
    (0x10, 1, 1),
    (0x20, 1, 2),
    (0x80, 1, 3),
)

BLOCK_RE = re.compile(
    r"M\.(frames|colors)\[(\d+)\] = \(function\(\) return \{(.*?)\n\} end\)\(\)",
    re.S,
)
SPAN_RE = re.compile(r'\{(\d+),(\d+),"(#[0-9a-fA-F]{6})","[^"]*"\}')
ROW_STR_RE = re.compile(r'"([^"]*)"')
DELAYS_RE = re.compile(r"delays = \{([^}]*)\}")


def parse_lua(source: Path) -> tuple[list[str], list[str], list[int]]:
    """Return ordered raw M.frames blocks, M.colors blocks, and delays."""
    text = source.read_text(encoding="utf-8")
    delays_m = DELAYS_RE.search(text)
    if not delays_m:
        raise ValueError(f"Missing delays table in {source}")
    delays = [int(tok.strip()) for tok in delays_m.group(1).split(",") if tok.strip()]

    frames: dict[int, str] = {}
    colors: dict[int, str] = {}
    for kind, idx_str, body in BLOCK_RE.findall(text):
        idx = int(idx_str) - 1
        if kind == "frames":
            frames[idx] = body
        else:
            colors[idx] = body

    if len(delays) != EXPECTED_FRAMES or len(frames) != EXPECTED_FRAMES or len(colors) != EXPECTED_FRAMES:
        raise ValueError(
            f"Expected {EXPECTED_FRAMES} frames in {source}, got "
            f"delays={len(delays)} frames={len(frames)} colors={len(colors)}"
        )
    if set(delays) != {20}:
        raise ValueError(f"Expected uniform 20ms delays in {source}, got {sorted(set(delays))}")

    frame_list = [frames[i] for i in range(EXPECTED_FRAMES)]
    color_list = [colors[i] for i in range(EXPECTED_FRAMES)]
    return frame_list, color_list, delays


def decode_grid(frame_blk: str, color_blk: str) -> list[list[float]]:
    """Decode one Lua frame+color block pair into a 100x100 luminance grid."""
    rows = ROW_STR_RE.findall(frame_blk)
    crows = [line.strip() for line in color_blk.splitlines() if line.strip().startswith("{")]
    if len(rows) != ROWS or len(crows) != ROWS:
        raise ValueError(f"Expected {ROWS} rows, got frames={len(rows)} colors={len(crows)}")

    buf = [[0.0] * GRID_W for _ in range(GRID_H)]
    for ry, (row, crow) in enumerate(zip(rows, crows)):
        if len(row) != COLS:
            raise ValueError(f"Expected {COLS} chars in row {ry}, got {len(row)}")
        encoded = row.encode("utf-8")
        cx = 0
        for start_s, end_s, hx in SPAN_RE.findall(crow):
            grey = int(hx[1:3], 16) / 255.0
            segment = encoded[int(start_s):int(end_s)].decode("utf-8")
            for ch in segment:
                bits = ord(ch) - BRAILLE_BASE
                for mask, dx, dy in BIT_POS:
                    if bits & mask:
                        buf[ry * 4 + dy][cx * 2 + dx] = grey
                cx += 1
        if cx != COLS:
            raise ValueError(f"Color spans covered {cx} chars on row {ry}, expected {COLS}")
    return buf


def mean_radius(buf: list[list[float]]) -> float:
    """Return the luminance-weighted mean distance from the center."""
    cx, cy = (GRID_W - 1) / 2.0, (GRID_H - 1) / 2.0
    tot = 0.0
    rsum = 0.0
    for y, row in enumerate(buf):
        dy = y - cy
        for x, val in enumerate(row):
            if val > 0.0:
                tot += val
                rsum += val * math.hypot(x - cx, dy)
    return rsum / max(tot, 1e-6)


def radial_scale_nn(buf: list[list[float]], scale: float) -> list[list[float]]:
    """Scale BUF radially around center with nearest-neighbor to keep 1px streaks crisp."""
    if abs(scale - 1.0) < 0.005:
        return [row[:] for row in buf]
    cx, cy = (GRID_W - 1) / 2.0, (GRID_H - 1) / 2.0
    inv = 1.0 / scale
    out = [[0.0] * GRID_W for _ in range(GRID_H)]
    for y in range(GRID_H):
        sy = int(round(cy + (y - cy) * inv))
        if 0 <= sy < GRID_H:
            srow = buf[sy]
            drow = out[y]
            for x in range(GRID_W):
                sx = int(round(cx + (x - cx) * inv))
                if 0 <= sx < GRID_W:
                    drow[x] = srow[sx]
    return out


def ign(x: int, y: int) -> float:
    """Interleaved gradient noise in [0, 1) for grid-free dot dissolve."""
    return (52.9829189 * ((0.06711056 * x + 0.00583715 * y) % 1.0)) % 1.0


def encode_lua_blocks(buf: list[list[float]]) -> tuple[str, str]:
    """Encode a 100x100 luminance grid into M.frames and M.colors block bodies."""
    frame_lines: list[str] = []
    color_lines: list[str] = []

    for ry in range(ROWS):
        chars: list[str] = []
        row_hex: list[str] = []
        for cx in range(COLS):
            mask_val = 0
            vals: list[float] = []
            for mask, dx, dy in BIT_POS:
                val = buf[ry * 4 + dy][cx * 2 + dx]
                if val > 0.0:
                    mask_val |= mask
                    vals.append(val)
            chars.append(chr(BRAILLE_BASE | mask_val))
            if vals:
                lum = 0.45 * max(vals) + 0.55 * (sum(vals) / len(vals))
                q = max(1, min(15, round(lum * 15)))
                row_hex.append("#" + f"{q:x}" * 6)
            else:
                row_hex.append("#000000")

        frame_lines.append(f'  "{"".join(chars)}",')

        spans: list[str] = []
        span_start = 0
        for cx in range(1, COLS + 1):
            if cx == COLS or row_hex[cx] != row_hex[span_start]:
                spans.append(f'{{{span_start * 3},{cx * 3},"{row_hex[span_start]}",""}}')
                span_start = cx
        color_lines.append(f'  {{{",".join(spans)}}},')

    return "\n" + "\n".join(frame_lines), "\n" + "\n".join(color_lines)


def build_bridge(raw_frames: list[str], raw_colors: list[str]) -> list[tuple[str, str]]:
    """Synthesize BRIDGE_COUNT radially-aligned IGN-dissolved bridge frames."""
    decoded = {
        idx: decode_grid(raw_frames[idx], raw_colors[idx])
        for idx in (*range(0, HEAD_KEEP_START + 1), *range(TAIL_KEEP_END, EXPECTED_FRAMES))
    }
    radii = {idx: mean_radius(buf) for idx, buf in decoded.items()}
    r_start = radii[TAIL_KEEP_END]
    r_end = radii[HEAD_KEEP_START]

    # Skip adjacent duplicates (1, 6, 12) and the abrupt 0->2 transition.
    head_seq = [2, 3, 4, 5, 7, 8, 9, 10, 11, 13]
    bridge: list[tuple[str, str]] = []

    for step in range(BRIDGE_COUNT):
        u = (step + 1) / (BRIDGE_COUNT + 1)
        w = u * u * (3.0 - 2.0 * u)
        r_target = r_start + u * (r_end - r_start)

        tail_idx = 496 + step if step <= 4 else 500
        a_buf = radial_scale_nn(decoded[tail_idx], r_target / radii[tail_idx])

        head_idx = head_seq[0] if step < 6 else head_seq[step - 6]
        b_buf = radial_scale_nn(decoded[head_idx], r_target / radii[head_idx])

        blended = [[0.0] * GRID_W for _ in range(GRID_H)]
        for y in range(GRID_H):
            arow, brow, out = a_buf[y], b_buf[y], blended[y]
            for x in range(GRID_W):
                va, vb = arow[x], brow[x]
                if va > 0.0 and vb > 0.0:
                    out[x] = (1.0 - w) * va + w * vb
                elif va > 0.0:
                    if ign(x, y) < (1.0 - w):
                        out[x] = va
                elif vb > 0.0:
                    if ign(x, y) >= (1.0 - w):
                        out[x] = vb

        bridge.append(encode_lua_blocks(blended))

    return bridge


def write_lua(target: Path, frames: list[tuple[str, str]]) -> None:
    """Emit OUT.lua in milli export format."""
    delays = ", ".join(["20"] * len(frames))
    parts = [
        "-- Code generated by _deus-splash-loop.py; DO NOT EDIT.\n",
        f"local M = {{ cols = {COLS}, rows = {ROWS}, delays = {{ {delays} }} }}\n\n",
        "M.frames = {}\n",
    ]
    for i, (f_blk, _) in enumerate(frames, start=1):
        parts.append(f"M.frames[{i}] = (function() return {{{f_blk}\n}} end)()\n")
    parts.append("\nM.colors = {}\n")
    for i, (_, c_blk) in enumerate(frames, start=1):
        parts.append(f"M.colors[{i}] = (function() return {{{c_blk}\n}} end)()\n")
    parts.append("\nreturn M\n")
    target.write_text("".join(parts), encoding="utf-8")


def main(argv: list[str]) -> int:
    if len(argv) != 3:
        sys.stderr.write("Usage: _deus-splash-loop.py IN.lua OUT.lua\n")
        return 2
    source, target = Path(argv[1]), Path(argv[2])
    raw_frames, raw_colors, _ = parse_lua(source)
    bridge = build_bridge(raw_frames, raw_colors)
    kept = [
        (raw_frames[i], raw_colors[i])
        for i in range(HEAD_KEEP_START, TAIL_KEEP_END + 1)
        if i != 494
    ]
    # Rotate cycle so dashboard opens on the portal-opening phase while wrapping seamlessly.
    ordered = bridge[OPENING_INDEX:] + kept + bridge[:OPENING_INDEX]
    write_lua(target, ordered)
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
