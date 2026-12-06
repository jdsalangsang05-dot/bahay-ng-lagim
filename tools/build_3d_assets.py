"""
Builds mobile-optimized, stylized dark-realism 3D GLB assets for
Bahay ng Lagim: Bago Mag-Umaga using Blender 4.5 LTS.
Run with:
    blender --background --python tools/build_3d_assets.py
"""
import os
import math
import random
import bpy

OUT_DIR = r"C:\Users\Administrator\bahay-ng-lagim\game\assets\models"
os.makedirs(OUT_DIR, exist_ok=True)


def reset_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name: str, color, roughness=0.7, metallic=0.0, emission=None, emission_strength=1.0, alpha=1.0):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = (color[0], color[1], color[2], 1.0)
        bsdf.inputs["Roughness"].default_value = roughness
        bsdf.inputs["Metallic"].default_value = metallic
        if alpha < 1.0:
            bsdf.inputs["Alpha"].default_value = alpha
            mat.blend_method = "BLEND" if hasattr(mat, "blend_method") else None
        if emission is not None:
            if "Emission Color" in bsdf.inputs:
                bsdf.inputs["Emission Color"].default_value = (emission[0], emission[1], emission[2], 1.0)
                bsdf.inputs["Emission Strength"].default_value = emission_strength
    return mat


def add_part(prim_fn, loc=(0, 0, 0), rot=(0, 0, 0), scale=(1, 1, 1), mat=None, smooth=False, **kwargs):
    prim_fn(location=loc, rotation=rot, **kwargs)
    obj = bpy.context.active_object
    obj.scale = scale
    if smooth:
        bpy.ops.object.shade_smooth()
    if mat:
        obj.data.materials.append(mat)
    return obj


def export_glb(filename: str) -> None:
    path = os.path.join(OUT_DIR, filename)
    bpy.ops.export_scene.gltf(
        filepath=path,
        export_format="GLB",
        export_yup=True,
        export_apply=True,
    )
    print(f"[GLB] Exported {filename}")


# 1. Handheld Gasera (Filipino Kerosene Oil Lamp)
def build_gasera_lamp() -> None:
    reset_scene()
    m_brass = make_mat("Brass", (0.58, 0.42, 0.16), roughness=0.38, metallic=0.85)
    m_dark_metal = make_mat("DarkMetal", (0.14, 0.12, 0.11), roughness=0.55, metallic=0.75)
    m_glass = make_mat("Glass", (0.95, 0.88, 0.72), roughness=0.15, metallic=0.0, alpha=0.32)
    m_flame = make_mat("Flame", (1.0, 0.72, 0.22), roughness=0.2, emission=(1.0, 0.58, 0.15), emission_strength=6.0)

    # Oil reservoir base
    add_part(bpy.ops.mesh.primitive_cylinder_add, loc=(0, 0, 0.045), scale=(1, 1, 1), mat=m_brass, smooth=True, vertices=20, radius=0.075, depth=0.08)
    add_part(bpy.ops.mesh.primitive_cone_add, loc=(0, 0, 0.1), mat=m_brass, smooth=True, vertices=20, radius1=0.075, radius2=0.045, depth=0.035)
    # Burner collar
    add_part(bpy.ops.mesh.primitive_cylinder_add, loc=(0, 0, 0.125), mat=m_dark_metal, smooth=True, vertices=16, radius=0.04, depth=0.025)
    # Glowing flame wick inside chimney
    add_part(bpy.ops.mesh.primitive_uv_sphere_add, loc=(0, 0, 0.165), scale=(0.55, 0.55, 1.35), mat=m_flame, smooth=True, segments=12, ring_count=8, radius=0.022)
    # Glass chimney
    add_part(bpy.ops.mesh.primitive_cylinder_add, loc=(0, 0, 0.195), mat=m_glass, smooth=True, vertices=20, radius=0.042, depth=0.125)
    # Top cap & cage struts
    add_part(bpy.ops.mesh.primitive_cone_add, loc=(0, 0, 0.275), mat=m_dark_metal, smooth=True, vertices=16, radius1=0.055, radius2=0.022, depth=0.04)
    for angle in (0, math.pi * 0.5, math.pi, math.pi * 1.5):
        x = math.cos(angle) * 0.052
        y = math.sin(angle) * 0.052
        add_part(bpy.ops.mesh.primitive_cylinder_add, loc=(x, y, 0.185), mat=m_dark_metal, vertices=8, radius=0.004, depth=0.17)
    # Carry handle ring
    add_part(bpy.ops.mesh.primitive_torus_add, loc=(0, 0, 0.31), rot=(math.pi * 0.5, 0, 0), mat=m_brass, smooth=True, major_radius=0.032, minor_radius=0.004)
    export_glb("gasera_lamp.glb")


