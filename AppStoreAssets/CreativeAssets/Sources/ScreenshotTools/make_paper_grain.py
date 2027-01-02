#!/usr/bin/env python3
"""
Generates a seamless 1024x1024 monochrome archival cotton-paper grain overlay PNG
(neutral mid-gray centered alpha texture) for CoreGraphics tiling before vector
typography and native app captures are drawn.
"""
import sys
import numpy as np
from PIL import Image


def make_seamless_cotton_grain(out_path: str, size: int = 1024, seed: int = 2027):
    rng = np.random.default_rng(seed)
    white1 = rng.standard_normal((size, size)).astype(np.float32)
    white2 = rng.standard_normal((size, size)).astype(np.float32)

    fy = np.fft.fftfreq(size)[:, None]
    fx = np.fft.fftfreq(size)[None, :]
    f2 = fx * fx + fy * fy

    lp_fine = np.exp(-2.0 * (np.pi ** 2) * (0.55 ** 2) * f2)
    fine = np.fft.ifft2(np.fft.fft2(white1) * lp_fine).real
    fine /= (fine.std() + 1e-8)

    lp_soft = np.exp(-2.0 * (np.pi ** 2) * (2.1 ** 2) * f2) * (
        1.0 - np.exp(-2.0 * (np.pi ** 2) * (14.0 ** 2) * f2)
    )
    soft = np.fft.ifft2(np.fft.fft2(white2) * lp_soft).real
    soft /= (soft.std() + 1e-8)

    grain = 0.72 * fine + 0.28 * soft
    grain /= (grain.std() + 1e-8)

    delta = np.clip(grain * 1.95, -6.5, 6.5)
    lum = np.where(delta >= 0, 255, 0).astype(np.uint8)
    alpha = np.clip(np.rint(np.abs(delta) * 2.15), 0, 18).astype(np.uint8)

    rgba = np.stack([lum, lum, lum, alpha], axis=-1)
    Image.fromarray(rgba, mode="RGBA").save(out_path, format="PNG")
    print(f"Saved seamless cotton paper grain tile: {out_path} (mean alpha={alpha.mean():.2f}/255)")


if __name__ == "__main__":
    dest = sys.argv[1] if len(sys.argv) > 1 else "/tmp/scphub-grain-1024.png"
    make_seamless_cotton_grain(dest)
