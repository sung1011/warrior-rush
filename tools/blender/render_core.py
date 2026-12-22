"""Shared Blender 4.0.2 Cycles PBR + Normal Map spritesheet rendering pipeline for Warrior Rush."""
import math
import os
import bpy
import bmesh
from mathutils import Vector, Euler, Matrix


def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 24
    scene.cycles.use_adaptive_sampling = True
    scene.cycles.adaptive_threshold = 0.03
    scene.cycles.max_bounces = 4
    scene.cycles.diffuse_bounces = 2
    scene.cycles.glossy_bounces = 2
    scene.cycles.transmission_bounces = 0
    scene.cycles.transparent_max_bounces = 4
    scene.cycles.use_denoising = False
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.image_settings.color_depth = "8"
    scene.render.threads_mode = "FIXED"
    scene.render.threads = 4

    # Dark ambient studio world so metallic reflections read richly without washing shadows
    world = bpy.data.worlds.new("DungeonWorld")
    scene.world = world
    world.use_nodes = True
    nt = world.node_tree
    nt.nodes.clear()
    bg = nt.nodes.new("ShaderNodeBackground")
    bg.inputs["Color"].default_value = (0.06, 0.07, 0.11, 1.0)
    bg.inputs["Strength"].default_value = 0.85
    out = nt.nodes.new("ShaderNodeOutputWorld")
    nt.links.new(bg.outputs["Background"], out.inputs["Surface"])
    return scene


def setup_studio_lights(warm_boost=1.0):
    """Dark-fantasy Warcraft 3-point lighting: warm torch key, cool steel rim, soft top fill."""
    lights = [
        # Main warm forged-gold key light (upper-left-front)
        ("KeyLight", "AREA", (-3.5, 3.2, 5.8), (math.radians(32), math.radians(-26), math.radians(-20)),
         (1.0, 0.84, 0.62), 260.0 * warm_boost, 3.2),
        # Cool arcane rim light (right-back) to separate dark armor from dark stone floor
        ("RimLight", "AREA", (4.0, -3.5, 4.2), (math.radians(-38), math.radians(34), math.radians(20)),
         (0.42, 0.72, 1.0), 190.0, 2.8),
        # Subtle warm under-rim/front highlight so eyes/face/chest plates gleam
        ("FillLight", "AREA", (1.6, 2.2, 6.4), (math.radians(12), math.radians(14), 0.0),
         (0.95, 0.88, 0.80), 95.0, 4.5),
    ]
    for name, ltype, loc, rot, col, energy, sz in lights:
        ldata = bpy.data.lights.new(name=name, type=ltype)
        ldata.color = col
        ldata.energy = energy
        if ltype == "AREA":
            ldata.size = sz
        lobj = bpy.data.objects.new(name=name, object_data=ldata)
        bpy.context.collection.objects.link(lobj)
        lobj.location = loc
        lobj.rotation_euler = rot