# 2. Antique Filipino Aparador (Wardrobe Hiding Spot)
def build_aparador() -> None:
    reset_scene()
    m_wood = make_mat("Kamagong", (0.14, 0.085, 0.055), roughness=0.62)
    m_trim = make_mat("TrimWood", (0.1, 0.06, 0.04), roughness=0.55)
    m_brass = make_mat("HandleBrass", (0.62, 0.46, 0.2), roughness=0.35, metallic=0.85)
    m_dark_inside = make_mat("ShadowInside", (0.02, 0.015, 0.015), roughness=0.95)

    # 4 raised legs
    for lx in (-0.54, 0.54):
        for ly in (-0.34, 0.34):
            add_part(bpy.ops.mesh.primitive_cube_add, loc=(lx, ly, 0.08), scale=(0.06, 0.06, 0.08), mat=m_trim)
    # Main carcass box (X width 1.2m, Y depth 0.8m, Z height 2.1m)
    add_part(bpy.ops.mesh.primitive_cube_add, loc=(0, 0, 1.12), scale=(0.6, 0.4, 0.98), mat=m_wood)
    # Crown molding cornice
    add_part(bpy.ops.mesh.primitive_cube_add, loc=(0, 0, 2.15), scale=(0.67, 0.45, 0.07), mat=m_trim)
    add_part(bpy.ops.mesh.primitive_cube_add, loc=(0, 0, 2.23), scale=(0.62, 0.41, 0.04), mat=m_wood)
    # Base plinth
    add_part(bpy.ops.mesh.primitive_cube_add, loc=(0, 0, 0.16), scale=(0.64, 0.43, 0.05), mat=m_trim)
    # Double door front panels (facing -Y in Blender -> +Z or -Z in Godot)
    for dx in (-0.28, 0.28):
        add_part(bpy.ops.mesh.primitive_cube_add, loc=(dx, -0.41, 1.12), scale=(0.26, 0.025, 0.9), mat=m_trim)
        # Slatted peek vents near upper eye-level
        for sz in range(6):
            add_part(bpy.ops.mesh.primitive_cube_add, loc=(dx, -0.43, 1.35 + sz * 0.07), scale=(0.18, 0.01, 0.015), mat=m_dark_inside)
        # Brass handles
        add_part(bpy.ops.mesh.primitive_uv_sphere_add, loc=(dx * 0.22, -0.45, 1.05), mat=m_brass, smooth=True, radius=0.024)
    export_glb("aparador.glb")


# 3. Haunted Balete Tree (Gnarled Banyan + Hanging Aerial Roots)
def build_balete_tree() -> None:
    reset_scene()
    random.seed(42)
    m_bark = make_mat("BaleteBark", (0.11, 0.09, 0.075), roughness=0.92)
    m_moss = make_mat("BaleteMoss", (0.05, 0.1, 0.05), roughness=0.9)
    m_leaf = make_mat("BaleteCanopy", (0.04, 0.085, 0.045), roughness=0.88)

    # Central gnarled trunk + 5 fused buttress trunks
    add_part(bpy.ops.mesh.primitive_cylinder_add, loc=(0, 0, 2.6), mat=m_bark, smooth=True, vertices=12, radius=0.72, depth=5.2)
    for i in range(6):
        ang = i * (math.pi * 2.0 / 6.0)
        bx = math.cos(ang) * 0.85
        by = math.sin(ang) * 0.85
        add_part(
            bpy.ops.mesh.primitive_cone_add,
            loc=(bx, by, 1.4),
            rot=(math.sin(ang) * 0.25, -math.cos(ang) * 0.25, ang),
            mat=m_bark,
            smooth=True,
            vertices=8,
            radius1=0.45,
            radius2=0.16,
            depth=3.1,
        )

    # Sprawling thick limbs + dark foliage clusters
    for i in range(7):
        ang = i * (math.pi * 2.0 / 7.0) + 0.2
        reach = random.uniform(2.2, 3.4)
        lx = math.cos(ang) * reach
        ly = math.sin(ang) * reach
        lz = random.uniform(4.7, 5.8)
        # Limb
        add_part(
            bpy.ops.mesh.primitive_cylinder_add,
            loc=(lx * 0.5, ly * 0.5, lz - 0.5),
            rot=(math.sin(ang) * 0.95, -math.cos(ang) * 0.95, 0),
            mat=m_bark,
            smooth=True,
            vertices=8,
            radius=0.22,
            depth=reach * 1.15,
        )
        # Canopy cloud
        add_part(
            bpy.ops.mesh.primitive_ico_sphere_add,
            loc=(lx, ly, lz + 0.6),
            scale=(1.55, 1.45, 0.85),
            mat=m_leaf,
            smooth=True,
            subdivisions=2,
            radius=1.35,
        )
        # Creepy hanging aerial roots dripping from each branch
        for r in range(2):
            rx = lx * random.uniform(0.55, 0.95)
            ry = ly * random.uniform(0.55, 0.95)
            root_len = random.uniform(2.6, 4.4)
            add_part(
                bpy.ops.mesh.primitive_cylinder_add,
                loc=(rx, ry, lz - root_len * 0.5),
                mat=m_moss if r % 2 == 0 else m_bark,
                smooth=True,
                vertices=6,
                radius=random.uniform(0.035, 0.065),
                depth=root_len,
            )

    # Top crown canopy
    add_part(bpy.ops.mesh.primitive_ico_sphere_add, loc=(0, 0, 6.4), scale=(2.1, 2.0, 1.0), mat=m_leaf, smooth=True, subdivisions=2, radius=1.5)
    export_glb("balete_tree.glb")


