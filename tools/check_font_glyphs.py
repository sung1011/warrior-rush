#!/usr/bin/env python3
"""Verify that every printable glyph used in GDScript/scene strings exists in assets/fonts/ui_font.otf.

Zero external dependencies (pure Python stdlib OTF/TTF cmap format 4 & 12 parser).
"""

import glob
import struct
import sys
from pathlib import Path


def read_font_cmap(font_path: Path) -> set[int]:
    data = font_path.read_bytes()
    if len(data) < 12:
        raise ValueError(f"Invalid font file: {font_path}")
    num_tables = struct.unpack_from(">H", data, 4)[0]
    cmap_offset = None
    for i in range(num_tables):
        rec_off = 12 + i * 16
        tag = data[rec_off : rec_off + 4]
        if tag == b"cmap":
            cmap_offset = struct.unpack_from(">I", data, rec_off + 8)[0]
            break
    if cmap_offset is None:
        raise ValueError(f"No cmap table found in {font_path}")

    num_subtables = struct.unpack_from(">H", data, cmap_offset + 2)[0]
    codepoints: set[int] = set()
    for i in range(num_subtables):
        sub_rec = cmap_offset + 4 + i * 8
        platform_id, encoding_id, rel_off = struct.unpack_from(">HHI", data, sub_rec)
        if not ((platform_id == 3 and encoding_id in (1, 10)) or platform_id == 0):
            continue
        sub_off = cmap_offset + rel_off
        fmt = struct.unpack_from(">H", data, sub_off)[0]
        if fmt == 4:
            seg_count_x2 = struct.unpack_from(">H", data, sub_off + 6)[0]
            seg_count = seg_count_x2 // 2
            end_codes_off = sub_off + 14
            start_codes_off = end_codes_off + seg_count_x2 + 2
            id_delta_off = start_codes_off + seg_count_x2
            id_range_off = id_delta_off + seg_count_x2
            for s in range(seg_count):
                end_code = struct.unpack_from(">H", data, end_codes_off + s * 2)[0]
                start_code = struct.unpack_from(">H", data, start_codes_off + s * 2)[0]
                if start_code == 0xFFFF and end_code == 0xFFFF:
                    continue
                id_delta = struct.unpack_from(">h", data, id_delta_off + s * 2)[0]
                ro_pos = id_range_off + s * 2
                ro_val = struct.unpack_from(">H", data, ro_pos)[0]
                for cp in range(start_code, end_code + 1):
                    if ro_val == 0:
                        gid = (cp + id_delta) & 0xFFFF
                    else:
                        gid_pos = ro_pos + ro_val + (cp - start_code) * 2
                        gid = struct.unpack_from(">H", data, gid_pos)[0]
                        if gid != 0:
                            gid = (gid + id_delta) & 0xFFFF
                    if gid != 0:
                        codepoints.add(cp)
        elif fmt == 12:
            num_groups = struct.unpack_from(">I", data, sub_off + 12)[0]
            grp_off = sub_off + 16
            for g in range(num_groups):
                start_cp, end_cp, start_gid = struct.unpack_from(">III", data, grp_off + g * 12)
                for cp in range(start_cp, end_cp + 1):
                    if start_gid + (cp - start_cp) != 0:
                        codepoints.add(cp)
    return codepoints


def collect_used_codepoints(root: Path) -> dict[int, list[str]]:
    used: dict[int, list[str]] = {}
    for pattern in ("scripts/*.gd", "scenes/*.tscn"):
        for path_str in sorted(glob.glob(str(root / pattern))):
            path = Path(path_str)
            rel = str(path.relative_to(root))
            for line_no, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
                in_str = None
                esc = False
                for ch in line:
                    if in_str:
                        if esc:
                            esc = False
                            continue
                        if ch == "\\":
                            esc = True
                            continue
                        if ch == in_str:
                            in_str = None
                        elif ord(ch) >= 0x20:
                            used.setdefault(ord(ch), [])
                            if len(used[ord(ch)]) < 3:
                                used[ord(ch)].append(f"{rel}:{line_no}")
                    else:
                        if ch == "#" and path.suffix == ".gd":
                            break
                        if ch in ('"', "'"):
                            in_str = ch
    return used


def main() -> int:
    root = Path(__file__).resolve().parent.parent
    font_path = root / "assets/fonts/ui_font.otf"
    cmap = read_font_cmap(font_path)
    used = collect_used_codepoints(root)
    missing = sorted(cp for cp in used if cp not in cmap)
    print(f"[font-check] {font_path.relative_to(root)}: {len(cmap)} glyphs, {len(used)} unique string chars scanned")
    if missing:
        print(f"[font-check] ERROR: {len(missing)} character(s) missing from ui_font.otf:", file=sys.stderr)
        for cp in missing:
            locs = ", ".join(used[cp])
            print(f"  '{chr(cp)}' (U+{cp:04X}) -> {locs}", file=sys.stderr)
        return 1
    print("[font-check] OK: 0 missing glyphs.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
