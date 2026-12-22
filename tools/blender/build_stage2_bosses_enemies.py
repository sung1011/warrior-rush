"""Stage 2: Build & pre-render 3 Raid Bosses (6-frame sheets) + 3 Enemies (4-frame sheets) with Cycles PBR Diffuse & Normal Maps."""
import math
import os
import sys
import bpy
import bmesh

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
if SCRIPT_DIR not in sys.path:
    sys.path.insert(0, SCRIPT_DIR)

import render_core as rc

TMP_DIR = "/tmp/blender_stage2"
os.makedirs(TMP_DIR, exist_ok=True)


# ==================== BOSS 1: IRON LORD MOGG ====================

def build_and_render_iron_lord():
    rc.reset_scene()
    rc.setup_studio_lights(warm_boost=1.12)
    rc.setup_camera_overhead(ortho_scale=4.65, res=256)

    m_iron = rc.make_pbr_material("IL_Iron", (0.12, 0.11, 0.14), metallic=0.92, roughness=0.30, bump_scale=20.0, bump_strength=0.18)
    m_crimson = rc.make_pbr_material("IL_Crim", (0.56, 0.08, 0.09), metallic=0.60, roughness=0.32, bump_scale=18.0, bump_strength=0.12)
    m_gold = rc.make_pbr_material("IL_Gold", (0.86, 0.60, 0.16), metallic=0.95, roughness=0.22, bump_scale=24.0, bump_strength=0.08)
    m_spike = rc.make_pbr_material("IL_Spike", (0.80, 0.84, 0.90), metallic=0.96, roughness=0.15, bump_strength=0.05)
    m_horn = rc.make_pbr_material("IL_Horn", (0.82, 0.70, 0.46), metallic=0.15, roughness=0.42, bump_scale=28.0, bump_strength=0.18)
    m_eye = rc.make_pbr_material("IL_Eye", (1.0, 0.65, 0.10), metallic=0.1, roughness=0.15, bump_strength=0.0,
                                 emission_color=(1.0, 0.60, 0.08), emission_strength=3.6)

    root = rc.make_empty("BossRoot")
    torso = rc.make_empty("Torso", parent=root)
    # Massive barrel dreadnought torso + crimson cape stub
    rc.make_sphere("Chest", radius=0.82, segs=28, rings=18, mat=m_iron, parent=torso, scale=(0.95, 1.24, 0.78))
    rc.make_box("ChestEmblem", size=(0.45, 0.72, 0.34), bevel=0.06, mat=m_crimson, parent=torso, loc=(0.46, 0.0, 0.08))
    rc.make_box("BackMantle", size=(0.68, 1.16, 0.22), bevel=0.05, mat=m_crimson, parent=torso, loc=(-0.72, 0.0, 0.04))
    rc.make_box("MantleTrim", size=(0.10, 1.18, 0.24), bevel=0.02, mat=m_gold, parent=torso, loc=(-1.04, 0.0, 0.05))

    # Spiked Dreadnought Pauldrons
    sh_l = rc.make_empty("ShL", parent=torso, loc=(0.0, 0.98, 0.28))
    sh_r = rc.make_empty("ShR", parent=torso, loc=(0.0, -0.98, 0.28))
    for nm, sh, sgn in (("L", sh_l, 1.0), ("R", sh_r, -1.0)):
        rc.make_sphere(f"Dome{nm}", radius=0.60, mat=m_iron, parent=sh, scale=(1.05, 0.98, 0.78))
        rc.make_torus(f"Rim{nm}", major_r=0.52, minor_r=0.095, mat=m_gold, parent=sh, loc=(0.0, sgn * 0.06, -0.02), rot=(sgn * 0.35, 0, 0))
        rc.make_sphere(f"BossPlate{nm}", radius=0.38, mat=m_gold, parent=sh, loc=(0.05, sgn * 0.04, 0.30), scale=(1.0, 0.92, 0.50))
        rc.make_cylinder(f"Spk1{nm}", r1=0.14, r2=0.01, depth=0.58, mat=m_spike, parent=sh, loc=(0.0, sgn * 0.62, 0.16), rot=(-sgn * math.radians(80), 0, 0))
        rc.make_cylinder(f"Spk2{nm}", r1=0.10, r2=0.01, depth=0.40, mat=m_spike, parent=sh, loc=(0.30, sgn * 0.44, 0.22), rot=(-sgn * math.radians(65), math.radians(24), 0))

    # Left Armored Fist & Right Brutal Flanged Iron War-Mace
    arm_l = rc.make_empty("ArmL", parent=sh_l, loc=(0.34, -0.06, -0.14))
    rc.make_sphere("FistL", radius=0.28, mat=m_iron, parent=arm_l, loc=(0.24, -0.08, 0.0))
    rc.make_cylinder("FistSpkL", r1=0.09, r2=0.01, depth=0.34, mat=m_spike, parent=arm_l, loc=(0.54, -0.08, 0.02), rot=(0, math.radians(90), 0))

    arm_r = rc.make_empty("ArmR", parent=sh_r, loc=(0.34, 0.06, -0.14))
    rc.make_sphere("FistR", radius=0.28, mat=m_gold, parent=arm_r, loc=(0.24, 0.08, 0.0))
    # Heavy War-Mace extending from right hand
    rc.make_cylinder("MaceHaft", r1=0.075, r2=0.09, depth=1.25, mat=m_iron, parent=arm_r, loc=(0.76, -0.16, 0.02), rot=(0, math.radians(90), math.radians(-22)))
    mace_head = rc.make_empty("MaceHead", parent=arm_r, loc=(1.22, -0.34, 0.05), rot=(0, 0, math.radians(-22)))
    rc.make_sphere("MaceCore", radius=0.32, mat=m_crimson, parent=mace_head)
    for k in range(6):
        a = k * (math.tau / 6.0)
        rc.make_box(f"MaceFlange_{k}", size=(0.50, 0.09, 0.24), bevel=0.02, mat=m_gold, parent=mace_head,
                    loc=(math.cos(a) * 0.14, math.sin(a) * 0.14, 0.0), rot=(0, 0, a))

    # Crowned Iron Dreadnought Helm + Sweeping Horns + Glowing Eyes
    head = rc.make_empty("Head", parent=torso, loc=(0.12, 0.0, 0.54))
    rc.make_sphere("Helm", radius=0.60, mat=m_iron, parent=head, scale=(1.08, 0.96, 0.92))
    rc.make_box("HelmSpine", size=(0.98, 0.15, 0.22), bevel=0.04, mat=m_gold, parent=head, loc=(-0.02, 0.0, 0.46))
    for sgn in (1.0, -1.0):
        rc.make_curved_horn(f"BossHorn_{sgn}", length=0.92, base_r=0.16, curve_angle=1.05, mat=m_horn, parent=head,
                            loc=(0.04, sgn * 0.46, 0.16), rot=(sgn * 0.22, -0.15, sgn * math.radians(74)))
        rc.make_box(f"BossEye_{sgn}", size=(0.18, 0.20, 0.09), bevel=0.02, mat=m_eye, parent=head,
                    loc=(0.50, sgn * 0.20, 0.18), rot=(sgn * -0.25, math.radians(34), sgn * -0.28))

    # Render 6 frames: 0..3 march, 4 windup/cast, 5 slam/enrage
    for fi in range(6):
        torso.rotation_euler = (0, 0, 0)
        torso.scale = (1, 1, 1)
        arm_r.rotation_euler = (0, 0, 0)
        arm_l.rotation_euler = (0, 0, 0)
        head.rotation_euler = (0, 0, 0)
        if fi < 4:
            s = math.sin(fi * math.tau / 4.0)
            torso.rotation_euler = (0, 0, s * math.radians(9))
            arm_r.rotation_euler = (0, 0, -s * math.radians(16))
            arm_l.rotation_euler = (0, 0, s * math.radians(14))
        elif fi == 4:
            torso.rotation_euler = (0, math.radians(-8), math.radians(-22))
            arm_r.rotation_euler = (0, 0, math.radians(-38))
            arm_l.rotation_euler = (0, 0, math.radians(24))
        else:
            torso.scale = (1.06, 1.06, 1.06)
            torso.rotation_euler = (0, math.radians(10), math.radians(24))
            arm_r.rotation_euler = (0, 0, math.radians(42))
            arm_l.rotation_euler = (0, 0, math.radians(-20))
        rc.render_diffuse_and_normal(
            os.path.join(TMP_DIR, f"boss_iron_lord_{fi:02d}_diff.png"),
            os.path.join(TMP_DIR, f"boss_iron_lord_{fi:02d}_norm.png"),
            samples=22
        )
    print("Finished boss_iron_lord (6 frames)")


