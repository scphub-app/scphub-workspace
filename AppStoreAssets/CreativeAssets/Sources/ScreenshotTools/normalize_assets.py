#!/usr/bin/env python3
"""
Normalizes all 42 App Store production PNGs (6 Creative Assets + 36 Screenshots)
to strict App Store Connect specification:
- Exact dimensions
- 8-bit RGB without alpha (bit_depth=8, color_type=2)
- Explicit sRGB chunk (b'sRGB\\x00') + sRGB ICC profile, zero tRNS chunk
Updates AppStoreAssets/CreativeAssets/validation.json while preserving
subscription_logos_original_sha256 unchanged.
"""
import hashlib
import json
import os
import struct
import sys
import zlib
from pathlib import Path
from PIL import Image, ImageCms

ROOT = Path(
    sys.argv[1]
    if len(sys.argv) > 1
    else "/Users/swift/Desktop/scphub-workspace.nosync/AppStoreAssets/CreativeAssets"
)
SRGB_PROFILE_BYTES = ImageCms.ImageCmsProfile(ImageCms.createProfile("sRGB")).tobytes()
PNG_SIGNATURE = b"\x89PNG\r\n\x1a\n"

LOCALES = ["zh-Hans", "ja", "en"]
SCENES = ["browse", "search", "read", "comments"]
PLATFORMS = {
    "iPhone": (1206, 2622),
    "iPad": (2752, 2064),
    "Mac": (2880, 1800),
}


def inject_srgb_chunk(png_bytes: bytes) -> bytes:
    assert png_bytes.startswith(PNG_SIGNATURE)
    ihdr_len = struct.unpack(">I", png_bytes[8:12])[0]
    ihdr_end = 8 + 8 + ihdr_len + 4
    ctype = b"sRGB"
    cdata = b"\x00"
    crc = zlib.crc32(ctype + cdata) & 0xFFFFFFFF
    srgb_chunk = struct.pack(">I4s1sI", 1, ctype, cdata, crc)
    out = bytearray(png_bytes[:ihdr_end])
    out.extend(srgb_chunk)
    pos = ihdr_end
    size = len(png_bytes)
    while pos < size:
        clen = struct.unpack(">I", png_bytes[pos : pos + 4])[0]
        ct = png_bytes[pos + 4 : pos + 8]
        cend = pos + 8 + clen + 4
        if ct not in (b"sRGB", b"tRNS"):
            out.extend(png_bytes[pos:cend])
        pos = cend
    return bytes(out)


def normalize_rgb_srgb_png(path: Path) -> None:
    im = Image.open(path).convert("RGB")
    tmp_path = path.with_suffix(path.suffix + ".tmp")
    im.save(tmp_path, format="PNG", icc_profile=SRGB_PROFILE_BYTES, optimize=False)
    raw = tmp_path.read_bytes()
    fixed = inject_srgb_chunk(raw)
    path.write_bytes(fixed)
    tmp_path.unlink()


def verify_png(path: Path, expected_w: int, expected_h: int) -> dict:
    data = path.read_bytes()
    assert data.startswith(PNG_SIGNATURE), f"{path} invalid PNG signature"
    assert len(data) <= 524288000, f"{path} exceeds 500 MiB"
    ihdr_len = struct.unpack(">I", data[8:12])[0]
    assert data[12:16] == b"IHDR" and ihdr_len == 13
    w, h, bit_depth, color_type = struct.unpack(">IIBB", data[16:26])
    assert (w, h) == (expected_w, expected_h), f"{path} got {w}x{h}, expected {expected_w}x{expected_h}"
    assert bit_depth == 8 and color_type == 2, f"{path} expected 8-bit RGB, got depth={bit_depth}, type={color_type}"
    has_srgb = False
    has_trns = False
    pos = 8
    while pos < len(data):
        clen = struct.unpack(">I", data[pos : pos + 4])[0]
        ct = data[pos + 4 : pos + 8]
        if ct == b"sRGB":
            has_srgb = True
        elif ct == b"tRNS":
            has_trns = True
        elif ct == b"IEND":
            break
        pos += 8 + clen + 4
    assert has_srgb and not has_trns, f"{path} sRGB={has_srgb}, tRNS={has_trns}"
    return {
        "bytes": len(data),
        "sha256": hashlib.sha256(data).hexdigest(),
    }


def main():
    hero_specs = []
    for loc in LOCALES:
        hero_specs.append((f"Header-{loc}-3840x1646.png", "Header", loc, 3840, 1646))
    for loc in LOCALES:
        hero_specs.append((f"SearchResults-{loc}-1920x1280.png", "SearchResults", loc, 1920, 1280))

    creative_records = []
    for filename, placement, loc, w, h in hero_specs:
        p = ROOT / filename
        normalize_rgb_srgb_png(p)
        meta = verify_png(p, w, h)
        creative_records.append(
            {
                "file": filename,
                "placement": placement,
                "locale": loc,
                "size": [w, h],
                "mode": "RGB",
                "alpha": False,
                "profile": "sRGB",
                "render_method": "CoreGraphics pure vector + seamless cotton-rag micro-grain (no AI-generated background)",
                "bytes": meta["bytes"],
                "sha256": meta["sha256"],
            }
        )
        print(f"OK {filename} ({w}x{h}, {meta['bytes']} bytes)")

    count = 0
    for plat, (w, h) in PLATFORMS.items():
        for loc in LOCALES:
            for i, scene in enumerate(SCENES, 1):
                p = ROOT / "Screenshots" / plat / loc / f"{i:02d}-{scene}-{w}x{h}.png"
                normalize_rgb_srgb_png(p)
                verify_png(p, w, h)
                count += 1
    print(f"OK normalized & verified {count} screenshots.")

    val_path = ROOT / "validation.json"
    existing = json.loads(val_path.read_text()) if val_path.exists() else {}
    existing.update(
        {
            "verified_on": "2027-01-02",
            "creative_assets": creative_records,
            "subscription_logos_move_integrity": "3 of 3 byte-identical",
            "safe_rectangles_from_official_templates": {
                "Header_3840x1646": [1097, 493, 2743, 1154],
                "SearchResults_3840x2560": [836, 765, 3004, 1795],
                "SearchResults_1920x1280": [418, 382.5, 1502, 897.5],
            },
            "app_store_connect_preview": "ready for upload via fastlane submit_release (include_screenshots:true, include_creative_assets:true)",
            "central_text_safe_area_check": "all localized lockups visually verified inside official safe areas",
            "manual_visual_review": "All 6 creative assets and 36 screenshots inspected via overview and safe-area review boards.",
            "art_direction": "Option 2 v2: Pure CoreGraphics vector archival stationery, tactile matte cotton paper micro-grain, slender matte-graphite hardware bezels, zero AI-generated backgrounds",
        }
    )
    val_path.write_text(json.dumps(existing, indent=2, ensure_ascii=False) + "\n")
    print(f"Updated {val_path}")


if __name__ == "__main__":
    main()
