"""Post-process Blender Diffuse + Normal frames: crisp dark rim outline on Diffuse, clean flat normal background, and spritesheet packing."""
import os
import sys
import numpy as np
from PIL import Image, ImageFilter


def add_subtle_outline(img: Image.Image, outline_px: int = 2, outline_rgb=(12, 9, 16), alpha_boost=0.92) -> Image.Image:
    """Adds a crisp, subtle dark silhouette outline around opaque pixels so 3D sprites pop cleanly on dark dungeon stone."""
    arr = np.asarray(img.convert("RGBA"), dtype=np.float32) / 255.0
    a = arr[..., 3]
    # Dilate alpha via MaxFilter
    a_u8 = (np.clip(a, 0.0, 1.0) * 255).astype(np.uint8)
    k = max(3, outline_px * 2 + 1)
    dilated = np.asarray(Image.fromarray(a_u8, mode="L").filter(ImageFilter.MaxFilter(k)), dtype=np.float32) / 255.0
    # Soften outline outer edge slightly
    dilated = np.asarray(Image.fromarray((dilated * 255).astype(np.uint8), mode="L").filter(ImageFilter.GaussianBlur(0.6)), dtype=np.float32) / 255.0

    out_a = np.maximum(a, dilated * alpha_boost)
    out_rgb = np.zeros_like(arr[..., :3])
    for c in range(3):
        bg_c = outline_rgb[c] / 255.0
        # Composite original foreground over dark outline rim
        out_rgb[..., c] = arr[..., c] * a + bg_c * (1.0 - a)

    res = np.zeros_like(arr)
    res[..., :3] = np.clip(out_rgb, 0.0, 1.0)
    res[..., 3] = np.clip(out_a, 0.0, 1.0)
    return Image.fromarray((res * 255).astype(np.uint8), mode="RGBA")


def clean_normal_frame(norm_img: Image.Image, diff_img: Image.Image) -> Image.Image:
    """Keeps exact rendered normals inside sprite alpha and fills transparent pixels with neutral (128,128,255,0)."""
    narr = np.asarray(norm_img.convert("RGBA"), dtype=np.uint8).copy()
    darr = np.asarray(diff_img.convert("RGBA"), dtype=np.uint8)
    mask = darr[..., 3] < 8
    narr[mask, 0] = 128
    narr[mask, 1] = 128
    narr[mask, 2] = 255
    narr[mask, 3] = 0
    return Image.fromarray(narr, mode="RGBA")


def pack_spritesheet(frame_pairs, frame_size, out_sheet_diff, out_sheet_norm,
                     out_single_diff=None, out_single_norm=None, outline_px=2):
    """Stitches [(diff_path, norm_path), ...] into horizontal spritesheets and optional frame-0 single icons."""
    n = len(frame_pairs)
    sheet_d = Image.new("RGBA", (frame_size * n, frame_size), (0, 0, 0, 0))
    sheet_n = Image.new("RGBA", (frame_size * n, frame_size), (128, 128, 255, 0))

    for i, (dp, np_path) in enumerate(frame_pairs):
        im_d = Image.open(dp).convert("RGBA")
        im_n = Image.open(np_path).convert("RGBA")
        if im_d.size != (frame_size, frame_size):
            im_d = im_d.resize((frame_size, frame_size), Image.LANCZOS)
        if im_n.size != (frame_size, frame_size):
            im_n = im_n.resize((frame_size, frame_size), Image.BILINEAR)
        if outline_px > 0:
            im_d = add_subtle_outline(im_d, outline_px=outline_px)
        im_n = clean_normal_frame(im_n, im_d)

        sheet_d.paste(im_d, (i * frame_size, 0))
        sheet_n.paste(im_n, (i * frame_size, 0))

        if i == 0 and out_single_diff:
            im_d.save(out_single_diff, optimize=True)
        if i == 0 and out_single_norm:
            im_n.save(out_single_norm, optimize=True)

    sheet_d.save(out_sheet_diff, optimize=True)
    sheet_n.save(out_sheet_norm, optimize=True)
    print(f"Packed {n} frames ({frame_size}x{frame_size}) -> {os.path.basename(out_sheet_diff)} + normal")


def process_single(diff_path, norm_path, size, out_diff, out_norm, outline_px=2):
    im_d = Image.open(diff_path).convert("RGBA")
    im_n = Image.open(norm_path).convert("RGBA")
    if im_d.size != (size, size):
        im_d = im_d.resize((size, size), Image.LANCZOS)
    if im_n.size != (size, size):
        im_n = im_n.resize((size, size), Image.BILINEAR)
    if outline_px > 0:
        im_d = add_subtle_outline(im_d, outline_px=outline_px)
    im_n = clean_normal_frame(im_n, im_d)
    im_d.save(out_diff, optimize=True)
    im_n.save(out_norm, optimize=True)
    print(f"Saved single ({size}x{size}) -> {os.path.basename(out_diff)} + normal")
