"""Stage 1: Build & pre-render 3D Warrior Specs (Arms/Fury/Prot 8-frame animations) + 3 Legendary Weapons + Shield with Diffuse & Normal Maps."""
import math
import os
import sys
import tempfile
import bpy
import bmesh

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
if SCRIPT_DIR not in sys.path:
    sys.path.insert(0, SCRIPT_DIR)

import render_core as rc

OUT_DIR = "/home/antigravity/sung1011/warrior-rush/assets/textures/sprites"
TMP_DIR = "/tmp/blender_stage1"
os.makedirs(TMP_DIR, exist_ok=True)
os.makedirs(OUT_DIR, exist_ok=True)


def build_warrior_rig(spec_id: str):
    """Builds a heroic Warcraft-proportion 3D top-down Warrior with articulated torso/shoulders/arms/legs/head."""
    rc.reset_scene()
    rc.setup_studio_lights(warm_boost=1.08)
    rc.setup_camera_overhead(ortho_scale=3.15, res=256)

    # Spec-specific palettes & armor silhouettes
    if spec_id == "arms":
        plate_col = (0.16, 0.19, 0.25)
        enamel_col = (0.58, 0.08, 0.10)
        trim_col = (0.86, 0.62, 0.18)
        horn_col = (0.84, 0.74, 0.54)
        eye_col = (1.0, 0.76, 0.20)
        fur_col = (0.16, 0.10, 0.07)
    elif spec_id == "fury":
        plate_col = (0.12, 0.10, 0.13)
        enamel_col = (0.72, 0.12, 0.08)
        trim_col = (0.82, 0.44, 0.14)
        horn_col = (0.64, 0.16, 0.12)
        eye_col = (1.0, 0.34, 0.08)
        fur_col = (0.10, 0.06, 0.06)
    else:  # prot
        plate_col = (0.18, 0.24, 0.34)
        enamel_col = (0.10, 0.34, 0.76)
        trim_col = (0.90, 0.76, 0.34)
        horn_col = (0.74, 0.86, 0.98)
        eye_col = (0.30, 0.88, 1.0)
        fur_col = (0.10, 0.16, 0.28)

    m_steel = rc.make_pbr_material("Steel", plate_col, metallic=0.90, roughness=0.30, bump_scale=22.0, bump_strength=0.14)
    m_enamel = rc.make_pbr_material("Enamel", enamel_col, metallic=0.58, roughness=0.32, bump_scale=18.0, bump_strength=0.10)
    m_gold = rc.make_pbr_material("Gold", trim_col, metallic=0.95, roughness=0.22, bump_scale=26.0, bump_strength=0.07)
    m_horn = rc.make_pbr_material("Horn", horn_col, metallic=0.18, roughness=0.42, bump_scale=30.0, bump_strength=0.18)
    m_spike = rc.make_pbr_material("Spike", (0.78, 0.82, 0.90), metallic=0.96, roughness=0.16, bump_scale=24.0, bump_strength=0.04)
    m_fur = rc.make_pbr_material("Fur", fur_col, metallic=0.04, roughness=0.86, bump_scale=42.0, bump_strength=0.30)
    m_eye = rc.make_pbr_material("EyeGlow", eye_col, metallic=0.1, roughness=0.2, bump_strength=0.0,
                                 emission_color=eye_col, emission_strength=4.2)

    root = rc.make_empty("WarriorRoot")
    pelvis = rc.make_empty("Pelvis", parent=root, loc=(0.0, 0.0, 0.0))

    # --- Articulated Armored Legs & Boots (clearly visible striding during Run cycle!) ---
    leg_l = rc.make_empty("LegL", parent=pelvis, loc=(0.05, 0.34, -0.35))
    rc.make_box("BootL", size=(0.56, 0.28, 0.24), bevel=0.05, mat=m_steel, parent=leg_l, loc=(0.14, 0.0, 0.0))
    rc.make_box("BootTrimL", size=(0.24, 0.30, 0.14), bevel=0.03, mat=m_gold, parent=leg_l, loc=(0.30, 0.0, 0.07))

    leg_r = rc.make_empty("LegR", parent=pelvis, loc=(0.05, -0.34, -0.35))
    rc.make_box("BootR", size=(0.56, 0.28, 0.24), bevel=0.05, mat=m_steel, parent=leg_r, loc=(0.14, 0.0, 0.0))
    rc.make_box("BootTrimR", size=(0.24, 0.30, 0.14), bevel=0.03, mat=m_gold, parent=leg_r, loc=(0.30, 0.0, 0.07))

    # --- Torso Breastplate + Back Fur Mantle ---
    torso = rc.make_empty("Torso", parent=pelvis, loc=(0.0, 0.0, 0.15))
    rc.make_sphere("ChestCore", radius=0.58, segs=26, rings=18, mat=m_steel, parent=torso,
                   loc=(0.05, 0.0, 0.0), scale=(0.94, 1.18, 0.72))
    # Armored collar gorget + chest gold chevron
    rc.make_torus("Gorget", major_r=0.46, minor_r=0.09, mat=m_gold, parent=torso,
                  loc=(0.08, 0.0, 0.22), scale=(0.96, 1.06, 0.85))
    rc.make_box("ChestPlateFront", size=(0.34, 0.62, 0.32), bevel=0.06, mat=m_enamel, parent=torso,
                loc=(0.38, 0.0, 0.06), rot=(0, math.radians(14), 0))
    # Layered wolf-fur mantle behind neck/back (rich silhouette texture)
    for k, y_off in enumerate((-0.44, -0.22, 0.0, 0.22, 0.44)):
        x_off = -0.44 + abs(y_off) * 0.16
        rc.make_sphere(f"FurTuft_{k}", radius=0.22, segs=16, rings=12, mat=m_fur, parent=torso,
                       loc=(x_off, y_off, 0.10), scale=(1.05, 0.95, 0.75))

    # --- Massive Warcraft Layered Pauldrons + Articulated Arms/Gauntlets ---
    shoulders = {}
    arms = {}
    for side_name, sgn in (("L", 1.0), ("R", -1.0)):
        sh = rc.make_empty(f"Shoulder{side_name}", parent=torso, loc=(-0.02, sgn * 0.68, 0.22))
        # Main curved pauldron dome
        rc.make_sphere(f"PauldronDome{side_name}", radius=0.44, segs=24, rings=16, mat=m_enamel, parent=sh,
                       loc=(0.0, sgn * 0.04, 0.06), scale=(1.04, 0.96, 0.76))
        # Burnished gold thick beveled rim ring
        rc.make_torus(f"PauldronRim{side_name}", major_r=0.38, minor_r=0.075, mat=m_gold, parent=sh,
                      loc=(0.0, sgn * 0.06, -0.02), rot=(sgn * math.radians(22), 0.0, 0.0))
        # Upper layered iron shoulder lame
        rc.make_sphere(f"PauldronCap{side_name}", radius=0.31, segs=20, rings=14, mat=m_steel, parent=sh,
                       loc=(-0.02, -sgn * 0.02, 0.22), scale=(0.98, 0.92, 0.56))
        # Iconic protruding Warcraft shoulder spikes
        spike_len = 0.46 if spec_id == "fury" else 0.36
        rc.make_cylinder(f"SpikeMain{side_name}", r1=0.10, r2=0.008, depth=spike_len, segs=12, bevel=0.0,
                         mat=m_spike, parent=sh, loc=(0.0, sgn * 0.44, 0.14),
                         rot=(-sgn * math.radians(78), 0.0, 0.0))
        if spec_id == "fury":
            # Berserker twin extra diagonal spikes + molten core gem
            rc.make_cylinder(f"SpikeSub{side_name}", r1=0.075, r2=0.006, depth=0.30, segs=10, bevel=0.0,
                             mat=m_spike, parent=sh, loc=(0.20, sgn * 0.34, 0.18),
                             rot=(-sgn * math.radians(65), math.radians(25), 0.0))
            rc.make_sphere(f"FuryGem{side_name}", radius=0.10, mat=m_eye, parent=sh, loc=(0.04, sgn * 0.08, 0.34))
        elif spec_id == "prot":
            # Bastion winged gold crest fin on each pauldron
            rc.make_box(f"ProtFin{side_name}", size=(0.56, 0.10, 0.24), bevel=0.03, mat=m_gold, parent=sh,
                        loc=(-0.06, sgn * 0.14, 0.28), rot=(sgn * math.radians(20), math.radians(-10), 0.0))
        else:
            # Arms riveted gold boss stud
            rc.make_sphere(f"ArmsBoss{side_name}", radius=0.11, mat=m_gold, parent=sh, loc=(0.06, sgn * 0.10, 0.32))

        # Articulated Arm + Heavy Armored Gauntlet extending forward (+X)
        arm = rc.make_empty(f"Arm{side_name}", parent=sh, loc=(0.26, sgn * 0.06, -0.14))
        rc.make_cylinder(f"Vambrace{side_name}", r1=0.15, r2=0.18, depth=0.38, segs=16, bevel=0.02,
                         mat=m_steel, parent=arm, loc=(0.14, -sgn * 0.04, 0.0), rot=(0.0, math.radians(90), -sgn * 0.22))
        rc.make_sphere(f"Gauntlet{side_name}", radius=0.20, segs=18, rings=14, mat=m_gold, parent=arm,
                       loc=(0.34, -sgn * 0.08, 0.02), scale=(1.12, 0.94, 0.86))
        rc.make_box(f"KnucklePlate{side_name}", size=(0.14, 0.22, 0.18), bevel=0.03, mat=m_steel, parent=arm,
                    loc=(0.44, -sgn * 0.08, 0.04))

        shoulders[side_name] = sh
        arms[side_name] = arm

    # --- Sculpted Heroic Greathelm + Glowing Visor + Sweeping Curved Warcraft Horns ---
    head = rc.make_empty("Head", parent=torso, loc=(0.08, 0.0, 0.44))
    rc.make_sphere("HelmDome", radius=0.45, segs=28, rings=18, mat=m_steel, parent=head,
                   loc=(0.0, 0.0, 0.05), scale=(1.06, 0.98, 0.92))
    # Heavy front face-guard brow bevel
    rc.make_box("HelmBrow", size=(0.30, 0.62, 0.26), bevel=0.05, mat=m_steel, parent=head,
                loc=(0.26, 0.0, 0.04), rot=(0, math.radians(18), 0))
    # Burnished gold T-crest ridge running cleanly from back of helm to brow
    rc.make_box("HelmCrestSpine", size=(0.82, 0.11, 0.16), bevel=0.03, mat=m_gold, parent=head,
                loc=(-0.02, 0.0, 0.40))
    rc.make_box("HelmCrestBrow", size=(0.14, 0.46, 0.14), bevel=0.03, mat=m_gold, parent=head,
                loc=(0.34, 0.0, 0.24), rot=(0, math.radians(24), 0))
    # Glowing recessed visor eye slits (angled slightly upward so clearly visible from overhead camera!)
    for sgn in (1.0, -1.0):
        rc.make_box(f"VisorEye_{sgn}", size=(0.14, 0.14, 0.07), bevel=0.015, mat=m_eye, parent=head,
                    loc=(0.39, sgn * 0.14, 0.14), rot=(sgn * math.radians(-12), math.radians(32), sgn * math.radians(-16)))

    # Sweeping 3D curved war-horns (Prot has tall crowned wings; Arms/Fury have brutal curved Viking/Warcraft horns)
    for sgn in (1.0, -1.0):
        if spec_id == "prot":
            rc.make_curved_horn(f"WingHorn_{sgn}", length=0.64, base_r=0.10, curve_angle=0.55,
                                mat=m_gold, parent=head, loc=(-0.06, sgn * 0.34, 0.20),
                                rot=(0.0, math.radians(-15), sgn * math.radians(118)))
        else:
            rc.make_curved_horn(f"WarHorn_{sgn}", length=0.76 if spec_id == "fury" else 0.68,
                                base_r=0.13, curve_angle=1.05, mat=m_horn, parent=head,
                                loc=(0.02, sgn * 0.36, 0.16),
                                rot=(sgn * math.radians(14), math.radians(-8), sgn * math.radians(72)))
            # Gold horn collar ring
            rc.make_torus(f"HornRing_{sgn}", major_r=0.13, minor_r=0.035, mat=m_gold, parent=head,
                          loc=(0.03, sgn * 0.38, 0.18), rot=(math.radians(90), 0.0, sgn * math.radians(16)))

    return {
        "root": root,
        "pelvis": pelvis,
        "torso": torso,
        "head": head,
        "leg_l": leg_l,
        "leg_r": leg_r,
        "sh_l": shoulders["L"],
        "sh_r": shoulders["R"],
        "arm_l": arms["L"],
        "arm_r": arms["R"],
    }


