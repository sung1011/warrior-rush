"""Stage 3: Build & pre-render 55-degree 2.5D Dungeon Architecture & Props (Barrels intact/broken, Braziers intact/broken, Gothic Wall Pillars, Boss Gate Columns) with Diffuse & Normal Maps."""
import math
import os
import sys
import bpy

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
if SCRIPT_DIR not in sys.path:
    sys.path.insert(0, SCRIPT_DIR)

import render_core as rc

TMP_DIR = "/tmp/blender_stage3"
os.makedirs(TMP_DIR, exist_ok=True)
PITCH = 34.0  # 56-degree top-down 2.5D architectural angle


def render_barrel(broken=False):
    rc.reset_scene()
    rc.setup_studio_lights(warm_boost=1.08)
    rc.setup_camera_angled(ortho_scale=2.65, pitch_deg=PITCH, res=224, target_z=0.45)

    m_wood = rc.make_pbr_material("OakWood", (0.36, 0.20, 0.10), metallic=0.05, roughness=0.74, bump_scale=32.0, bump_strength=0.26)
    m_wood_in = rc.make_pbr_material("OakInner", (0.48, 0.29, 0.15), metallic=0.04, roughness=0.80, bump_scale=36.0, bump_strength=0.22)
    m_iron = rc.make_pbr_material("BarrelIron", (0.18, 0.19, 0.23), metallic=0.92, roughness=0.34, bump_scale=24.0, bump_strength=0.16)
    m_rivet = rc.make_pbr_material("BarrelRivet", (0.72, 0.62, 0.36), metallic=0.94, roughness=0.24, bump_strength=0.06)

    if not broken:
        # Bulged 3D oak barrel body + carved plank lid + 3 riveted dark-iron hoops
        rc.make_sphere("BarrelBody", radius=0.72, segs=22, rings=16, mat=m_wood, loc=(0, 0, 0.52), scale=(0.88, 0.88, 0.96))
        rc.make_cylinder("BarrelLid", r1=0.56, r2=0.56, depth=0.08, segs=20, bevel=0.015, mat=m_wood_in, loc=(0, 0, 1.12))
        for p_off in (-0.24, 0.0, 0.24):
            rc.make_box(f"LidSeam_{p_off}", size=(0.95, 0.03, 0.04), bevel=0.005, mat=m_iron, loc=(0, p_off, 1.15))
        for hz, hr in [(0.22, 0.60), (0.60, 0.65), (0.98, 0.59)]:
            rc.make_torus(f"Hoop_{hz}", major_r=hr, minor_r=0.055, mat=m_iron, loc=(0, 0, hz))
            for k in range(8):
                a = k * (math.tau / 8.0)
                rc.make_sphere(f"Rivet_{hz}_{k}", radius=0.04, segs=10, rings=8, mat=m_rivet,
                               loc=(math.cos(a) * (hr + 0.04), math.sin(a) * (hr + 0.04), hz))
        name = "prop_barrel"
    else:
        # Splintered wooden staves & bent iron hoop debris flat on floor!
        for k, (px, py, rz, sx) in enumerate([
            (-0.34, 0.16, 0.45, 0.72), (0.28, -0.22, -0.62, 0.68),
            (-0.10, -0.32, 1.25, 0.62), (0.38, 0.28, -1.10, 0.58),
            (0.02, 0.22, 0.15, 0.55), (-0.42, -0.14, 0.85, 0.50),
        ]):
            rc.make_box(f"Stave_{k}", size=(sx, 0.18, 0.07), bevel=0.015,
                        mat=(m_wood if k % 2 == 0 else m_wood_in),
                        loc=(px, py, 0.06 + (k % 3) * 0.03), rot=(0.08 * (k % 2), -0.06, rz))
        rc.make_torus("BrokenHoop1", major_r=0.52, minor_r=0.045, mat=m_iron, loc=(-0.08, 0.04, 0.09), rot=(0.14, -0.10, 0.4), scale=(1.12, 0.84, 1.0))
        name = "prop_barrel_broken"

    rc.render_diffuse_and_normal(os.path.join(TMP_DIR, f"{name}_diff.png"), os.path.join(TMP_DIR, f"{name}_norm.png"), camera_pitch_deg=PITCH, samples=22)
    print(f"Rendered {name}")


