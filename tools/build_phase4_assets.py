"""
Builds Phase 4 3D GLB assets for Bahay ng Lagim: Bago Mag-Umaga:
- manananggal_upper.glb (winged severed upper torso)
- manananggal_torso.glb (hidden severed lower torso)
- kapre_creature.glb (towering Balete giant with glowing cigar & amber eyes)
- tricycle_vehicle.glb (weathered Philippine tricycle for Shed Escape)
Run with:
    blender --background --python tools/build_phase4_assets.py
"""
import os
import math
import bpy

OUT_DIR = r"C:\Users\Administrator\bahay-ng-lagim\game\assets\models"
os.makedirs(OUT_DIR, exist_ok=True)


def reset_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name: str, color, roughness=0.75, metallic=0.0, emission=None, emission_strength=1.0):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = (color[0], color[1], color[2], 1.0)
        bsdf.inputs["Roughness"].default_value = roughness
        bsdf.inputs["Metallic"].default_value = metallic
        if emission is not None and "Emission Color" in bsdf.inputs:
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


# 1. Manananggal Upper Winged Half
def build_manananggal_upper() -> None:
    reset_scene()
    m_skin = make_mat("ManSkin", (0.25, 0.21, 0.22), roughness=0.78)
    m_wing = make_mat("BatWing", (0.07, 0.045, 0.055), roughness=0.68)
    m_hair = make_mat("ManHair", (0.03, 0.025, 0.03), roughness=0.92)
    m_tendril = make_mat("VisceralTendril", (0.28, 0.04, 0.05), roughness=0.38)
    m_eyes = make_mat("ManEyes", (1.0, 0.25, 0.2), roughness=0.1, emission=(1.0, 0.2, 0.14), emission_strength=6.0)

    # Severed upper torso floating around Z=0.6..1.5
    add_part(bpy.ops.mesh.primitive_cylinder_add, loc=(0, 0, 0.95), scale=(1.0, 0.72, 1.0), mat=m_skin, smooth=True, vertices=12, radius=0.22, depth=0.62)
    # Trailing severed dark visceral tendrils beneath waist
    for i in range(6):
        ang = i * (math.pi * 2.0 / 6.0)
        tx = math.cos(ang) * 0.11
        ty = math.sin(ang) * 0.08
        add_part(bpy.ops.mesh.primitive_cone_add, loc=(tx, ty, 0.42), rot=(math.pi, 0, ang), mat=m_tendril, smooth=True, vertices=6, radius1=0.042, radius2=0.006, depth=0.52)

    # Gaunt head & wild sweeping dark hair
    add_part(bpy.ops.mesh.primitive_uv_sphere_add, loc=(0, -0.08, 1.42), scale=(0.82, 0.95, 1.12), mat=m_skin, smooth=True, radius=0.15)
    for ex in (-0.055, 0.055):
        add_part(bpy.ops.mesh.primitive_uv_sphere_add, loc=(ex, -0.21, 1.44), mat=m_eyes, smooth=True, radius=0.022)
    for i in range(8):
        ang = -1.1 + i * 0.32
        add_part(bpy.ops.mesh.primitive_cone_add, loc=(math.sin(ang) * 0.14, 0.14, 1.38), rot=(0.55, 0, 0), mat=m_hair, smooth=True, vertices=6, radius1=0.055, radius2=0.012, depth=0.68)

    # Massive leathery bat wings spanning ~2.5m
    for sx in (-1.0, 1.0):
        # Upper wing arm bone
        add_part(bpy.ops.mesh.primitive_cylinder_add, loc=(sx * 0.52, 0.12, 1.25), rot=(0.15, sx * 1.15, 0), mat=m_skin, smooth=True, vertices=8, radius=0.035, depth=0.88)
        # Outer wing membrane panels
        add_part(bpy.ops.mesh.primitive_cube_add, loc=(sx * 0.65, 0.16, 1.08), rot=(0.12, sx * -0.22, sx * 0.18), scale=(0.52, 0.018, 0.38), mat=m_wing)
        add_part(bpy.ops.mesh.primitive_cube_add, loc=(sx * 1.18, 0.1, 1.22), rot=(0.18, sx * 0.25, sx * -0.25), scale=(0.48, 0.016, 0.28), mat=m_wing)
        # Reaching clawed arms
        add_part(bpy.ops.mesh.primitive_cylinder_add, loc=(sx * 0.25, -0.24, 1.05), rot=(1.05, 0, sx * -0.15), mat=m_skin, smooth=True, vertices=8, radius=0.038, depth=0.58)
    export_glb("manananggal_upper.glb")