# 4. Ancestral Family Altar with Santo Statues & Flickering Candles
def build_altar_santo() -> None:
    reset_scene()
    m_wood = make_mat("AltarWood", (0.14, 0.08, 0.05), roughness=0.6)
    m_cloth = make_mat("AltarCloth", (0.36, 0.06, 0.07), roughness=0.85)
    m_ivory = make_mat("SantoIvory", (0.68, 0.62, 0.52), roughness=0.65)
    m_robe = make_mat("SantoRobe", (0.18, 0.14, 0.16), roughness=0.82)
    m_wax = make_mat("CandleWax", (0.88, 0.82, 0.68), roughness=0.5)
    m_flame = make_mat("CandleFlame", (1.0, 0.65, 0.18), roughness=0.2, emission=(1.0, 0.5, 0.12), emission_strength=5.5)

    # Altar table (width 2.6 along Y, depth 0.9 along X, height 1.05 along Z)
    add_part(bpy.ops.mesh.primitive_cube_add, loc=(0, 0, 0.52), scale=(0.45, 1.35, 0.52), mat=m_wood)
    add_part(bpy.ops.mesh.primitive_cube_add, loc=(0, 0, 1.06), scale=(0.5, 1.42, 0.04), mat=m_cloth)
    # Tiered retablo back riser
    add_part(bpy.ops.mesh.primitive_cube_add, loc=(0.25, 0, 1.24), scale=(0.2, 1.2, 0.16), mat=m_wood)

    # Center wooden crucifix
    add_part(bpy.ops.mesh.primitive_cube_add, loc=(0.28, 0, 1.78), scale=(0.03, 0.04, 0.42), mat=m_wood)
    add_part(bpy.ops.mesh.primitive_cube_add, loc=(0.28, 0, 1.94), scale=(0.03, 0.24, 0.04), mat=m_wood)

    # 3 eerie Santo figurines (conical draped robes + pale carved heads)
    for sy, sh in ((0.0, 0.72), (-0.75, 0.56), (0.75, 0.56)):
        add_part(bpy.ops.mesh.primitive_cone_add, loc=(0.15, sy, 1.38 + sh * 0.42), mat=m_robe, smooth=True, vertices=14, radius1=0.15, radius2=0.07, depth=sh)
        add_part(bpy.ops.mesh.primitive_uv_sphere_add, loc=(0.15, sy, 1.38 + sh * 0.92), mat=m_ivory, smooth=True, radius=0.075)

    # 4 wax candles with glowing tips
    for cy in (-1.1, -0.4, 0.4, 1.1):
        add_part(bpy.ops.mesh.primitive_cylinder_add, loc=(-0.22, cy, 1.2), mat=m_wax, smooth=True, vertices=10, radius=0.032, depth=0.24)
        add_part(bpy.ops.mesh.primitive_uv_sphere_add, loc=(-0.22, cy, 1.34), scale=(0.6, 0.6, 1.4), mat=m_flame, smooth=True, radius=0.022)
    export_glb("altar_santo.glb")