def apply_warrior_pose(rig, frame_idx: int):
    """8-frame heroic animation strip:
    0..1: Idle breathing (subtle stance heave & head turn)
    2..5: 4-frame Run cycle (alternating striding boots + counter-rotating torso + pumping gauntlets)
    6..7: 2-frame Heavy Attack Drive (6=coiled windup, 7=explosive cleave follow-through)
    """
    # Reset neutral
    rig["pelvis"].location = (0.0, 0.0, 0.0)
    rig["torso"].rotation_euler = (0.0, 0.0, 0.0)
    rig["torso"].scale = (1.0, 1.0, 1.0)
    rig["head"].rotation_euler = (0.0, 0.0, 0.0)
    rig["leg_l"].location = (0.05, 0.34, -0.35)
    rig["leg_r"].location = (0.05, -0.34, -0.35)
    rig["sh_l"].location = (-0.02, 0.68, 0.22)
    rig["sh_r"].location = (-0.02, -0.68, 0.22)
    rig["arm_l"].location = (0.26, 0.06, -0.14)
    rig["arm_r"].location = (0.26, -0.06, -0.14)
    rig["arm_l"].rotation_euler = (0.0, 0.0, 0.0)
    rig["arm_r"].rotation_euler = (0.0, 0.0, 0.0)

    if frame_idx == 0:
        pass
    elif frame_idx == 1:
        # Deep battle breath expand
        rig["torso"].scale = (1.03, 1.04, 1.04)
        rig["sh_l"].location = (-0.04, 0.71, 0.25)
        rig["sh_r"].location = (-0.04, -0.71, 0.25)
        rig["head"].rotation_euler = (0.0, 0.0, math.radians(4))
    elif frame_idx in (2, 3, 4, 5):
        # 4-frame dynamic striding run cycle
        phase = (frame_idx - 2) * (math.tau / 4.0)
        s = math.sin(phase)
        c = math.cos(phase)
        rig["leg_l"].location = (0.10 + s * 0.36, 0.34, -0.35)
        rig["leg_r"].location = (0.10 - s * 0.36, -0.34, -0.35)
        rig["torso"].rotation_euler = (0.0, math.radians(6), -s * math.radians(11))
        rig["head"].rotation_euler = (0.0, 0.0, s * math.radians(7))
        rig["arm_l"].location = (0.28 - s * 0.18, 0.06, -0.14)
        rig["arm_r"].location = (0.28 + s * 0.18, -0.06, -0.14)
        rig["pelvis"].location = (abs(c) * 0.04, 0.0, 0.0)
    elif frame_idx == 6:
        # Coiled heavy windup (right shoulder & torso twisted back)
        rig["torso"].rotation_euler = (0.0, math.radians(-8), math.radians(-26))
        rig["head"].rotation_euler = (0.0, 0.0, math.radians(18))
        rig["arm_r"].location = (0.12, -0.14, -0.10)
        rig["arm_l"].location = (0.38, 0.12, -0.14)
        rig["leg_l"].location = (0.28, 0.36, -0.35)
        rig["leg_r"].location = (-0.18, -0.36, -0.35)
    elif frame_idx == 7:
        # Explosive forward cleave follow-through!
        rig["pelvis"].location = (0.14, 0.0, 0.0)
        rig["torso"].rotation_euler = (0.0, math.radians(10), math.radians(28))
        rig["head"].rotation_euler = (0.0, 0.0, math.radians(-16))
        rig["arm_r"].location = (0.44, 0.08, -0.10)
        rig["arm_l"].location = (0.14, 0.14, -0.14)
        rig["leg_r"].location = (0.32, -0.34, -0.35)
        rig["leg_l"].location = (-0.16, 0.36, -0.35)