# ==================== BOSS 2: FLAME WEAVER KAEL ====================

def build_and_render_flame_weaver():
    rc.reset_scene()
    rc.setup_studio_lights(warm_boost=1.18)
    rc.setup_camera_overhead(ortho_scale=4.2, res=256)

    m_robe = rc.make_pbr_material("FW_Robe", (0.52, 0.06, 0.08), metallic=0.22, roughness=0.52, bump_scale=26.0, bump_strength=0.16)
    m_gold = rc.make_pbr_material("FW_Gold", (0.94, 0.70, 0.20), metallic=0.96, roughness=0.18, bump_scale=24.0, bump_strength=0.06)
    m_obs = rc.make_pbr_material("FW_Obs", (0.14, 0.08, 0.14), metallic=0.82, roughness=0.30, bump_scale=20.0, bump_strength=0.14)
    m_fire = rc.make_pbr_material("FW_Fire", (1.0, 0.44, 0.05), metallic=0.05, roughness=0.15, bump_strength=0.0,
                                  emission_color=(1.0, 0.42, 0.04), emission_strength=3.2)

    root = rc.make_empty("FWRoot")
    torso = rc.make_empty("Torso", parent=root)
    # Flowing dark-crimson royal arcane mantle & floating spiked sun-collar
    rc.make_sphere("Body", radius=0.72, mat=m_robe, parent=torso, scale=(0.95, 1.15, 0.75))
    rc.make_box("RobeTail", size=(0.82, 1.02, 0.18), bevel=0.05, mat=m_robe, parent=torso, loc=(-0.68, 0.0, -0.05))
    rc.make_box("RobeTrim", size=(0.14, 1.06, 0.22), bevel=0.03, mat=m_gold, parent=torso, loc=(-1.04, 0.0, -0.02))
    # Floating golden arcane halo arc behind shoulders
    collar = rc.make_empty("SunCollar", parent=torso, loc=(-0.18, 0.0, 0.34))
    rc.make_torus("HaloRing", major_r=0.88, minor_r=0.075, mat=m_gold, parent=collar, scale=(0.82, 1.18, 0.80))
    for k, ang in enumerate((-1.2, -0.6, 0.0, 0.6, 1.2)):
        rc.make_cylinder(f"SunRay_{k}", r1=0.09, r2=0.01, depth=0.44, mat=m_gold, parent=collar,
                         loc=(-math.cos(ang) * 0.92, math.sin(ang) * 1.12, 0.06),
                         rot=(0, math.radians(-85), -ang))

    # Sweeping Flame-Mage Pauldrons & Staff Arms
    arm_l = rc.make_empty("ArmL", parent=torso, loc=(0.24, 0.82, 0.14))
    rc.make_sphere("ShL", radius=0.46, mat=m_obs, parent=arm_l, scale=(1.1, 0.85, 0.75))
    rc.make_torus("ShRimL", major_r=0.38, minor_r=0.06, mat=m_gold, parent=arm_l)
    rc.make_sphere("CastOrbL", radius=0.20, mat=m_fire, parent=arm_l, loc=(0.52, -0.14, 0.08))

    arm_r = rc.make_empty("ArmR", parent=torso, loc=(0.24, -0.82, 0.14))
    rc.make_sphere("ShR", radius=0.46, mat=m_obs, parent=arm_r, scale=(1.1, 0.85, 0.75))
    rc.make_torus("ShRimR", major_r=0.38, minor_r=0.06, mat=m_gold, parent=arm_r)
    # Ornate Sun-Fire Staff held forward
    rc.make_cylinder("StaffShaft", r1=0.06, r2=0.07, depth=1.65, mat=m_gold, parent=arm_r, loc=(0.68, -0.05, 0.02), rot=(0, math.radians(90), math.radians(-12)))
    rc.make_torus("StaffCrown", major_r=0.28, minor_r=0.05, mat=m_gold, parent=arm_r, loc=(1.42, -0.22, 0.05))
    rc.make_sphere("StaffSun", radius=0.19, mat=m_fire, parent=arm_r, loc=(1.42, -0.22, 0.08))

    # Crowned Hood + Blazing Fire Eyes
    head = rc.make_empty("Head", parent=torso, loc=(0.14, 0.0, 0.48))
    rc.make_sphere("Hood", radius=0.52, mat=m_robe, parent=head, scale=(1.12, 0.94, 0.88))
    rc.make_torus("CrownBand", major_r=0.46, minor_r=0.065, mat=m_gold, parent=head, loc=(0.04, 0.0, 0.22))
    for sgn in (1.0, -1.0):
        rc.make_curved_horn(f"CrownFin_{sgn}", length=0.68, base_r=0.09, curve_angle=0.65, mat=m_gold, parent=head,
                            loc=(0.08, sgn * 0.34, 0.26), rot=(0, -0.2, sgn * math.radians(95)))
        rc.make_box(f"FireEye_{sgn}", size=(0.16, 0.16, 0.08), bevel=0.02, mat=m_fire, parent=head,
                    loc=(0.45, sgn * 0.16, 0.14), rot=(0, math.radians(32), sgn * -0.25))

    for fi in range(6):
        torso.rotation_euler = (0, 0, 0)
        collar.scale = (1, 1, 1)
        arm_l.rotation_euler = (0, 0, 0)
        arm_r.rotation_euler = (0, 0, 0)
        if fi < 4:
            s = math.sin(fi * math.tau / 4.0)
            torso.rotation_euler = (0, 0, s * math.radians(7))
            collar.scale = (1.0 + 0.05 * s, 1.0 + 0.05 * s, 1.0)
            arm_l.rotation_euler = (0, 0, s * math.radians(14))
            arm_r.rotation_euler = (0, 0, -s * math.radians(12))
        elif fi == 4:
            # Dual-hand spell channel
            collar.scale = (1.10, 1.12, 1.0)
            arm_l.rotation_euler = (0, 0, math.radians(-26))
            arm_r.rotation_euler = (0, 0, math.radians(24))
        else:
            # Flame nova burst!
            collar.scale = (1.16, 1.18, 1.0)
            torso.rotation_euler = (0, 0, math.radians(14))
            arm_l.rotation_euler = (0, 0, math.radians(34))
            arm_r.rotation_euler = (0, 0, math.radians(-32))
        rc.render_diffuse_and_normal(
            os.path.join(TMP_DIR, f"boss_flame_weaver_{fi:02d}_diff.png"),
            os.path.join(TMP_DIR, f"boss_flame_weaver_{fi:02d}_norm.png"),
            samples=22
        )
    print("Finished boss_flame_weaver (6 frames)")