def setup_camera_overhead(ortho_scale=3.3, res=256):
    """Orthographic overhead camera (+X right, +Y up, looking straight down -Z) for 360-rotatable units."""
    scene = bpy.context.scene
    cam_data = bpy.data.cameras.new("OverheadCam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = ortho_scale
    cam_data.clip_start = 0.1
    cam_data.clip_end = 50.0
    cam_obj = bpy.data.objects.new("OverheadCam", cam_data)
    bpy.context.collection.objects.link(cam_obj)
    cam_obj.location = (0.0, 0.0, 10.0)
    cam_obj.rotation_euler = (0.0, 0.0, 0.0)
    scene.camera = cam_obj
    scene.render.resolution_x = res
    scene.render.resolution_y = res
    scene.render.resolution_percentage = 100
    return cam_obj


def setup_camera_angled(ortho_scale=3.4, pitch_deg=35.0, res=256, target_z=0.55):
    """55-degree top-down heroic 2.5D orthographic camera for upright non-rotating props/architecture."""
    scene = bpy.context.scene
    cam_data = bpy.data.cameras.new("AngledCam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = ortho_scale
    cam_data.clip_start = 0.1
    cam_data.clip_end = 50.0
    cam_obj = bpy.data.objects.new("AngledCam", cam_data)
    bpy.context.collection.objects.link(cam_obj)
    rad = math.radians(pitch_deg)
    dist = 10.0
    cam_obj.location = (0.0, -dist * math.sin(rad), target_z + dist * math.cos(rad))
    cam_obj.rotation_euler = (rad, 0.0, 0.0)
    scene.camera = cam_obj
    scene.render.resolution_x = res
    scene.render.resolution_y = res
    scene.render.resolution_percentage = 100
    return cam_obj


# ==================== PBR MATERIALS ====================

def make_pbr_material(name, base_color, metallic=0.85, roughness=0.32,
                      bump_scale=18.0, bump_strength=0.12, emission_color=None, emission_strength=0.0):
    if name in bpy.data.materials:
        return bpy.data.materials[name]
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()

    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Base Color"].default_value = (*base_color, 1.0)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    if "Specular IOR Level" in bsdf.inputs:
        bsdf.inputs["Specular IOR Level"].default_value = 0.65

    if emission_color is not None and emission_strength > 0.0:
        if "Emission Color" in bsdf.inputs:
            bsdf.inputs["Emission Color"].default_value = (*emission_color, 1.0)
            bsdf.inputs["Emission Strength"].default_value = emission_strength

    # Subtle forged surface variation via procedural noise + bump
    if bump_strength > 0.0:
        tex_coord = nt.nodes.new("ShaderNodeTexCoord")
        noise = nt.nodes.new("ShaderNodeTexNoise")
        noise.inputs["Scale"].default_value = bump_scale
        noise.inputs["Detail"].default_value = 6.0
        noise.inputs["Roughness"].default_value = 0.62
        bump = nt.nodes.new("ShaderNodeBump")
        bump.inputs["Strength"].default_value = bump_strength
        bump.inputs["Distance"].default_value = 0.02

        # Subtle color/roughness micro-grime so armor looks hand-forged
        ramp = nt.nodes.new("ShaderNodeMapRange")
        ramp.inputs["To Min"].default_value = max(0.08, roughness - 0.10)
        ramp.inputs["To Max"].default_value = min(0.95, roughness + 0.14)

        nt.links.new(tex_coord.outputs["Object"], noise.inputs["Vector"])
        nt.links.new(noise.outputs["Fac"], bump.inputs["Height"])
        nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
        nt.links.new(noise.outputs["Fac"], ramp.inputs["Value"])
        nt.links.new(ramp.outputs["Result"], bsdf.inputs["Roughness"])

    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    return mat


def make_normal_override_material(camera_pitch_deg=0.0):
    """Exact camera-space tangent Normal Map material for Godot 2D CanvasTexture (+X right, +Y up, +Z out)."""
    name = f"__NormalOverride_{int(camera_pitch_deg)}"
    if name in bpy.data.materials:
        return bpy.data.materials[name]
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()

    out = nt.nodes.new("ShaderNodeOutputMaterial")
    emit = nt.nodes.new("ShaderNodeEmission")
    geom = nt.nodes.new("ShaderNodeNewGeometry")

    # Transform World Normal -> Camera Space Normal (for overhead pitch=0, camera space == world space)
    if abs(camera_pitch_deg) > 0.01:
        vrot = nt.nodes.new("ShaderNodeVectorRotate")
        vrot.rotation_type = "X_AXIS"
        vrot.inputs["Angle"].default_value = -math.radians(camera_pitch_deg)
        nt.links.new(geom.outputs["Normal"], vrot.inputs["Vector"])
        src_socket = vrot.outputs["Vector"]
    else:
        src_socket = geom.outputs["Normal"]

    # Map [-1, 1] -> [0, 1] cleanly: (N * 0.5) + 0.5
    mul = nt.nodes.new("ShaderNodeVectorMath")
    mul.operation = "MULTIPLY"
    mul.inputs[1].default_value = (0.5, 0.5, 0.5)
    add = nt.nodes.new("ShaderNodeVectorMath")
    add.operation = "ADD"
    add.inputs[1].default_value = (0.5, 0.5, 0.5)

    nt.links.new(src_socket, mul.inputs[0])
    nt.links.new(mul.outputs["Vector"], add.inputs[0])
    nt.links.new(add.outputs["Vector"], emit.inputs["Color"])
    nt.links.new(emit.outputs["Emission"], out.inputs["Surface"])
    return mat


# ==================== 3D GEOMETRY HELPERS ====================

def set_smooth(obj):
    if obj.type != "MESH":
        return
    for poly in obj.data.polygons:
        poly.use_smooth = True


def add_mesh_obj(name, bm, mat=None, parent=None, loc=(0, 0, 0), rot=(0, 0, 0), scale=(1, 1, 1), smooth=True):
    mesh = bpy.data.meshes.new(name)
    bm.normal_update()
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.location = loc
    obj.rotation_euler = rot
    obj.scale = scale
    if mat is not None:
        obj.data.materials.append(mat)
    if smooth:
        set_smooth(obj)
    if parent is not None:
        obj.parent = parent
    return obj


def make_sphere(name, radius=0.5, segs=24, rings=16, mat=None, parent=None, loc=(0, 0, 0), rot=(0, 0, 0), scale=(1, 1, 1)):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=segs, v_segments=rings, radius=radius)
    return add_mesh_obj(name, bm, mat, parent, loc, rot, scale, smooth=True)


def make_box(name, size=(1, 1, 1), bevel=0.04, mat=None, parent=None, loc=(0, 0, 0), rot=(0, 0, 0), scale=(1, 1, 1)):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=size, verts=bm.verts)
    if bevel > 0.0:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel, segments=2, affect="EDGES", clamp_overlap=True)
    return add_mesh_obj(name, bm, mat, parent, loc, rot, scale, smooth=True)