# ==================== 3D LEGENDARY WEAPONS & SHIELD ====================

def build_and_render_weapon(wid: str):
    """Renders 3D sculpted PBR weapon (grip at x = 0.18 of image width, extending +X right) + Normal Map."""
    rc.reset_scene()
    rc.setup_studio_lights(warm_boost=1.05)
    # Ortho scale 3.2 -> X spans [-1.6, +1.6]. Grip at x = 0.18 => world x = -1.6 + 0.18 * 3.2 = -1.024
    rc.setup_camera_overhead(ortho_scale=3.2, res=256)
    gx = -1.024

    m_steel = rc.make_pbr_material("WSteel", (0.64, 0.72, 0.82), metallic=0.95, roughness=0.20, bump_scale=28.0, bump_strength=0.08)
    m_dark_iron = rc.make_pbr_material("WDarkIron", (0.18, 0.17, 0.22), metallic=0.92, roughness=0.30, bump_scale=24.0, bump_strength=0.14)
    m_gold = rc.make_pbr_material("WGold", (0.90, 0.68, 0.22), metallic=0.96, roughness=0.20, bump_scale=24.0, bump_strength=0.06)
    m_leather = rc.make_pbr_material("WLeather", (0.24, 0.13, 0.08), metallic=0.05, roughness=0.72, bump_scale=36.0, bump_strength=0.22)

    if wid == "thunderfury":
        m_cyan = rc.make_pbr_material("CyanCore", (0.28, 0.92, 1.0), metallic=0.15, roughness=0.12, bump_strength=0.0,
                                      emission_color=(0.24, 0.90, 1.0), emission_strength=4.5)
        # Pommel & leather grip
        rc.make_sphere("Pommel", radius=0.13, mat=m_gold, loc=(gx - 0.34, 0.0, 0.0))
        rc.make_cylinder("Grip", r1=0.065, r2=0.072, depth=0.42, mat=m_leather, loc=(gx - 0.12, 0.0, 0.0), rot=(0, math.radians(90), 0))
        # Swept winged gold crossguard
        rc.make_box("GuardHub", size=(0.24, 0.32, 0.18), bevel=0.04, mat=m_gold, loc=(gx + 0.14, 0.0, 0.0))
        for sgn in (1.0, -1.0):
            rc.make_curved_horn(f"GuardWing_{sgn}", length=0.58, base_r=0.095, curve_angle=0.75, mat=m_gold,
                                loc=(gx + 0.16, sgn * 0.12, 0.0), rot=(0, 0, sgn * math.radians(66)))
        # Glowing faceted lightning orb suspended between twin blades
        rc.make_sphere("LightningOrb", radius=0.17, segs=12, rings=8, mat=m_cyan, loc=(gx + 0.44, 0.0, 0.02))
        rc.make_torus("OrbRing", major_r=0.22, minor_r=0.03, mat=m_gold, loc=(gx + 0.44, 0.0, 0.02), rot=(math.radians(18), math.radians(15), 0))
        # Iconic twin forked Thunderfury parallel blades tapering to sharp points!
        for sgn in (1.0, -1.0):
            bm = bmesh.new()
            v0 = bm.verts.new((gx + 0.24, sgn * 0.18, -0.05))
            v1 = bm.verts.new((gx + 0.24, sgn * 0.28, 0.0))
            v2 = bm.verts.new((gx + 0.24, sgn * 0.18, 0.05))
            v3 = bm.verts.new((gx + 0.24, sgn * 0.09, 0.0))
            v4 = bm.verts.new((gx + 1.85, sgn * 0.14, -0.04))
            v5 = bm.verts.new((gx + 1.85, sgn * 0.25, 0.0))
            v6 = bm.verts.new((gx + 1.85, sgn * 0.14, 0.04))
            v7 = bm.verts.new((gx + 1.85, sgn * 0.06, 0.0))
            tip = bm.verts.new((gx + 2.48, sgn * 0.09, 0.0))
            for a, b, c, d in [(v0, v1, v5, v4), (v1, v2, v6, v5), (v2, v3, v7, v6), (v3, v0, v4, v7)]:
                bm.faces.new((a, b, c, d))
            for a, b in [(v4, v5), (v5, v6), (v6, v7), (v7, v4)]:
                bm.faces.new((a, b, tip))
            bm.faces.new((v3, v2, v1, v0))
            rc.add_mesh_obj(f"ForkBlade_{sgn}", bm, mat=m_steel, smooth=False)
            # Glowing electric edge strip along inner blade
            rc.make_box(f"LightningStrip_{sgn}", size=(1.55, 0.035, 0.05), bevel=0.008, mat=m_cyan,
                        loc=(gx + 1.15, sgn * 0.08, 0.02))

    elif wid == "shadowmourne":
        m_void = rc.make_pbr_material("VoidCore", (0.56, 0.12, 1.0), metallic=0.20, roughness=0.16, bump_strength=0.0,
                                      emission_color=(0.52, 0.10, 1.0), emission_strength=2.2)
        m_obsidian = rc.make_pbr_material("ObsidianBlade", (0.20, 0.18, 0.30), metallic=0.95, roughness=0.20, bump_scale=22.0, bump_strength=0.14)
        rc.make_cylinder("PommelSpike", r1=0.11, r2=0.01, depth=0.30, mat=m_gold, loc=(gx - 0.36, 0.0, 0.0), rot=(0, math.radians(-90), 0))
        rc.make_cylinder("Haft", r1=0.075, r2=0.085, depth=2.15, mat=m_leather, loc=(gx + 0.72, 0.0, 0.0), rot=(0, math.radians(90), 0))
        for rx in (gx + 0.25, gx + 0.75, gx + 1.25):
            rc.make_torus(f"HaftBand_{rx}", major_r=0.095, minor_r=0.028, mat=m_gold, loc=(rx, 0.0, 0.0), rot=(0, math.radians(90), 0))
        rc.make_box("AxeHub", size=(0.56, 0.40, 0.28), bevel=0.06, mat=m_dark_iron, loc=(gx + 1.56, 0.0, 0.0))
        rc.make_torus("SoulCollar", major_r=0.17, minor_r=0.038, mat=m_gold, loc=(gx + 1.56, 0.0, 0.14))
        rc.make_sphere("SoulRune", radius=0.13, segs=12, rings=8, mat=m_void, loc=(gx + 1.56, 0.0, 0.15))
        rc.make_cylinder("TopSpike", r1=0.12, r2=0.01, depth=0.62, mat=m_steel, loc=(gx + 2.15, 0.0, 0.0), rot=(0, math.radians(90), 0))
        for sgn in (1.0, -1.0):
            bm = bmesh.new()
            pts = [
                (gx + 1.22, sgn * 0.15),
                (gx + 1.92, sgn * 0.15),
                (gx + 2.22, sgn * 0.68),
                (gx + 1.64, sgn * 0.94),
                (gx + 1.02, sgn * 0.70),
            ]
            top_v = [bm.verts.new((px, py, 0.07 if idx < 2 else 0.015)) for idx, (px, py) in enumerate(pts)]
            bot_v = [bm.verts.new((px, py, -0.07 if idx < 2 else -0.015)) for idx, (px, py) in enumerate(pts)]
            bm.faces.new(top_v if sgn > 0 else top_v[::-1])
            bm.faces.new(bot_v[::-1] if sgn > 0 else bot_v)
            for k in range(len(pts)):
                nk = (k + 1) % len(pts)
                quad = (top_v[k], top_v[nk], bot_v[nk], bot_v[k])
                bm.faces.new(quad if sgn > 0 else quad[::-1])
            rc.add_mesh_obj(f"ShadowBlade_{sgn}", bm, mat=m_obsidian, smooth=False)
            rc.make_box(f"AxeGoldTrim_{sgn}", size=(0.64, 0.12, 0.15), bevel=0.03, mat=m_gold, loc=(gx + 1.56, sgn * 0.30, 0.04))
            rc.make_box(f"AxeRune_{sgn}", size=(0.50, 0.048, 0.08), bevel=0.012, mat=m_void, loc=(gx + 1.58, sgn * 0.58, 0.04))

    elif wid == "earthshaker":
        m_lava = rc.make_pbr_material("LavaCore", (1.0, 0.28, 0.02), metallic=0.1, roughness=0.20, bump_strength=0.0,
                                      emission_color=(1.0, 0.30, 0.02), emission_strength=2.5)
        m_basalt = rc.make_pbr_material("BasaltIron", (0.22, 0.19, 0.21), metallic=0.88, roughness=0.36, bump_scale=20.0, bump_strength=0.22)
        rc.make_sphere("Pommel", radius=0.14, mat=m_gold, loc=(gx - 0.32, 0.0, 0.0))
        rc.make_cylinder("Haft", r1=0.08, r2=0.095, depth=2.10, mat=m_leather, loc=(gx + 0.72, 0.0, 0.0), rot=(0, math.radians(90), 0))
        for rx in (gx + 0.35, gx + 0.90):
            rc.make_torus(f"MaulHaftRing_{rx}", major_r=0.105, minor_r=0.028, mat=m_gold, loc=(rx, 0.0, 0.0), rot=(0, math.radians(90), 0))
        # Massive sculpted basalt-iron warhammer head with chamfered faces
        rc.make_box("MaulHead", size=(0.76, 1.38, 0.56), bevel=0.11, mat=m_basalt, loc=(gx + 1.66, 0.0, 0.0))
        # Forged gold reinforcing bands & corner rivets
        for y_off in (-0.44, 0.44):
            rc.make_box(f"MaulBand_{y_off}", size=(0.82, 0.14, 0.62), bevel=0.03, mat=m_gold, loc=(gx + 1.66, y_off, 0.0))
        # Crisp thin molten lava fissures + glowing volcanic center core (so dark iron dominates!)
        rc.make_box("LavaVein1", size=(0.085, 1.18, 0.10), bevel=0.02, mat=m_lava, loc=(gx + 1.66, 0.0, 0.26))
        rc.make_box("LavaVein2", size=(0.56, 0.085, 0.10), bevel=0.02, mat=m_lava, loc=(gx + 1.66, 0.0, 0.26))
        rc.make_sphere("LavaCenter", radius=0.16, segs=10, rings=8, mat=m_lava, loc=(gx + 1.66, 0.0, 0.28), scale=(1.0, 1.0, 0.5))
        rc.make_cylinder("TopSpike", r1=0.15, r2=0.01, depth=0.45, mat=m_gold, loc=(gx + 2.24, 0.0, 0.0), rot=(0, math.radians(90), 0))

    elif wid == "shield_prot":
        rc.setup_camera_overhead(ortho_scale=2.55, res=256)
        m_ice = rc.make_pbr_material("IceRune", (0.24, 0.88, 1.0), metallic=0.15, roughness=0.12, bump_strength=0.0,
                                     emission_color=(0.22, 0.86, 1.0), emission_strength=2.8)
        m_cobalt = rc.make_pbr_material("ShieldCobalt", (0.14, 0.34, 0.66), metallic=0.76, roughness=0.28, bump_scale=20.0, bump_strength=0.12)
        # Sculpted pointed Bulwark heater/kite shield polygon (outer gold frame + inner cobalt body)
        for nm, sc_xy, dz, mat_s in [
            ("ShieldOuter", 1.00, 0.18, m_gold),
            ("ShieldInner", 0.80, 0.23, m_cobalt),
        ]:
            bm = bmesh.new()
            pts = [
                (0.0, 0.94 * sc_xy),
                (0.76 * sc_xy, 0.62 * sc_xy),
                (0.64 * sc_xy, -0.32 * sc_xy),
                (0.0, -0.96 * sc_xy),
                (-0.64 * sc_xy, -0.32 * sc_xy),
                (-0.76 * sc_xy, 0.62 * sc_xy),
            ]
            top_v = [bm.verts.new((px, py, dz)) for px, py in pts]
            bot_v = [bm.verts.new((px, py, -0.10)) for px, py in pts]
            bm.faces.new(top_v)
            bm.faces.new(bot_v[::-1])
            for k in range(len(pts)):
                nk = (k + 1) % len(pts)
                bm.faces.new((top_v[k], top_v[nk], bot_v[nk], bot_v[k]))
            bmesh.ops.bevel(bm, geom=list(bm.edges), offset=0.04, segments=2, affect="EDGES", clamp_overlap=True)
            rc.add_mesh_obj(nm, bm, mat=mat_s, smooth=True)
        # Reinforced gold cross ribs & prominent glowing frost-diamond emblem
        rc.make_box("RibV", size=(0.14, 1.48, 0.10), bevel=0.025, mat=m_gold, loc=(0.0, 0.0, 0.25))
        rc.make_box("RibH", size=(1.12, 0.14, 0.10), bevel=0.025, mat=m_gold, loc=(0.0, 0.12, 0.25))
        rc.make_torus("BossHalo", major_r=0.26, minor_r=0.055, mat=m_gold, loc=(0.0, 0.08, 0.28))
        rc.make_box("BossDiamond", size=(0.28, 0.28, 0.16), bevel=0.04, mat=m_ice, loc=(0.0, 0.08, 0.30), rot=(0, 0, math.radians(45)))
        for sx, sy, rz in [(-0.76, 0.62, 140), (0.76, 0.62, 40), (0.0, 0.94, 90), (0.0, -0.96, -90)]:
            rc.make_cylinder(f"ShSpike_{sx}_{sy}", r1=0.095, r2=0.01, depth=0.34, mat=m_steel,
                             loc=(sx, sy, 0.08), rot=(0, math.radians(90), math.radians(rz)))

    dp = os.path.join(TMP_DIR, f"{wid}_diff.png")
    np_p = os.path.join(TMP_DIR, f"{wid}_norm.png")
    rc.render_diffuse_and_normal(dp, np_p, camera_pitch_deg=0.0, samples=24)
    print(f"Rendered weapon {wid}")


def main():
    # 1. Render all 3 Warrior specs x 8 frames (Diffuse + Normal)
    for spec_id in ("arms", "fury", "prot"):
        rig = build_warrior_rig(spec_id)
        for fi in range(8):
            apply_warrior_pose(rig, fi)
            dp = os.path.join(TMP_DIR, f"warrior_{spec_id}_{fi:02d}_diff.png")
            np_p = os.path.join(TMP_DIR, f"warrior_{spec_id}_{fi:02d}_norm.png")
            rc.render_diffuse_and_normal(dp, np_p, camera_pitch_deg=0.0, samples=22)
        print(f"Finished 8 frames for warrior_{spec_id}")

    # 2. Render all 3 Legendary Weapons + Prot Shield
    for wid in ("thunderfury", "shadowmourne", "earthshaker", "shield_prot"):
        build_and_render_weapon(wid)


if __name__ == "__main__":
    main()