# ==================== BOSS 3: PATCHWERK ====================

def build_and_render_patchwerk():
    rc.reset_scene()
    rc.setup_studio_lights(warm_boost=1.0)
    rc.setup_camera_overhead(ortho_scale=4.3, res=256)

    m_flesh = rc.make_pbr_material("PW_Flesh", (0.40, 0.48, 0.30), metallic=0.06, roughness=0.66, bump_scale=18.0, bump_strength=0.28)
    m_patch = rc.make_pbr_material("PW_Patch", (0.50, 0.34, 0.24), metallic=0.05, roughness=0.72, bump_scale=24.0, bump_strength=0.26)
    m_rust = rc.make_pbr_material("PW_Rust", (0.28, 0.22, 0.20), metallic=0.86, roughness=0.45, bump_scale=26.0, bump_strength=0.22)
    m_steel = rc.make_pbr_material("PW_Steel", (0.64, 0.68, 0.72), metallic=0.92, roughness=0.26, bump_scale=24.0, bump_strength=0.14)
    m_toxic = rc.make_pbr_material("PW_Toxic", (0.34, 0.96, 0.16), metallic=0.1, roughness=0.14, bump_strength=0.0,
                                   emission_color=(0.30, 0.95, 0.12), emission_strength=3.0)

    root = rc.make_empty("PWRoot")
    torso = rc.make_empty("Torso", parent=root)
    # Hulking asymmetric stitched abomination torso
    rc.make_sphere("Belly", radius=0.94, mat=m_flesh, parent=torso, scale=(0.96, 1.22, 0.80))
    rc.make_sphere("HumpBack", radius=0.62, mat=m_patch, parent=torso, loc=(-0.38, 0.30, 0.30), scale=(1.05, 0.95, 0.85))
    # Glowing toxic cauldron/vial bolted into back-shoulder
    rc.make_cylinder("ToxicVial", r1=0.24, r2=0.24, depth=0.46, mat=m_toxic, parent=torso, loc=(-0.34, -0.36, 0.42))
    rc.make_torus("VialBand", major_r=0.25, minor_r=0.045, mat=m_rust, parent=torso, loc=(-0.34, -0.36, 0.54))
    # Heavy rusted iron stitch staples across torso
    for sx, sy in [(-0.1, 0.0), (0.18, 0.14), (0.34, -0.10), (-0.28, 0.08)]:
        rc.make_box(f"Staple_{sx}_{sy}", size=(0.24, 0.06, 0.08), bevel=0.015, mat=m_rust, parent=torso, loc=(sx, sy, 0.64), rot=(0, 0, 0.45))

    # Small hunched brutal head with glowing toxic eyes
    head = rc.make_empty("Head", parent=torso, loc=(0.36, 0.0, 0.56))
    rc.make_sphere("HeadDome", radius=0.44, mat=m_flesh, parent=head, scale=(1.04, 0.96, 0.88))
    rc.make_box("IronJaw", size=(0.26, 0.42, 0.16), bevel=0.03, mat=m_rust, parent=head, loc=(0.28, 0.0, 0.08))
    for sgn in (1.0, -1.0):
        rc.make_sphere(f"PWEye_{sgn}", radius=0.09, mat=m_toxic, parent=head, loc=(0.34, sgn * 0.14, 0.18))

    # Left Arm + Curved Rusted Meat-Hook
    arm_l = rc.make_empty("ArmL", parent=torso, loc=(0.14, 1.02, 0.16))
    rc.make_sphere("ShL", radius=0.52, mat=m_patch, parent=arm_l)
    rc.make_curved_horn("BoneSpkL", length=0.54, base_r=0.12, curve_angle=0.9, mat=m_rust, parent=arm_l, loc=(0.0, 0.38, 0.20), rot=(0, 0, math.radians(80)))
    rc.make_curved_horn("MeatHook", length=1.18, base_r=0.11, curve_angle=1.75, mat=m_steel, parent=arm_l, loc=(0.34, 0.04, 0.04), rot=(0, 0, math.radians(-18)))

    # Right Arm + Giant Notched Butcher's Cleaver!
    arm_r = rc.make_empty("ArmR", parent=torso, loc=(0.14, -1.02, 0.16))
    rc.make_sphere("ShR", radius=0.56, mat=m_flesh, parent=arm_r)
    rc.make_torus("ChainR", major_r=0.46, minor_r=0.07, mat=m_rust, parent=arm_r, rot=(0.4, 0.3, 0))
    rc.make_box("CleaverBlade", size=(1.32, 0.46, 0.09), bevel=0.025, mat=m_steel, parent=arm_r, loc=(0.86, -0.12, 0.04), rot=(0, 0, math.radians(-16)))
    rc.make_box("CleaverSpine", size=(1.30, 0.12, 0.13), bevel=0.02, mat=m_rust, parent=arm_r, loc=(0.82, -0.32, 0.06), rot=(0, 0, math.radians(-16)))

    for fi in range(6):
        torso.rotation_euler = (0, 0, 0)
        arm_l.rotation_euler = (0, 0, 0)
        arm_r.rotation_euler = (0, 0, 0)
        if fi < 4:
            s = math.sin(fi * math.tau / 4.0)
            torso.rotation_euler = (0, 0, s * math.radians(10))
            arm_r.rotation_euler = (0, 0, -s * math.radians(18))
            arm_l.rotation_euler = (0, 0, s * math.radians(18))
        elif fi == 4:
            torso.rotation_euler = (0, 0, math.radians(-24))
            arm_r.rotation_euler = (0, 0, math.radians(-42))
            arm_l.rotation_euler = (0, 0, math.radians(22))
        else:
            torso.rotation_euler = (0, 0, math.radians(26))
            arm_r.rotation_euler = (0, 0, math.radians(44))
            arm_l.rotation_euler = (0, 0, math.radians(-28))
        rc.render_diffuse_and_normal(
            os.path.join(TMP_DIR, f"boss_patchwerk_{fi:02d}_diff.png"),
            os.path.join(TMP_DIR, f"boss_patchwerk_{fi:02d}_norm.png"),
            samples=22
        )
    print("Finished boss_patchwerk (6 frames)")