def render_brazier(broken=False):
    rc.reset_scene()
    rc.setup_studio_lights(warm_boost=1.12)
    rc.setup_camera_angled(ortho_scale=2.75, pitch_deg=PITCH, res=224, target_z=0.45)

    m_iron = rc.make_pbr_material("Br_Iron", (0.14, 0.13, 0.17), metallic=0.92, roughness=0.32, bump_scale=24.0, bump_strength=0.18)
    m_gold = rc.make_pbr_material("Br_Gold", (0.84, 0.58, 0.18), metallic=0.95, roughness=0.22, bump_strength=0.07)
    m_coal = rc.make_pbr_material("Br_Coal", (0.14, 0.06, 0.04), metallic=0.1, roughness=0.86, bump_scale=30.0, bump_strength=0.35)
    m_fire = rc.make_pbr_material("Br_Fire", (1.0, 0.22, 0.02), metallic=0.05, roughness=0.22, bump_strength=0.0,
                                  emission_color=(1.0, 0.24, 0.02), emission_strength=1.9)
    m_core = rc.make_pbr_material("Br_Core", (1.0, 0.65, 0.08), metallic=0.05, roughness=0.15, bump_strength=0.0,
                                  emission_color=(1.0, 0.62, 0.08), emission_strength=2.6)

    if not broken:
        # Heavy tripod dungeon legs + sculpted iron bowl + fiery jagged coal bed & sculpted flame
        for k in range(3):
            a = k * (math.tau / 3.0) + 0.5
            rc.make_box(f"Leg_{k}", size=(0.16, 0.16, 0.72), bevel=0.03, mat=m_iron,
                        loc=(math.cos(a) * 0.48, math.sin(a) * 0.48, 0.34), rot=(math.sin(a) * 0.25, -math.cos(a) * 0.25, a))
        rc.make_cylinder("BowlBase", r1=0.44, r2=0.72, depth=0.46, segs=16, bevel=0.03, mat=m_iron, loc=(0, 0, 0.64))
        rc.make_torus("BowlRim", major_r=0.72, minor_r=0.085, mat=m_gold, loc=(0, 0, 0.86))
        for k in range(6):
            a = k * (math.tau / 6.0)
            rc.make_cylinder(f"RimSpk_{k}", r1=0.07, r2=0.01, depth=0.26, mat=m_iron,
                             loc=(math.cos(a) * 0.82, math.sin(a) * 0.82, 0.90), rot=(math.sin(a) * 0.7, -math.cos(a) * 0.7, a))
        rc.make_sphere("EmberBed", radius=0.58, segs=20, rings=14, mat=m_fire, loc=(0, 0, 0.82), scale=(1.0, 1.0, 0.34))
        # Jagged charred coal ring around outer fire rim + bright molten flame tongues in center
        for k in range(7):
            a = k * (math.tau / 7.0) + 0.3
            rr = 0.36 + (k % 2) * 0.10
            rc.make_box(f"CoalChunk_{k}", size=(0.24, 0.20, 0.18), bevel=0.05, mat=m_coal,
                        loc=(math.cos(a) * rr, math.sin(a) * rr, 0.92), rot=(0.4 * (k % 2), 0.3, a))
        rc.make_cylinder("FlameMain", r1=0.26, r2=0.02, depth=0.68, segs=10, bevel=0.0, mat=m_core, loc=(0, 0, 1.16))
        rc.make_cylinder("FlameSub1", r1=0.18, r2=0.02, depth=0.48, segs=8, bevel=0.0, mat=m_fire, loc=(-0.18, 0.08, 1.06), rot=(0.15, -0.22, 0))
        rc.make_cylinder("FlameSub2", r1=0.16, r2=0.02, depth=0.44, segs=8, bevel=0.0, mat=m_fire, loc=(0.18, -0.06, 1.04), rot=(-0.12, 0.24, 0))
        name = "prop_brazier"
    else:
        # Toppled iron brazier + scattered dark coals
        rc.make_cylinder("BowlFallen", r1=0.42, r2=0.66, depth=0.42, segs=14, bevel=0.03, mat=m_iron, loc=(-0.10, 0.06, 0.24), rot=(0.95, 0.35, 0.5))
        rc.make_torus("RimFallen", major_r=0.66, minor_r=0.07, mat=m_gold, loc=(0.04, -0.06, 0.28), rot=(0.95, 0.35, 0.5))
        for k, (cx, cy) in enumerate([(0.34, -0.26), (0.48, -0.08), (0.18, -0.38), (-0.36, -0.22)]):
            rc.make_sphere(f"AshCoal_{k}", radius=0.11, segs=8, rings=6, mat=m_coal, loc=(cx, cy, 0.08))
        name = "prop_brazier_broken"

    rc.render_diffuse_and_normal(os.path.join(TMP_DIR, f"{name}_diff.png"), os.path.join(TMP_DIR, f"{name}_norm.png"), camera_pitch_deg=PITCH, samples=22)
    print(f"Rendered {name}")