# 5. Authentic Sliding Capiz Shell Window Frame
def build_capiz_window() -> None:
    reset_scene()
    m_frame = make_mat("CapizFrame", (0.12, 0.075, 0.05), roughness=0.65)
    m_shell = make_mat("CapizShell", (0.75, 0.7, 0.58), roughness=0.28, emission=(0.16, 0.14, 0.1), emission_strength=0.6, alpha=0.72)

    # Outer timber frame (1.8m wide, 1.6m tall)
    add_part(bpy.ops.mesh.primitive_cube_add, loc=(0, 0, 0.8), scale=(0.95, 0.08, 0.06), mat=m_frame)
    add_part(bpy.ops.mesh.primitive_cube_add, loc=(0, 0, -0.8), scale=(0.95, 0.08, 0.06), mat=m_frame)
    add_part(bpy.ops.mesh.primitive_cube_add, loc=(-0.9, 0, 0), scale=(0.06, 0.08, 0.8), mat=m_frame)
    add_part(bpy.ops.mesh.primitive_cube_add, loc=(0.9, 0, 0), scale=(0.06, 0.08, 0.8), mat=m_frame)
    # Capiz shell lattice panes
    add_part(bpy.ops.mesh.primitive_cube_add, loc=(0, 0, 0), scale=(0.86, 0.015, 0.76), mat=m_shell)
    for gx in (-0.6, -0.3, 0.0, 0.3, 0.6):
        add_part(bpy.ops.mesh.primitive_cube_add, loc=(gx, 0, 0), scale=(0.018, 0.03, 0.78), mat=m_frame)
    for gz in (-0.5, -0.25, 0.0, 0.25, 0.5):
        add_part(bpy.ops.mesh.primitive_cube_add, loc=(0, 0, gz), scale=(0.88, 0.03, 0.018), mat=m_frame)
    export_glb("capiz_window.glb")


# 6. Aswang / Tiktik Stalker Creature (Tall Gaunt Hunched Silhouette)
def build_aswang_creature() -> None:
    reset_scene()
    m_skin = make_mat("AswangSkin", (0.24, 0.2, 0.2), roughness=0.82)
    m_shawl = make_mat("TatteredShawl", (0.05, 0.045, 0.055), roughness=0.95)
    m_hair = make_mat("MattedHair", (0.03, 0.03, 0.035), roughness=0.92)
    m_eyes = make_mat("AswangEyes", (1.0, 0.22, 0.12), roughness=0.1, emission=(1.0, 0.16, 0.08), emission_strength=5.5)
    m_claws = make_mat("Claws", (0.09, 0.06, 0.06), roughness=0.45)

    # Elongated gaunt legs
    for sx in (-0.16, 0.16):
        add_part(bpy.ops.mesh.primitive_cylinder_add, loc=(sx, 0.02, 0.45), rot=(0.08, 0, 0), mat=m_skin, smooth=True, vertices=10, radius=0.065, depth=0.9)
    # Tattered funeral dress / dark shawl torso
    add_part(bpy.ops.mesh.primitive_cone_add, loc=(0, 0.02, 0.85), mat=m_shawl, smooth=True, vertices=14, radius1=0.38, radius2=0.19, depth=1.15)
    # Hunched upper spine & shoulders leaning forward (-Y in Blender -> -Z in Godot)
    add_part(bpy.ops.mesh.primitive_uv_sphere_add, loc=(0, -0.06, 1.48), scale=(1.15, 0.85, 0.95), mat=m_shawl, smooth=True, radius=0.22)
    # Gaunt skull-like head craned forward
    add_part(bpy.ops.mesh.primitive_uv_sphere_add, loc=(0, -0.22, 1.72), scale=(0.82, 0.95, 1.15), mat=m_skin, smooth=True, radius=0.15)
    # Sunken dark jaw/mouth cavity
    add_part(bpy.ops.mesh.primitive_uv_sphere_add, loc=(0, -0.32, 1.62), scale=(0.65, 0.55, 0.9), mat=m_hair, smooth=True, radius=0.06)
    # Glowing crimson-amber eyes
    for ex in (-0.055, 0.055):
        add_part(bpy.ops.mesh.primitive_uv_sphere_add, loc=(ex, -0.34, 1.75), mat=m_eyes, smooth=True, radius=0.022)
    # Wild hanging matted hair strands draped over shoulders
    for i in range(9):
        ang = -1.3 + i * 0.32
        hx = math.sin(ang) * 0.14
        hy = -0.18 + math.cos(ang) * 0.1
        add_part(bpy.ops.mesh.primitive_cone_add, loc=(hx, hy, 1.56), rot=(0.15, 0, 0), mat=m_hair, smooth=True, vertices=6, radius1=0.02, radius2=0.055, depth=0.55)
    # Elongated reaching arms + curved talons
    for sx in (-1.0, 1.0):
        add_part(bpy.ops.mesh.primitive_cylinder_add, loc=(sx * 0.28, -0.2, 1.32), rot=(0.75, 0, sx * -0.18), mat=m_skin, smooth=True, vertices=8, radius=0.045, depth=0.62)
        add_part(bpy.ops.mesh.primitive_cylinder_add, loc=(sx * 0.32, -0.48, 1.08), rot=(1.25, 0, sx * -0.1), mat=m_skin, smooth=True, vertices=8, radius=0.036, depth=0.52)
        for f in (-0.03, 0.0, 0.03):
            add_part(bpy.ops.mesh.primitive_cone_add, loc=(sx * 0.33 + f, -0.72, 0.96), rot=(1.6, 0, 0), mat=m_claws, smooth=True, vertices=6, radius1=0.012, radius2=0.002, depth=0.14)

    export_glb("aswang_creature.glb")


