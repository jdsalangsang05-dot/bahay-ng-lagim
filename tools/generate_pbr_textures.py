"""
Generates tileable 512x512 PBR texture sets (Albedo, Normal, Roughness)
authentic to a Philippine Bahay na Bato ancestral house.
Run using Blender's bundled Python:
    blender --background --python tools/generate_pbr_textures.py
"""
import os
import math
import numpy as np
import bpy

OUT_DIR = r"C:\Users\Administrator\bahay-ng-lagim\game\assets\textures\pbr"
os.makedirs(OUT_DIR, exist_ok=True)
SIZE = 512


def save_png(filepath: str, rgb_01: np.ndarray) -> None:
    """Save HxWx3 float32 [0..1] array as PNG using Blender's built-in image writer."""
    h, w, _ = rgb_01.shape
    rgba = np.ones((h, w, 4), dtype=np.float32)
    rgba[:, :, :3] = np.clip(rgb_01, 0.0, 1.0)
    # Flip vertically for Blender image coordinate origin (bottom-left)
    flat = np.flipud(rgba).ravel()
    img = bpy.data.images.new(os.path.basename(filepath), width=w, height=h, alpha=False)
    img.pixels.foreach_set(flat)
    img.filepath_raw = filepath
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)


def tileable_fbm(size: int, base_freq: int, octaves: int = 4, seed: int = 0) -> np.ndarray:
    """Fast tileable value-noise FBM using periodic bilinear interpolation."""
    rng = np.random.default_rng(seed)
    acc = np.zeros((size, size), dtype=np.float32)
    amp = 0.5
    norm = 0.0
    for o in range(octaves):
        freq = base_freq * (2 ** o)
        grid = rng.random((freq, freq), dtype=np.float32)
        y = np.linspace(0, freq, size, endpoint=False)
        x = np.linspace(0, freq, size, endpoint=False)
        yi = np.floor(y).astype(np.int32)
        xi = np.floor(x).astype(np.int32)
        yf = (y - yi).reshape(-1, 1)
        xf = (x - xi).reshape(1, -1)
        # Smoothstep
        yf = yf * yf * (3.0 - 2.0 * yf)
        xf = xf * xf * (3.0 - 2.0 * xf)

        y0 = yi % freq
        y1 = (yi + 1) % freq
        x0 = xi % freq
        x1 = (xi + 1) % freq

        v00 = grid[np.ix_(y0, x0)]
        v10 = grid[np.ix_(y0, x1)]
        v01 = grid[np.ix_(y1, x0)]
        v11 = grid[np.ix_(y1, x1)]

        top = v00 * (1.0 - xf) + v10 * xf
        bot = v01 * (1.0 - xf) + v11 * xf
        acc += (top * (1.0 - yf) + bot * yf) * amp
        norm += amp
        amp *= 0.5
    return acc / max(norm, 1e-6)


def height_to_normal(height: np.ndarray, strength: float = 4.0) -> np.ndarray:
    """Convert tileable heightmap [0..1] to OpenGL tangent-space normal map RGB [0..1]."""
    dx = (np.roll(height, -1, axis=1) - np.roll(height, 1, axis=1)) * 0.5 * strength
    dy = (np.roll(height, -1, axis=0) - np.roll(height, 1, axis=0)) * 0.5 * strength
    nz = np.ones_like(height)
    length = np.sqrt(dx * dx + dy * dy + nz * nz) + 1e-6
    nx = -dx / length
    ny = -dy / length
    nz = nz / length
    normal = np.stack([nx * 0.5 + 0.5, ny * 0.5 + 0.5, nz * 0.5 + 0.5], axis=-1)
    return np.clip(normal, 0.0, 1.0)


def save_pbr_set(name: str, albedo: np.ndarray, height: np.ndarray, roughness: np.ndarray, normal_strength: float = 4.0) -> None:
    save_png(os.path.join(OUT_DIR, f"{name}_albedo.png"), albedo)
    save_png(os.path.join(OUT_DIR, f"{name}_normal.png"), height_to_normal(height, normal_strength))
    rough_rgb = np.stack([roughness, roughness, roughness], axis=-1)
    save_png(os.path.join(OUT_DIR, f"{name}_roughness.png"), rough_rgb)
    print(f"[PBR] Generated {name}")


