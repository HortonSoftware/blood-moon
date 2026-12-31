#!/usr/bin/env python3
"""Reads the decoded test card that run.ps1 kept: card.py 444 card-444.yuv, or card.py 420 card-420.yuv.
Turns it back to RGB as BT.709, limited range, and compares each field and each one-pixel line with what was drawn."""
import sys

W, H = 1024, 896
kind, data = sys.argv[1], open(sys.argv[2], "rb").read()
half = kind != "444"
cw, ch = (W // 2, H // 2) if half else (W, H)
Y, U, V = data[: W * H], data[W * H : W * H + cw * ch], data[W * H + cw * ch :]
assert len(V) == cw * ch, "unexpected size"


def rgb(x, y):
    c = (y // 2 * cw + x // 2) if half else (y * cw + x)
    l, u, v = (Y[y * W + x] - 16) * 255 / 219, (U[c] - 128) * 255 / 224, (V[c] - 128) * 255 / 224
    return tuple(max(0, min(255, round(n))) for n in (l + 1.5748 * v, l - 0.1873 * u - 0.4681 * v, l + 1.8556 * u))


names = ["red", "green", "blue", "white", "black", "grey", "yellow", "magenta"]
want = [(255, 0, 0), (0, 255, 0), (0, 0, 255), (255,) * 3, (0,) * 3, (128,) * 3, (255, 255, 0), (255, 0, 255)]
print("fields:")
for i, n in enumerate(names):
    x = i * 128 + 64
    print(f"  {n:8} drawn {want[i]} got {rgb(x, 64)}  Y {Y[64 * W + x]}")
print("one-pixel lines, the worst difference in any channel over the whole band, and the average pixel of the lines:")
for band in range(6):
    ground = ["black", "white", "grey"][band % 3]
    worst, sums = [0, 0, 0], [[0, 0, 0, 0] for _ in range(3)]
    beside = 0
    for y in range(128 + band * 128 + 2, 256 + band * 128 - 2):
        for x in range(2, W - 2):
            along = x if band < 3 else y - 128
            got = rgb(x, y)
            if along % 8 == 3:
                k = along // 8 % 3
                worst[k] = max(worst[k], max(abs(a - b) for a, b in zip(got, want[k])))
                for j in range(3):
                    sums[k][j] += got[j]
                sums[k][3] += 1
            else:
                g = want[[4, 3, 5][band % 3]]
                beside = max(beside, max(abs(a - b) for a, b in zip(got, g)))
    way = "upright" if band < 3 else "level"
    print(f"  {way:7} on {ground:5}: " + ", ".join(f"{names[k]} {tuple(round(s / sums[k][3]) for s in sums[k][:3])} worst {worst[k]}" for k in range(3)) + f"; ground worst {beside}")