# 7. Tiyanak Ambush Creature (Low Crouched Twisted Folklore Demon-Infant)
def build_tiyanak_creature() -> None:
    reset_scene()
    m_skin = make_mat("TiyanakSkin", (0.28, 0.24, 0.21), roughness=0.78)
    m_dark = make_mat("TiyanakShadow", (0.08, 0.06, 0.06), roughness=0.92)
    m_eyes = make_mat("TiyanakEyes", (0.98, 0.88, 0.25), roughness=0.1, emission=(0.98, 0.84, 0.18), emission_strength=5.0)
    m_teeth = make_mat("TiyanakTeeth", (0.85, 0.82, 0.72), roughness=0.35)

    # Low hunched crouching torso (~0.75m tall!)
    add_part(bpy.ops.mesh.primitive_uv_sphere_add, loc=(0, 0.05, 0.34), scale=(0.9, 1.15, 0.78), mat=m_skin, smooth=True, radius=0.18)
    # Oversized eerie head pitched forward
    add_part(bpy.ops.mesh.primitive_uv_sphere_add, loc=(0, -0.16, 0.56), scale=(1.0, 1.05, 1.05), mat=m_skin, smooth=True, radius=0.175)
    # Wide dark gaping mouth + jagged teeth hints
    add_part(bpy.ops.mesh.primitive_uv_sphere_add, loc=(0, -0.3, 0.49), scale=(1.1, 0.5, 0.65), mat=m_dark, smooth=True, radius=0.075)
    for tx in (-0.045, -0.015, 0.015, 0.045):
        add_part(bpy.ops.mesh.primitive_cone_add, loc=(tx, -0.34, 0.51), rot=(math.pi, 0, 0), mat=m_teeth, vertices=5, radius1=0.011, radius2=0.002, depth=0.032)
    # Glowing pale-yellow predatory eyes
    for ex in (-0.065, 0.065):
        add_part(bpy.ops.mesh.primitive_uv_sphere_add, loc=(ex, -0.31, 0.6), mat=m_eyes, smooth=True, radius=0.025)
    # Spindly crouching limbs poised to scurry
    for sx in (-1.0, 1.0):
        # Back crouched legs
        add_part(bpy.ops.mesh.primitive_cylinder_add, loc=(sx * 0.15, 0.14, 0.17), rot=(0.45, 0, sx * 0.2), mat=m_skin, smooth=True, vertices=8, radius=0.04, depth=0.34)
        # Front reaching clawed arms
        add_part(bpy.ops.mesh.primitive_cylinder_add, loc=(sx * 0.18, -0.16, 0.22), rot=(0.65, 0, sx * -0.15), mat=m_skin, smooth=True, vertices=8, radius=0.036, depth=0.38)
        add_part(bpy.ops.mesh.primitive_cone_add, loc=(sx * 0.2, -0.31, 0.07), rot=(1.35, 0, 0), mat=m_dark, vertices=6, radius1=0.02, radius2=0.004, depth=0.09)

    export_glb("tiyanak_creature.glb")


if __name__ == "__main__":
    build_gasera_lamp()
    build_aparador()
    build_balete_tree()
    build_altar_santo()
    build_capiz_window()
    build_aswang_creature()
    build_tiyanak_creature()
    print("=== ALL 7 3D GLB ASSETS EXPORTED ===")