def gen_narra_planks() -> None:
    y, x = np.mgrid[0:SIZE, 0:SIZE].astype(np.float32) / SIZE
    plank_rows = 6
    plank_idx = np.floor(y * plank_rows).astype(np.int32)
    # Horizontal seams + staggered vertical joints
    seam_y = np.abs((y * plank_rows) % 1.0 - 0.5)
    seam_mask = (seam_y > 0.475).astype(np.float32)
    stagger = ((plank_idx % 2) * 0.5 + (plank_idx * 0.23)) % 1.0
    vx = (x + stagger) % 1.0
    vseam = ((vx < 0.012) | (vx > 0.988)).astype(np.float32)
    grooves = np.clip(seam_mask + vseam, 0.0, 1.0)

    # Wood grain stretched horizontally
    n1 = tileable_fbm(SIZE, 6, 4, seed=11)
    grain = np.sin((y * 42.0 + n1 * 3.8) * math.pi * 2.0) * 0.5 + 0.5
    fine = tileable_fbm(SIZE, 16, 3, seed=12)
    plank_tint = ((plank_idx * 37) % 7) / 7.0 * 0.12 - 0.06

    base = np.zeros((SIZE, SIZE, 3), dtype=np.float32)
    tone = np.clip(0.32 + grain * 0.16 + (fine - 0.5) * 0.14 + plank_tint, 0.08, 0.85)
    base[:, :, 0] = tone * 0.82
    base[:, :, 1] = tone * 0.48
    base[:, :, 2] = tone * 0.28
    # Darken grooves & aged grime
    base *= (1.0 - grooves * 0.72)[:, :, None]

    height = np.clip(0.65 + grain * 0.15 + fine * 0.15 - grooves * 0.6, 0.0, 1.0)
    rough = np.clip(0.58 + (1.0 - grain) * 0.18 + grooves * 0.3, 0.35, 0.96)
    save_pbr_set("narra_planks", base, height, rough, normal_strength=5.0)


def gen_adobe_stone() -> None:
    y, x = np.mgrid[0:SIZE, 0:SIZE].astype(np.float32) / SIZE
    rows, cols = 8, 4
    r_idx = np.floor(y * rows).astype(np.int32)
    x_shift = (x * cols + (r_idx % 2) * 0.5) % cols
    by = (y * rows) % 1.0
    bx = x_shift % 1.0

    mortar = ((by < 0.065) | (by > 0.935) | (bx < 0.035) | (bx > 0.965)).astype(np.float32)
    n_coarse = tileable_fbm(SIZE, 8, 4, seed=21)
    n_moss = tileable_fbm(SIZE, 4, 4, seed=22)
    block_var = (((r_idx * 13 + np.floor(x_shift).astype(np.int32) * 29) % 11) / 11.0 - 0.5) * 0.1

    stone = np.clip(0.28 + (n_coarse - 0.5) * 0.18 + block_var, 0.1, 0.65)
    albedo = np.zeros((SIZE, SIZE, 3), dtype=np.float32)
    albedo[:, :, 0] = stone * 0.98
    albedo[:, :, 1] = stone * 0.94
    albedo[:, :, 2] = stone * 0.87

    # Damp moss patches in mortar & lower pores
    moss_mask = np.clip((n_moss - 0.58) * 3.0, 0.0, 1.0) * (0.35 + mortar * 0.65)
    albedo[:, :, 0] = albedo[:, :, 0] * (1.0 - moss_mask) + 0.09 * moss_mask
    albedo[:, :, 1] = albedo[:, :, 1] * (1.0 - moss_mask) + 0.16 * moss_mask
    albedo[:, :, 2] = albedo[:, :, 2] * (1.0 - moss_mask) + 0.08 * moss_mask
    albedo *= (1.0 - mortar * 0.45)[:, :, None]

    height = np.clip(0.6 + n_coarse * 0.35 - mortar * 0.55, 0.0, 1.0)
    rough = np.clip(0.78 + n_coarse * 0.16 + mortar * 0.12, 0.55, 0.98)
    save_pbr_set("adobe_stone", albedo, height, rough, normal_strength=6.5)