# 2. Manananggal Hidden Lower Torso (Target for Asin / Rock Salt!)
def build_manananggal_torso() -> None:
    reset_scene()
    m_skirt = make_mat("LowerSkirt", (0.08, 0.06, 0.07), roughness=0.92)
    m_skin = make_mat("LowerSkin", (0.24, 0.2, 0.2), roughness=0.82)
    m_cut = make_mat("SeveredWaist", (0.48, 0.06, 0.06), roughness=0.35, emission=(0.32, 0.04, 0.04), emission_strength=1.4)

    # Standing legs & dark tattered skirt
    for sx in (-0.14, 0.14):
        add_part(bpy.ops.mesh.primitive_cylinder_add, loc=(sx, 0, 0.35), mat=m_skin, smooth=True, vertices=10, radius=0.068, depth=0.7)
    add_part(bpy.ops.mesh.primitive_cone_add, loc=(0, 0, 0.56), mat=m_skirt, smooth=True, vertices=14, radius1=0.34, radius2=0.22, depth=0.82)
    # Glowing eerie severed waist rim so players recognize it in the dark
    add_part(bpy.ops.mesh.primitive_cylinder_add, loc=(0, 0, 0.98), mat=m_cut, smooth=True, vertices=14, radius=0.21, depth=0.08)
    export_glb("manananggal_torso.glb")


# 3. Kapre (Towering Dark Giant perched in the Balete Tree)
def build_kapre_creature() -> None:
    reset_scene()
    m_body = make_mat("KapreHide", (0.045, 0.04, 0.045), roughness=0.96)
    m_beard = make_mat("KapreHair", (0.025, 0.02, 0.025), roughness=0.98)
    m_eyes = make_mat("KapreEyes", (1.0, 0.55, 0.1), roughness=0.1, emission=(1.0, 0.48, 0.08), emission_strength=6.5)
    m_cigar = make_mat("Tabako", (0.24, 0.15, 0.09), roughness=0.85)
    m_ember = make_mat("TabakoEmber", (1.0, 0.28, 0.05), roughness=0.2, emission=(1.0, 0.26, 0.04), emission_strength=8.0)

    # Broad hunched giant seated/perched torso (~2.6m tall)
    add_part(bpy.ops.mesh.primitive_uv_sphere_add, loc=(0, 0, 1.1), scale=(1.25, 0.95, 1.4), mat=m_body, smooth=True, radius=0.62)
    # Massive shoulders & shaggy mane
    add_part(bpy.ops.mesh.primitive_uv_sphere_add, loc=(0, -0.1, 1.8), scale=(1.55, 1.0, 0.8), mat=m_beard, smooth=True, radius=0.52)
    # Heavy head & glowing amber eyes peering down
    add_part(bpy.ops.mesh.primitive_uv_sphere_add, loc=(0, -0.25, 2.25), scale=(0.95, 1.0, 1.08), mat=m_body, smooth=True, radius=0.34)
    for ex in (-0.11, 0.11):
        add_part(bpy.ops.mesh.primitive_uv_sphere_add, loc=(ex, -0.54, 2.3), mat=m_eyes, smooth=True, radius=0.045)
    # Massive arms resting forward; right hand holding glowing giant Tabako cigar
    for sx in (-1.0, 1.0):
        add_part(bpy.ops.mesh.primitive_cylinder_add, loc=(sx * 0.72, -0.35, 1.35), rot=(0.85, 0, sx * -0.2), mat=m_body, smooth=True, vertices=10, radius=0.19, depth=1.15)
    add_part(bpy.ops.mesh.primitive_cylinder_add, loc=(0.55, -0.95, 1.25), rot=(1.35, 0, -0.35), mat=m_cigar, smooth=True, vertices=10, radius=0.055, depth=0.65)
    add_part(bpy.ops.mesh.primitive_uv_sphere_add, loc=(0.45, -1.26, 1.2), mat=m_ember, smooth=True, radius=0.058)
    export_glb("kapre_creature.glb")