# ==================== 3 REGULAR / ELITE ENEMIES (4 FRAMES EACH) ====================

def build_and_render_enemy_grunt():
    rc.reset_scene()
    rc.setup_studio_lights(warm_boost=1.05)
    rc.setup_camera_overhead(ortho_scale=2.95, res=192)

    m_skin = rc.make_pbr_material("G_Skin", (0.24, 0.52, 0.16), metallic=0.05, roughness=0.58, bump_scale=24.0, bump_strength=0.18)
    m_leather = rc.make_pbr_material("G_Lth", (0.28, 0.16, 0.09), metallic=0.08, roughness=0.72, bump_scale=30.0, bump_strength=0.22)
    m_rust = rc.make_pbr_material("G_Iron", (0.28, 0.28, 0.32), metallic=0.88, roughness=0.38, bump_scale=24.0, bump_strength=0.16)
    m_blade = rc.make_pbr_material("G_Blade", (0.72, 0.76, 0.82), metallic=0.94, roughness=0.22, bump_strength=0.08)
    m_eye = rc.make_pbr_material("G_Eye", (1.0, 0.78, 0.14), metallic=0.1, roughness=0.15, bump_strength=0.0,
                                 emission_color=(1.0, 0.72, 0.10), emission_strength=3.2)

    torso = rc.make_empty("GruntTorso")
    rc.make_sphere("Body", radius=0.48, mat=m_leather, parent=torso, scale=(0.94, 1.15, 0.74))
    rc.make_sphere("ShL", radius=0.32, mat=m_rust, parent=torso, loc=(-0.02, 0.52, 0.14))
    rc.make_sphere("ShR", radius=0.30, mat=m_skin, parent=torso, loc=(-0.02, -0.50, 0.12))
    # Pointy-eared Goblin/Orc Raider head
    head = rc.make_empty("Head", parent=torso, loc=(0.12, 0.0, 0.34))
    rc.make_sphere("Skull", radius=0.38, mat=m_skin, parent=head, scale=(1.06, 0.96, 0.88))
    rc.make_box("HelmCap", size=(0.44, 0.50, 0.24), bevel=0.06, mat=m_rust, parent=head, loc=(-0.10, 0.0, 0.22))
    for sgn in (1.0, -1.0):
        rc.make_cylinder(f"Ear_{sgn}", r1=0.09, r2=0.01, depth=0.40, mat=m_skin, parent=head, loc=(-0.04, sgn * 0.42, 0.08), rot=(-sgn * math.radians(82), 0, 0))
        rc.make_sphere(f"Eye_{sgn}", radius=0.075, mat=m_eye, parent=head, loc=(0.30, sgn * 0.13, 0.12))
    arm_r = rc.make_empty("ArmR", parent=torso, loc=(0.20, -0.48, 0.04))
    rc.make_box("Dagger", size=(0.84, 0.18, 0.06), bevel=0.015, mat=m_blade, parent=arm_r, loc=(0.46, -0.06, 0.0), rot=(0, 0, -0.20))

    for fi in range(4):
        s = math.sin(fi * math.tau / 4.0)
        torso.rotation_euler = (0, 0, s * math.radians(12))
        arm_r.rotation_euler = (0, 0, -s * math.radians(26))
        rc.render_diffuse_and_normal(
            os.path.join(TMP_DIR, f"enemy_grunt_{fi:02d}_diff.png"),
            os.path.join(TMP_DIR, f"enemy_grunt_{fi:02d}_norm.png"),
            samples=20
        )
    print("Finished enemy_grunt (4 frames)")