def make_cylinder(name, r1=0.3, r2=0.3, depth=1.0, segs=20, bevel=0.02, mat=None, parent=None, loc=(0, 0, 0), rot=(0, 0, 0), scale=(1, 1, 1)):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r1, radius2=r2, depth=depth)
    if bevel > 0.0 and r2 > 0.02:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel, segments=2, affect="EDGES", clamp_overlap=True)
    return add_mesh_obj(name, bm, mat, parent, loc, rot, scale, smooth=True)


def make_torus(name, major_r=0.45, minor_r=0.08, major_segs=28, minor_segs=12, mat=None, parent=None, loc=(0, 0, 0), rot=(0, 0, 0), scale=(1, 1, 1)):
    bm = bmesh.new()
    verts_grid = []
    for i in range(major_segs):
        theta = (i / major_segs) * math.tau
        ct, st = math.cos(theta), math.sin(theta)
        ring = []
        for j in range(minor_segs):
            phi = (j / minor_segs) * math.tau
            cp, sp = math.cos(phi), math.sin(phi)
            rr = major_r + minor_r * cp
            v = bm.verts.new((rr * ct, rr * st, minor_r * sp))
            ring.append(v)
        verts_grid.append(ring)
    for i in range(major_segs):
        ni = (i + 1) % major_segs
        for j in range(minor_segs):
            nj = (j + 1) % minor_segs
            bm.faces.new((verts_grid[i][j], verts_grid[ni][j], verts_grid[ni][nj], verts_grid[i][nj]))
    return add_mesh_obj(name, bm, mat, parent, loc, rot, scale, smooth=True)


def make_curved_horn(name, length=0.75, base_r=0.14, curve_angle=0.85, mat=None, parent=None, loc=(0, 0, 0), rot=(0, 0, 0), scale=(1, 1, 1)):
    """Sculpted curved Warcraft horn tapering cleanly to a sharp tip."""
    bm = bmesh.new()
    steps = 12
    segs = 12
    rings = []
    for s in range(steps + 1):
        t = s / steps
        ang = t * curve_angle
        # Curve outward along +X and forward/up along +Y/+Z
        cx = math.sin(ang) * (length / max(0.01, curve_angle))
        cy = (1.0 - math.cos(ang)) * (length / max(0.01, curve_angle)) * 0.65
        cz = t * length * 0.42
        rad = max(0.008, base_r * ((1.0 - t) ** 1.25))
        # Local tangent frame
        tx = math.cos(ang)
        ty = math.sin(ang) * 0.65
        tz = 0.42
        tvec = Vector((tx, ty, tz)).normalized()
        up = Vector((0, 0, 1)) if abs(tvec.z) < 0.9 else Vector((1, 0, 0))
        uvec = tvec.cross(up).normalized()
        vvec = tvec.cross(uvec).normalized()
        ring = []
        for k in range(segs):
            a = (k / segs) * math.tau
            pt = Vector((cx, cy, cz)) + (uvec * math.cos(a) + vvec * math.sin(a)) * rad
            ring.append(bm.verts.new(pt))
        rings.append(ring)
    for s in range(steps):
        for k in range(segs):
            nk = (k + 1) % segs
            bm.faces.new((rings[s][k], rings[s][nk], rings[s + 1][nk], rings[s + 1][k]))
    bm.faces.new(rings[0][::-1])
    bm.faces.new(rings[-1])
    return add_mesh_obj(name, bm, mat, parent, loc, rot, scale, smooth=True)


def make_empty(name, parent=None, loc=(0, 0, 0), rot=(0, 0, 0)):
    obj = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(obj)
    obj.location = loc
    obj.rotation_euler = rot
    if parent is not None:
        obj.parent = parent
    return obj


# ==================== RENDER PAIR (DIFFUSE + NORMAL) ====================

def render_diffuse_and_normal(diff_path, norm_path, camera_pitch_deg=0.0, samples=24):
    """Renders high-craft Cycles PBR Diffuse pass and mathematically exact Linear Normal pass."""
    scene = bpy.context.scene
    vl = bpy.context.view_layer

    # 1. Diffuse Pass (Rich dark-fantasy AgX / Filmic contrast)
    vl.material_override = None
    scene.cycles.samples = samples
    scene.view_settings.view_transform = "AgX" if "AgX" in [i.identifier for i in scene.view_settings.bl_rna.properties["view_transform"].enum_items] else "Filmic"
    try:
        scene.view_settings.look = "AgX - High Contrast" if scene.view_settings.view_transform == "AgX" else "Medium High Contrast"
    except Exception:
        scene.view_settings.look = "None"
    scene.view_settings.exposure = 0.25
    scene.render.filepath = diff_path
    bpy.ops.render.render(write_still=True)

    # 2. Normal Map Pass (Linear Raw, 4 samples anti-aliased, zero noise)
    vl.material_override = make_normal_override_material(camera_pitch_deg)
    scene.cycles.samples = 6
    scene.view_settings.view_transform = "Raw"
    scene.view_settings.look = "None"
    scene.view_settings.exposure = 0.0
    scene.render.filepath = norm_path
    bpy.ops.render.render(write_still=True)

    vl.material_override = None