def gen_colonial_plaster() -> None:
    y, _ = np.mgrid[0:SIZE, 0:SIZE].astype(np.float32) / SIZE
    n1 = tileable_fbm(SIZE, 4, 5, seed=31)
    n2 = tileable_fbm(SIZE, 16, 4, seed=32)
    # Damp streaks & peeling patches
    streaks = tileable_fbm(SIZE, 12, 3, seed=33)
    peel = (n1 < 0.36).astype(np.float32)

    albedo = np.zeros((SIZE, SIZE, 3), dtype=np.float32)
    albedo[:, :, 0] = 0.46 + (n2 - 0.5) * 0.1
    albedo[:, :, 1] = 0.41 + (n2 - 0.5) * 0.1
    albedo[:, :, 2] = 0.34 + (n2 - 0.5) * 0.09

    # Exposed darker under-plaster & water stains
    damp = np.clip((streaks - 0.45) * 1.4, 0.0, 0.6)
    albedo *= (1.0 - damp * 0.45)[:, :, None]
    albedo[:, :, 0] = albedo[:, :, 0] * (1.0 - peel * 0.38) + 0.19 * (peel * 0.38)
    albedo[:, :, 1] = albedo[:, :, 1] * (1.0 - peel * 0.38) + 0.17 * (peel * 0.38)
    albedo[:, :, 2] = albedo[:, :, 2] * (1.0 - peel * 0.38) + 0.14 * (peel * 0.38)

    height = np.clip(0.65 + n2 * 0.25 - peel * 0.35, 0.0, 1.0)
    rough = np.clip(0.82 + n2 * 0.12 + peel * 0.1, 0.65, 0.98)
    save_pbr_set("colonial_plaster", albedo, height, rough, normal_strength=4.5)


def gen_dark_wood_trim() -> None:
    y, x = np.mgrid[0:SIZE, 0:SIZE].astype(np.float32) / SIZE
    n1 = tileable_fbm(SIZE, 8, 4, seed=41)
    grain = np.sin((x * 28.0 + n1 * 4.2) * math.pi * 2.0) * 0.5 + 0.5
    albedo = np.zeros((SIZE, SIZE, 3), dtype=np.float32)
    v = 0.16 + grain * 0.1 + (n1 - 0.5) * 0.06
    albedo[:, :, 0] = v * 0.95
    albedo[:, :, 1] = v * 0.62
    albedo[:, :, 2] = v * 0.42
    height = np.clip(0.5 + grain * 0.25 + n1 * 0.2, 0.0, 1.0)
    rough = np.clip(0.45 + (1.0 - grain) * 0.25, 0.3, 0.85)
    save_pbr_set("dark_wood_trim", albedo, height, rough, normal_strength=3.5)


def gen_capiz_grid() -> None:
    y, x = np.mgrid[0:SIZE, 0:SIZE].astype(np.float32) / SIZE
    cells = 6
    gx = (x * cells) % 1.0
    gy = (y * cells) % 1.0
    frame = ((gx < 0.08) | (gx > 0.92) | (gy < 0.08) | (gy > 0.92)).astype(np.float32)
    pearl = tileable_fbm(SIZE, 8, 4, seed=51)
    albedo = np.zeros((SIZE, SIZE, 3), dtype=np.float32)
    # Pearlescent warm capiz shell inside dark wood lattice
    albedo[:, :, 0] = (0.68 + pearl * 0.16) * (1.0 - frame) + 0.12 * frame
    albedo[:, :, 1] = (0.64 + pearl * 0.15) * (1.0 - frame) + 0.08 * frame
    albedo[:, :, 2] = (0.54 + pearl * 0.14) * (1.0 - frame) + 0.05 * frame
    height = np.clip(0.35 + pearl * 0.12 + frame * 0.5, 0.0, 1.0)
    rough = np.clip(0.28 + pearl * 0.18 + frame * 0.45, 0.2, 0.9)
    save_pbr_set("capiz_grid", albedo, height, rough, normal_strength=4.5)


def gen_courtyard_earth() -> None:
    n1 = tileable_fbm(SIZE, 6, 5, seed=61)
    n2 = tileable_fbm(SIZE, 20, 4, seed=62)
    albedo = np.zeros((SIZE, SIZE, 3), dtype=np.float32)
    moss = np.clip((n1 - 0.52) * 2.5, 0.0, 1.0)
    dirt = 0.13 + n2 * 0.1
    albedo[:, :, 0] = dirt * 1.05 * (1.0 - moss) + 0.07 * moss
    albedo[:, :, 1] = dirt * 0.92 * (1.0 - moss) + 0.14 * moss
    albedo[:, :, 2] = dirt * 0.72 * (1.0 - moss) + 0.06 * moss
    height = np.clip(n1 * 0.55 + n2 * 0.45, 0.0, 1.0)
    rough = np.clip(0.84 + (1.0 - n1) * 0.14, 0.65, 0.99)
    save_pbr_set("courtyard_earth", albedo, height, rough, normal_strength=5.5)


if __name__ == "__main__":
    gen_narra_planks()
    gen_adobe_stone()
    gen_colonial_plaster()
    gen_dark_wood_trim()
    gen_capiz_grid()
    gen_courtyard_earth()
    print("=== ALL PBR TEXTURES GENERATED ===")