# 4. Weathered Philippine Tricycle (Back Shed Escape Route 2)
def build_tricycle_vehicle() -> None:
    reset_scene()
    m_rust = make_mat("RustBody", (0.22, 0.14, 0.12), roughness=0.82, metallic=0.45)
    m_paint = make_mat("FadedBlue", (0.12, 0.2, 0.28), roughness=0.68, metallic=0.35)
    m_tire = make_mat("Tire", (0.05, 0.05, 0.055), roughness=0.92)
    m_chrome = make_mat("Chrome", (0.58, 0.56, 0.52), roughness=0.38, metallic=0.85)
    m_lamp = make_mat("Headlamp", (0.95, 0.88, 0.62), roughness=0.2, emission=(0.55, 0.45, 0.2), emission_strength=1.2)

    # Motorcycle frame on left (X=-0.55)
    add_part(bpy.ops.mesh.primitive_cube_add, loc=(-0.55, 0.0, 0.65), scale=(0.18, 0.85, 0.22), mat=m_rust)
    add_part(bpy.ops.mesh.primitive_cylinder_add, loc=(-0.55, -0.68, 0.95), rot=(0.35, 0, 0), mat=m_chrome, smooth=True, radius=0.035, depth=0.65)
    add_part(bpy.ops.mesh.primitive_cylinder_add, loc=(-0.55, -0.78, 1.18), rot=(0, math.pi * 0.5, 0), mat=m_chrome, smooth=True, radius=0.025, depth=0.7)
    add_part(bpy.ops.mesh.primitive_uv_sphere_add, loc=(-0.55, -0.92, 1.05), mat=m_lamp, smooth=True, radius=0.11)

    # Sidecar cab on right (X=+0.42)
    add_part(bpy.ops.mesh.primitive_cube_add, loc=(0.42, 0.05, 0.68), scale=(0.56, 0.92, 0.38), mat=m_paint)
    # Roof struts & tin roof canopy
    for rx in (-0.1, 0.92):
        for ry in (-0.75, 0.82):
            add_part(bpy.ops.mesh.primitive_cylinder_add, loc=(rx, ry, 1.32), mat=m_rust, vertices=8, radius=0.022, depth=0.95)
    add_part(bpy.ops.mesh.primitive_cube_add, loc=(0.42, 0.05, 1.8), scale=(0.6, 0.96, 0.05), mat=m_rust)

    # 3 Wheels (front bike, rear bike, right sidecar)
    for wx, wy in ((-0.55, -0.82), (-0.55, 0.78), (1.02, 0.22)):
        add_part(bpy.ops.mesh.primitive_cylinder_add, loc=(wx, wy, 0.34), rot=(0, math.pi * 0.5, 0), mat=m_tire, smooth=True, vertices=16, radius=0.34, depth=0.14)
    export_glb("tricycle_vehicle.glb")


if __name__ == "__main__":
    build_manananggal_upper()
    build_manananggal_torso()
    build_kapre_creature()
    build_tricycle_vehicle()
    print("=== ALL PHASE 4 GLB ASSETS EXPORTED ===")