def build_and_render_enemy_caster():
    rc.reset_scene()
    rc.setup_studio_lights(warm_boost=1.02)
    rc.setup_camera_overhead(ortho_scale=3.0, res=192)

    m_robe = rc.make_pbr_material("C_Robe", (0.30, 0.10, 0.48), metallic=0.18, roughness=0.56, bump_scale=24.0, bump_strength=0.16)
    m_gold = rc.make_pbr_material("C_Gold", (0.86, 0.64, 0.22), metallic=0.92, roughness=0.22, bump_strength=0.06)
    m_orb = rc.make_pbr_material("C_Orb", (1.0, 0.68, 0.14), metallic=0.1, roughness=0.12, bump_strength=0.0,
                                 emission_color=(1.0, 0.62, 0.10), emission_strength=3.4)
    m_eye = rc.make_pbr_material("C_Eye", (0.84, 0.30, 1.0), metallic=0.1, roughness=0.15, bump_strength=0.0,
                                 emission_color=(0.82, 0.24, 1.0), emission_strength=3.4)

    torso = rc.make_empty("CasterTorso")
    rc.make_sphere("Mantle", radius=0.52, mat=m_robe, parent=torso, scale=(0.95, 1.12, 0.78))
    rc.make_torus("Collar", major_r=0.44, minor_r=0.065, mat=m_gold, parent=torso, loc=(0.0, 0.0, 0.18))
    # Pointed Cultist Hood
    rc.make_sphere("Hood", radius=0.40, mat=m_robe, parent=torso, loc=(0.10, 0.0, 0.36), scale=(1.15, 0.94, 0.90))
    rc.make_cylinder("HoodTip", r1=0.26, r2=0.02, depth=0.60, mat=m_robe, parent=torso, loc=(-0.38, 0.0, 0.34), rot=(0, math.radians(-84), 0))
    for sgn in (1.0, -1.0):
        rc.make_sphere(f"CEye_{sgn}", radius=0.075, mat=m_eye, parent=torso, loc=(0.42, sgn * 0.12, 0.42))
    arm_r = rc.make_empty("StaffArm", parent=torso, loc=(0.24, -0.48, 0.10))
    rc.make_cylinder("Staff", r1=0.045, r2=0.055, depth=1.05, mat=m_gold, parent=arm_r, loc=(0.42, -0.04, 0.0), rot=(0, math.radians(90), -0.15))
    rc.make_sphere("StaffOrb", radius=0.16, mat=m_orb, parent=arm_r, loc=(0.94, -0.12, 0.04))

    for fi in range(4):
        s = math.sin(fi * math.tau / 4.0)
        torso.rotation_euler = (0, 0, s * math.radians(8))
        arm_r.rotation_euler = (0, 0, s * math.radians(18))
        rc.render_diffuse_and_normal(
            os.path.join(TMP_DIR, f"enemy_caster_{fi:02d}_diff.png"),
            os.path.join(TMP_DIR, f"enemy_caster_{fi:02d}_norm.png"),
            samples=20
        )
    print("Finished enemy_caster (4 frames)")