def render_wall_pillar():
    """Carved Gothic dark stone dungeon wall column + iron sconce & glowing torch bowl."""
    rc.reset_scene()
    rc.setup_studio_lights(warm_boost=1.14)
    rc.setup_camera_angled(ortho_scale=2.95, pitch_deg=PITCH, res=224, target_z=0.78)

    m_stone = rc.make_pbr_material("P_Stone", (0.20, 0.21, 0.26), metallic=0.10, roughness=0.78, bump_scale=18.0, bump_strength=0.30)
    m_trim = rc.make_pbr_material("P_Trim", (0.30, 0.29, 0.34), metallic=0.22, roughness=0.64, bump_scale=22.0, bump_strength=0.22)
    m_iron = rc.make_pbr_material("P_Iron", (0.16, 0.15, 0.19), metallic=0.92, roughness=0.30, bump_strength=0.15)
    m_gold = rc.make_pbr_material("P_Gold", (0.86, 0.62, 0.20), metallic=0.95, roughness=0.22, bump_strength=0.06)
    m_fire = rc.make_pbr_material("P_Fire", (1.0, 0.48, 0.06), metallic=0.05, roughness=0.15, bump_strength=0.0,
                                  emission_color=(1.0, 0.50, 0.06), emission_strength=3.6)

    # Stepped carved stone plinth + fluted shaft + gothic capital + iron torch sconce on top
    rc.make_box("PlinthBase", size=(1.12, 1.12, 0.34), bevel=0.06, mat=m_trim, loc=(0, 0, 0.17))
    rc.make_box("Shaft", size=(0.82, 0.82, 1.10), bevel=0.07, mat=m_stone, loc=(0, 0, 0.84))
    rc.make_box("IronBand", size=(0.88, 0.88, 0.14), bevel=0.025, mat=m_iron, loc=(0, 0, 0.86))
    rc.make_box("Capital", size=(1.08, 1.08, 0.26), bevel=0.05, mat=m_trim, loc=(0, 0, 1.46))
    rc.make_box("GoldTrim", size=(1.12, 1.12, 0.08), bevel=0.02, mat=m_gold, loc=(0, 0, 1.56))
    # Iron torch cup + glowing flame core crowning the pillar
    rc.make_cylinder("TorchBowl", r1=0.26, r2=0.40, depth=0.26, segs=12, bevel=0.02, mat=m_iron, loc=(0, 0, 1.72))
    rc.make_sphere("TorchFlame", radius=0.30, segs=14, rings=10, mat=m_fire, loc=(0, 0, 1.88), scale=(1.0, 1.0, 1.25))

    rc.render_diffuse_and_normal(os.path.join(TMP_DIR, "prop_pillar_diff.png"), os.path.join(TMP_DIR, "prop_pillar_norm.png"), camera_pitch_deg=PITCH, samples=22)
    print("Rendered prop_pillar")


def render_arch_gate_post():
    """Massive Boss/Room Threshold Stone-and-Iron Gate Pillar with glowing rune crest."""
    rc.reset_scene()
    rc.setup_studio_lights(warm_boost=1.10)
    rc.setup_camera_angled(ortho_scale=3.40, pitch_deg=PITCH, res=256, target_z=0.92)

    m_stone = rc.make_pbr_material("G_Stone", (0.17, 0.16, 0.22), metallic=0.14, roughness=0.74, bump_scale=16.0, bump_strength=0.32)
    m_iron = rc.make_pbr_material("G_Iron", (0.14, 0.13, 0.17), metallic=0.92, roughness=0.30, bump_strength=0.16)
    m_gold = rc.make_pbr_material("G_Gold", (0.88, 0.64, 0.20), metallic=0.96, roughness=0.20, bump_strength=0.06)
    m_rune = rc.make_pbr_material("G_Rune", (1.0, 0.34, 0.14), metallic=0.1, roughness=0.15, bump_strength=0.0,
                                  emission_color=(1.0, 0.32, 0.12), emission_strength=3.2)

    # Grand fortress gate bastion post
    rc.make_box("GatePlinth", size=(1.38, 1.26, 0.42), bevel=0.07, mat=m_stone, loc=(0, 0, 0.21))
    rc.make_box("GateTower", size=(1.04, 0.96, 1.38), bevel=0.08, mat=m_stone, loc=(0, 0, 1.05))
    rc.make_box("GateTrimB", size=(1.14, 1.04, 0.16), bevel=0.03, mat=m_iron, loc=(0, 0, 0.65))
    rc.make_box("GateTrimT", size=(1.14, 1.04, 0.16), bevel=0.03, mat=m_iron, loc=(0, 0, 1.48))
    rc.make_box("GateCap", size=(1.32, 1.22, 0.26), bevel=0.06, mat=m_gold, loc=(0, 0, 1.82))
    # Glowing carved crimson-gold rune diamond on front face + forged crown finial
    rc.make_box("RuneInset", size=(0.34, 0.14, 0.34), bevel=0.03, mat=m_rune, loc=(0, -0.46, 1.08), rot=(0, math.radians(45), 0))
    rc.make_cylinder("GateSpike", r1=0.22, r2=0.02, depth=0.62, segs=8, bevel=0.0, mat=m_iron, loc=(0, 0, 2.24))

    rc.render_diffuse_and_normal(os.path.join(TMP_DIR, "prop_arch_gate_diff.png"), os.path.join(TMP_DIR, "prop_arch_gate_norm.png"), camera_pitch_deg=PITCH, samples=22)
    print("Rendered prop_arch_gate")


def main():
    render_barrel(False)
    render_barrel(True)
    render_brazier(False)
    render_brazier(True)
    render_wall_pillar()
    render_arch_gate_post()


if __name__ == "__main__":
    main()