def build_and_render_enemy_elite():
    rc.reset_scene()
    rc.setup_studio_lights(warm_boost=1.08)
    rc.setup_camera_overhead(ortho_scale=3.45, res=224)

    m_bronze = rc.make_pbr_material("E_Brz", (0.58, 0.28, 0.12), metallic=0.86, roughness=0.30, bump_scale=22.0, bump_strength=0.16)
    m_dark = rc.make_pbr_material("E_Dark", (0.14, 0.13, 0.17), metallic=0.92, roughness=0.30, bump_scale=22.0, bump_strength=0.15)
    m_spike = rc.make_pbr_material("E_Spk", (0.82, 0.85, 0.92), metallic=0.96, roughness=0.15, bump_strength=0.04)
    m_eye = rc.make_pbr_material("E_Eye", (1.0, 0.42, 0.08), metallic=0.1, roughness=0.15, bump_strength=0.0,
                                 emission_color=(1.0, 0.38, 0.06), emission_strength=3.6)

    torso = rc.make_empty("EliteTorso")
    rc.make_sphere("Chest", radius=0.66, mat=m_bronze, parent=torso, scale=(0.96, 1.22, 0.78))
    for sgn in (1.0, -1.0):
        rc.make_sphere(f"ESh_{sgn}", radius=0.46, mat=m_dark, parent=torso, loc=(0.0, sgn * 0.76, 0.20))
        rc.make_torus(f"ERim_{sgn}", major_r=0.40, minor_r=0.07, mat=m_bronze, parent=torso, loc=(0.0, sgn * 0.78, 0.14), rot=(sgn * 0.3, 0, 0))
        rc.make_cylinder(f"ESpk_{sgn}", r1=0.11, r2=0.01, depth=0.46, mat=m_spike, parent=torso, loc=(0.0, sgn * 1.20, 0.24), rot=(-sgn * math.radians(80), 0, 0))
    # Bull-horned Juggernaut helm
    rc.make_sphere("EHelm", radius=0.48, mat=m_dark, parent=torso, loc=(0.12, 0.0, 0.44))
    for sgn in (1.0, -1.0):
        rc.make_curved_horn(f"EHorn_{sgn}", length=0.64, base_r=0.12, curve_angle=0.95, mat=m_spike, parent=torso, loc=(0.14, sgn * 0.36, 0.50), rot=(0, -0.1, sgn * math.radians(70)))
        rc.make_box(f"EEye_{sgn}", size=(0.15, 0.15, 0.07), bevel=0.015, mat=m_eye, parent=torso, loc=(0.52, sgn * 0.14, 0.56), rot=(0, math.radians(30), 0))
    # Heavy Morning-star Flail
    arm_r = rc.make_empty("FlailArm", parent=torso, loc=(0.24, -0.78, 0.08))
    rc.make_cylinder("FlailHaft", r1=0.06, r2=0.07, depth=0.95, mat=m_dark, parent=arm_r, loc=(0.46, -0.06, 0.0), rot=(0, math.radians(90), -0.18))
    rc.make_sphere("FlailBall", radius=0.26, mat=m_dark, parent=arm_r, loc=(0.98, -0.16, 0.04))
    for k in range(5):
        a = k * (math.tau / 5.0)
        rc.make_cylinder(f"FlSpk_{k}", r1=0.06, r2=0.008, depth=0.22, mat=m_spike, parent=arm_r,
                         loc=(0.98 + math.cos(a) * 0.24, -0.16 + math.sin(a) * 0.24, 0.06), rot=(0, math.radians(90), a))

    for fi in range(4):
        s = math.sin(fi * math.tau / 4.0)
        torso.rotation_euler = (0, 0, s * math.radians(10))
        arm_r.rotation_euler = (0, 0, -s * math.radians(24))
        rc.render_diffuse_and_normal(
            os.path.join(TMP_DIR, f"enemy_elite_{fi:02d}_diff.png"),
            os.path.join(TMP_DIR, f"enemy_elite_{fi:02d}_norm.png"),
            samples=20
        )
    print("Finished enemy_elite (4 frames)")


def main():
    build_and_render_iron_lord()
    build_and_render_flame_weaver()
    build_and_render_patchwerk()
    build_and_render_enemy_grunt()
    build_and_render_enemy_caster()
    build_and_render_enemy_elite()


if __name__ == "__main__":
    main()
