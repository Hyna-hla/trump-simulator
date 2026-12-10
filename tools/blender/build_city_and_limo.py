import os
import sys
import math
import bpy
import bmesh
from mathutils import Vector, Matrix

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
if SCRIPT_DIR not in sys.path:
    sys.path.append(SCRIPT_DIR)

from mat_utils import (
    reset_scene,
    make_mat,
    create_empty,
    create_mesh_obj,
    bmesh_rounded_box,
    add_bevel,
    export_glb,
)

OUT_DIR = os.path.abspath(os.path.join(SCRIPT_DIR, "..", "..", "assets", "models"))


def build_lincoln_stretch_limo():
    """
    High-precision 8.8m Stretch Armored Presidential Lincoln Limousine ('The Beast') facing +Y (-> -Z in Godot).
    Features waterfall chrome grille, fender flags, 3-section stretch VIP cabin, chrome trim, alloy wheels,
    and an armed C4 bomb pack underneath the chassis!
    """
    reset_scene()

    m_paint = make_mat("LincolnBlack", (0.015, 0.017, 0.024), roughness=0.12, metallic=0.55, coat=0.95)
    m_vinyl = make_mat("LandauVinyl", (0.03, 0.032, 0.040), roughness=0.48)
    m_chrome = make_mat("LincolnChrome", (0.90, 0.92, 0.96), roughness=0.10, metallic=0.98, coat=0.4)
    m_glass = make_mat("ArmoredGlass", (0.03, 0.05, 0.09), roughness=0.05, metallic=0.35, coat=0.95)
    m_tire = make_mat("HeavyTire", (0.04, 0.04, 0.045), roughness=0.82)
    m_headlight = make_mat("HeadlightLED", (1.0, 0.97, 0.88), roughness=0.05, emission=(1.0, 0.95, 0.82), emission_strength=6.5)
    m_taillight = make_mat("LincolnTailRed", (0.95, 0.06, 0.08), roughness=0.08, emission=(0.95, 0.05, 0.06), emission_strength=5.5)
    m_flag_us = make_mat("MiniFlagRed", (0.85, 0.08, 0.10), roughness=0.45)
    m_flag_pres = make_mat("MiniFlagBlue", (0.08, 0.22, 0.65), roughness=0.45)
    m_gold = make_mat("OrnamentGold", (1.0, 0.80, 0.18), roughness=0.15, metallic=0.96)
    m_c4 = make_mat("BombPackOlive", (0.28, 0.24, 0.14), roughness=0.65)
    m_bomb_led = make_mat("BombPulseRed", (1.0, 0.06, 0.04), roughness=0.05, emission=(1.0, 0.05, 0.03), emission_strength=14.0)

    root = create_empty("LincolnLimoRoot")

    # 1. Lower Sculpted Stretch Bodywork (8.6m long, X: 2.16m wide, Z: 0.34..1.16m)
    bm_body = bmesh_rounded_box(2.14, 8.60, 0.82, bevel_w=0.09, bevel_seg=3, center=(0.0, 0.0, 0.75))
    create_mesh_obj("LimoLowerBody", bm_body, m_paint, parent=root)

    # Raised Center Hood Sculpt (+Y front: Y = 2.0..4.25)
    bm_hood = bmesh_rounded_box(1.48, 2.15, 0.10, bevel_w=0.04, bevel_seg=2, center=(0.0, 3.10, 1.18))
    create_mesh_obj("HoodPowerBulge", bm_hood, m_paint, parent=root)

    # 2. Stretch VIP Passenger Greenhouse Cabin (Y = -2.85 .. +1.95, Z = 1.14 .. 1.78)
    bm_cab = bmesh_rounded_box(1.86, 4.85, 0.66, bevel_w=0.11, bevel_seg=3, center=(0.0, -0.45, 1.46))
    create_mesh_obj("StretchCabinGlass", bm_cab, m_glass, parent=root)

    # Roof Cap + Chrome Roof Rails
    bm_roof = bmesh_rounded_box(1.78, 4.65, 0.09, bevel_w=0.03, bevel_seg=2, center=(0.0, -0.45, 1.80))
    create_mesh_obj("StretchRoof", bm_roof, m_vinyl, parent=root)

    # Chrome Window Pillar Dividers & Side Rocker Trim (proudly offset +/-0.025m outside cabin/body!)
    for sx, s_lbl in ((-1.0, "L"), (1.0, "R")):
        bm_rocker = bmesh_rounded_box(0.04, 6.20, 0.07, bevel_w=0.01, bevel_seg=1, center=(sx * 1.085, 0.0, 0.44))
        create_mesh_obj(f"ChromeRocker_{s_lbl}", bm_rocker, m_chrome, parent=root)

        bm_belt = bmesh_rounded_box(0.035, 8.40, 0.04, bevel_w=0.008, bevel_seg=1, center=(sx * 1.085, 0.0, 1.12))
        create_mesh_obj(f"ChromeBeltline_{s_lbl}", bm_belt, m_chrome, parent=root)

        for p_idx, py in enumerate((-1.85, -0.55, 0.75)):
            bm_pil = bmesh_rounded_box(0.04, 0.18, 0.62, bevel_w=0.01, bevel_seg=1, center=(sx * 0.945, py, 1.46))
            create_mesh_obj(f"CabinPillar_{s_lbl}_{p_idx}", bm_pil, m_paint, parent=root)

            bm_hdl = bmesh_rounded_box(0.045, 0.22, 0.04, bevel_w=0.008, bevel_seg=1, center=(sx * 1.09, py - 0.45, 1.00))
            create_mesh_obj(f"DoorHandle_{s_lbl}_{p_idx}", bm_hdl, m_chrome, parent=root)

    # 3. Signature Lincoln Chrome Waterfall Grille, Hood Star Ornament, Quad Headlights & Bumpers!
    bm_grille = bmesh_rounded_box(1.12, 0.09, 0.50, bevel_w=0.02, bevel_seg=2, center=(0.0, 4.31, 0.80))
    create_mesh_obj("WaterfallGrille", bm_grille, m_chrome, parent=root)

    # Lincoln Star Hood Ornament at front tip
    bm_star = bmesh_rounded_box(0.04, 0.04, 0.14, bevel_w=0.008, bevel_seg=1, center=(0.0, 4.22, 1.26))
    create_mesh_obj("LincolnHoodStar", bm_star, m_gold, parent=root)

    for sx, s_lbl in ((-1.0, "L"), (1.0, "R")):
        bm_hl = bmesh_rounded_box(0.38, 0.08, 0.19, bevel_w=0.015, bevel_seg=2, center=(sx * 0.80, 4.30, 0.86))
        create_mesh_obj(f"Headlight_{s_lbl}", bm_hl, m_headlight, parent=root)

        # Front Fender Presidential Flagstaffs!
        bm_pole = bmesh.new()
        bmesh.ops.create_cone(bm_pole, cap_ends=True, segments=12, radius1=0.018, radius2=0.012, depth=0.52)
        bmesh.ops.translate(bm_pole, vec=(sx * 0.95, 4.05, 1.40), verts=bm_pole.verts)
        create_mesh_obj(f"FenderPole_{s_lbl}", bm_pole, m_chrome, parent=root)

        bm_flg = bmesh_rounded_box(0.025, 0.30, 0.19, bevel_w=0.004, bevel_seg=1, center=(sx * 0.95, 3.88, 1.54))
        create_mesh_obj(f"FenderFlag_{s_lbl}", bm_flg, m_flag_us if sx < 0 else m_flag_pres, parent=root)

    # Front & Rear Chrome-Trimmed Armored Bumpers + Full-Width Lincoln Taillight Bar
    bm_fbmp = bmesh_rounded_box(2.20, 0.24, 0.26, bevel_w=0.04, bevel_seg=2, center=(0.0, 4.34, 0.48))
    create_mesh_obj("FrontBumper", bm_fbmp, m_chrome, parent=root)

    bm_rbmp = bmesh_rounded_box(2.20, 0.24, 0.26, bevel_w=0.04, bevel_seg=2, center=(0.0, -4.34, 0.48))
    create_mesh_obj("RearBumper", bm_rbmp, m_chrome, parent=root)

    bm_tail = bmesh_rounded_box(1.96, 0.08, 0.16, bevel_w=0.015, bevel_seg=2, center=(0.0, -4.31, 0.86))
    create_mesh_obj("FullWidthTaillight", bm_tail, m_taillight, parent=root)

    # 4. Heavy Duty Run-Flat Tires + Chrome Multi-Spoke Rims
    for sx, s_lbl in ((-1.02, "L"), (1.02, "R")):
        for wy, w_lbl in ((2.95, "F"), (-2.95, "R")):
            w_piv = create_empty(f"Wheel_{w_lbl}{s_lbl}", (sx, wy, 0.42), parent=root)
            bm_t = bmesh.new()
            bmesh.ops.create_cone(bm_t, cap_ends=True, segments=28, radius1=0.42, radius2=0.42, depth=0.30)
            bmesh.ops.rotate(bm_t, cent=(0, 0, 0), matrix=Matrix.Rotation(math.pi * 0.5, 3, "Y"), verts=bm_t.verts)
            create_mesh_obj(f"TireMesh_{w_lbl}{s_lbl}", bm_t, m_tire, parent=w_piv)

            bm_rim = bmesh.new()
            bmesh.ops.create_cone(bm_rim, cap_ends=True, segments=24, radius1=0.27, radius2=0.27, depth=0.33)
            bmesh.ops.rotate(bm_rim, cent=(0, 0, 0), matrix=Matrix.Rotation(math.pi * 0.5, 3, "Y"), verts=bm_rim.verts)
            create_mesh_obj(f"ChromeRim_{w_lbl}{s_lbl}", bm_rim, m_chrome, parent=w_piv)

    # 5. Armed Under-Chassis C4 Time-Bomb Pack + Pulsing Red Beacon!
    bomb_grp = create_empty("UnderbodyBomb", (0.0, 0.0, 0.24), parent=root)
    bm_c4 = bmesh_rounded_box(0.95, 1.15, 0.18, bevel_w=0.02, bevel_seg=2, center=(0.0, 0.0, 0.0))
    create_mesh_obj("C4ChargePack", bm_c4, m_c4, parent=bomb_grp)
    for bx in (-0.52, 0.52):
        bm_led = bmesh.new()
        bmesh.ops.create_uvsphere(bm_led, u_segments=14, v_segments=10, radius=0.11)
        bmesh.ops.translate(bm_led, vec=(bx, 0.0, -0.04), verts=bm_led.verts)
        create_mesh_obj(f"BombBeacon_{'L' if bx < 0 else 'R'}", bm_led, m_bomb_led, parent=bomb_grp)

    export_glb(os.path.join(OUT_DIR, "limo_lincoln.glb"))


def _add_sidewalk_plinth(root, size_xy=22.0):
    m_curb = make_mat("CityCurb", (0.58, 0.59, 0.62), roughness=0.52)
    m_walk = make_mat("PromenadeStone", (0.74, 0.72, 0.67), roughness=0.58)
    # Outer curb frame (Z: 0.0 -> 0.18) + inner sidewalk deck (Z: 0.185) -> zero coplanarity!
    bm_c = bmesh_rounded_box(size_xy, size_xy, 0.18, bevel_w=0.04, bevel_seg=2, center=(0.0, 0.0, 0.09))
    create_mesh_obj("BlockCurbBase", bm_c, m_curb, parent=root)
    bm_w = bmesh_rounded_box(size_xy - 0.7, size_xy - 0.7, 0.04, bevel_w=0.01, bevel_seg=1, center=(0.0, 0.0, 0.19))
    create_mesh_obj("BlockSidewalkTop", bm_w, m_walk, parent=root)


def build_city_blocks():
    """
    4 Hole.io-style Detailed Non-Coplanar 22m x 22m City Block Modules:
      1. bldg_glass_tower.glb (Height 19.5m skyscraper + rooftop helipad, sniper perch Z=19.7m)
      2. bldg_neoclassical.glb (Height 11.5m limestone building + rooftop parapet, sniper perch Z=11.7m)
      3. bldg_alley_complex.glb (Twin 14.0m buildings split by a 5.6m walkable secret shortcut back-alley!)
      4. bldg_park_block.glb (22m x 22m cross-path cherry-blossom & oak pocket park!)
    """
    # --- 1. Modern Sapphire Glass Skyscraper (19.5m tall) ---
    reset_scene()
    root1 = create_empty("GlassTowerRoot")
    _add_sidewalk_plinth(root1, 22.0)

    m_steel = make_mat("TowerChampagneSteel", (0.76, 0.74, 0.68), roughness=0.28, metallic=0.78)
    m_glass = make_mat("TowerSapphireGlass", (0.09, 0.24, 0.44), roughness=0.08, metallic=0.55, coat=0.85)
    m_roof = make_mat("HelipadAsphalt", (0.16, 0.18, 0.21), roughness=0.72)
    m_yellow = make_mat("HelipadMark", (0.96, 0.78, 0.18), roughness=0.40)

    bm_core = bmesh_rounded_box(16.6, 16.6, 19.3, bevel_w=0.12, bevel_seg=2, center=(0.0, 0.0, 9.85))
    create_mesh_obj("SkyscraperGlassCore", bm_core, m_glass, parent=root1)

    # Corner & Mullion Steel Pillars + Floor Spandrel Rings (+0.12m proud of glass -> zero Z-fighting!)
    for fz in (0.9, 4.8, 8.8, 12.8, 16.8, 19.4):
        bm_band = bmesh_rounded_box(17.0, 17.0, 0.42, bevel_w=0.03, bevel_seg=2, center=(0.0, 0.0, fz))
        create_mesh_obj(f"FloorSpandrel_{fz}", bm_band, m_steel, parent=root1)

    for cx in (-8.35, -2.8, 2.8, 8.35):
        for cy in (-8.35, 8.35):
            bm_m1 = bmesh_rounded_box(0.45, 0.45, 19.4, bevel_w=0.03, bevel_seg=1, center=(cx, cy, 9.88))
            create_mesh_obj(f"MullionFB_{cx}_{cy}", bm_m1, m_steel, parent=root1)
            bm_m2 = bmesh_rounded_box(0.45, 0.45, 19.4, bevel_w=0.03, bevel_seg=1, center=(cy, cx, 9.88))
            create_mesh_obj(f"MullionLR_{cy}_{cx}", bm_m2, m_steel, parent=root1)

    # Rooftop Deck + Helipad Circle + HVAC Units
    bm_rdeck = bmesh_rounded_box(16.0, 16.0, 0.16, bevel_w=0.02, bevel_seg=1, center=(0.0, 0.0, 19.62))
    create_mesh_obj("RoofDeck", bm_rdeck, m_roof, parent=root1)

    bm_hpad = bmesh.new()
    bmesh.ops.create_cone(bm_hpad, cap_ends=True, segments=36, radius1=4.5, radius2=4.5, depth=0.06)
    bmesh.ops.translate(bm_hpad, vec=(0.0, 0.0, 19.74), verts=bm_hpad.verts)
    create_mesh_obj("HelipadDisc", bm_hpad, m_yellow, parent=root1)

    bm_hvac = bmesh_rounded_box(2.8, 2.2, 1.4, bevel_w=0.05, bevel_seg=2, center=(-5.4, -5.4, 20.4))
    create_mesh_obj("RoofHVAC", bm_hvac, m_steel, parent=root1)

    export_glb(os.path.join(OUT_DIR, "bldg_glass_tower.glb"))

    # --- 2. Neoclassical Mid-Rise Executive Building (11.5m tall) ---
    reset_scene()
    root2 = create_empty("NeoclassicalBldgRoot")
    _add_sidewalk_plinth(root2, 22.0)

    m_stone = make_mat("LimestoneWall", (0.89, 0.86, 0.79), roughness=0.46)
    m_trim = make_mat("LimestoneCornice", (0.78, 0.74, 0.67), roughness=0.50)
    m_win = make_mat("ExecDarkWin", (0.08, 0.13, 0.21), roughness=0.10, metallic=0.40, coat=0.75)
    m_awning = make_mat("HotelAwningRed", (0.76, 0.08, 0.10), roughness=0.52)

    bm_b2 = bmesh_rounded_box(17.2, 17.2, 11.3, bevel_w=0.08, bevel_seg=2, center=(0.0, 0.0, 5.85))
    create_mesh_obj("LimestoneBody", bm_b2, m_stone, parent=root2)

    bm_c2 = bmesh_rounded_box(18.0, 18.0, 0.68, bevel_w=0.05, bevel_seg=2, center=(0.0, 0.0, 11.65))
    create_mesh_obj("RoofCornice", bm_c2, m_trim, parent=root2)

    # Windows & Storefront Awnings on all 4 facades (+0.08m proud!)
    for w_off in (-5.2, 0.0, 5.2):
        for wz in (3.6, 8.2):
            for side in (-1.0, 1.0):
                bm_wy = bmesh_rounded_box(2.2, 0.12, 2.5, bevel_w=0.02, bevel_seg=1, center=(w_off, side * 8.66, wz))
                create_mesh_obj(f"WinNS_{w_off}_{wz}_{side}", bm_wy, m_win, parent=root2)
                bm_wx = bmesh_rounded_box(0.12, 2.2, 2.5, bevel_w=0.02, bevel_seg=1, center=(side * 8.66, w_off, wz))
                create_mesh_obj(f"WinEW_{w_off}_{wz}_{side}", bm_wx, m_win, parent=root2)

        for side in (-1.0, 1.0):
            bm_aw = bmesh_rounded_box(2.6, 0.85, 0.45, bevel_w=0.04, bevel_seg=2, center=(w_off, side * 9.0, 2.15))
            create_mesh_obj(f"Awning_{w_off}_{side}", bm_aw, m_awning, parent=root2)

    export_glb(os.path.join(OUT_DIR, "bldg_neoclassical.glb"))

    # --- 3. Twin Buildings with Walkable 5.8m Shortcut Back-Alley! (Height 14.0m) ---
    reset_scene()
    root3 = create_empty("AlleyComplexRoot")
    _add_sidewalk_plinth(root3, 22.0)

    m_brick = make_mat("TerracottaBrick", (0.64, 0.28, 0.20), roughness=0.58)
    m_sand = make_mat("WarmSandstone", (0.82, 0.72, 0.56), roughness=0.52)
    m_dark_w = make_mat("AlleyWin", (0.09, 0.14, 0.20), roughness=0.12, coat=0.7)
    m_alley = make_mat("AlleyPaving", (0.24, 0.25, 0.28), roughness=0.72)

    # Central shortcut alley runner along Y (X in [-2.8, +2.8], Z = 0.22m)
    bm_apath = bmesh_rounded_box(5.6, 21.8, 0.04, bevel_w=0.01, bevel_seg=1, center=(0.0, 0.0, 0.225))
    create_mesh_obj("ShortcutAlleyFloor", bm_apath, m_alley, parent=root3)

    # Left Building (X = -6.6, width 6.8m) & Right Building (X = +6.6, width 6.8m)
    for sx, b_mat, h_b in ((-6.6, m_brick, 14.2), (6.6, m_sand, 13.0)):
        bm_tw = bmesh_rounded_box(6.8, 17.6, h_b, bevel_w=0.08, bevel_seg=2, center=(sx, 0.0, h_b * 0.5 + 0.2))
        create_mesh_obj(f"TwinTower_{'L' if sx < 0 else 'R'}", bm_tw, b_mat, parent=root3)
        bm_tc = bmesh_rounded_box(7.2, 18.0, 0.48, bevel_w=0.04, bevel_seg=2, center=(sx, 0.0, h_b + 0.35))
        create_mesh_obj(f"TwinCap_{'L' if sx < 0 else 'R'}", bm_tc, m_alley, parent=root3)

        for wy in (-5.5, 0.0, 5.5):
            for wz in (4.0, 8.8):
                bm_w = bmesh_rounded_box(0.12, 2.1, 2.2, bevel_w=0.02, bevel_seg=1, center=(sx + (3.46 if sx > 0 else -3.46), wy, wz))
                create_mesh_obj(f"OuterW_{sx}_{wy}_{wz}", bm_w, m_dark_w, parent=root3)

    export_glb(os.path.join(OUT_DIR, "bldg_alley_complex.glb"))

    # --- 4. Urban Cherry-Blossom & Oak Pocket Park Block (22m x 22m open shortcut plaza!) ---
    reset_scene()
    root4 = create_empty("ParkBlockRoot")
    _add_sidewalk_plinth(root4, 22.0)

    m_turf = make_mat("ParkEmeraldLawn", (0.12, 0.38, 0.14), roughness=0.84)
    m_trunk = make_mat("ParkTrunk", (0.25, 0.15, 0.09), roughness=0.85)
    m_pink = make_mat("CherryPink", (0.95, 0.64, 0.74), roughness=0.70)
    m_green = make_mat("OakGreen", (0.14, 0.42, 0.16), roughness=0.75)
    m_gold = make_mat("ParkStatueGold", (1.0, 0.78, 0.18), roughness=0.16, metallic=0.95)

    # 4 Lawn Quadrants leaving a wide 5.2m Cross (+) Stone Walkway through center!
    for qx in (-6.2, 6.2):
        for qy in (-6.2, 6.2):
            bm_q = bmesh_rounded_box(7.2, 7.2, 0.08, bevel_w=0.03, bevel_seg=1, center=(qx, qy, 0.24))
            create_mesh_obj(f"LawnQuad_{qx}_{qy}", bm_q, m_turf, parent=root4)

            # Organic Tree on each quadrant
            bm_tr = bmesh.new()
            bmesh.ops.create_cone(bm_tr, cap_ends=True, segments=12, radius1=0.28, radius2=0.16, depth=2.2)
            bmesh.ops.translate(bm_tr, vec=(qx, qy, 1.32), verts=bm_tr.verts)
            create_mesh_obj(f"QuadTrunk_{qx}_{qy}", bm_tr, m_trunk, parent=root4)

            t_mat = m_pink if (qx * qy > 0) else m_green
            for p_i, (ox, oy, oz, rad) in enumerate([(0, 0, 3.3, 1.35), (-0.75, 0.4, 2.85, 1.0), (0.75, -0.4, 2.9, 1.05)]):
                bm_lf = bmesh.new()
                bmesh.ops.create_icosphere(bm_lf, subdivisions=2, radius=rad)
                bmesh.ops.translate(bm_lf, vec=(qx + ox, qy + oy, oz), verts=bm_lf.verts)
                create_mesh_obj(f"QuadCrown_{qx}_{qy}_{p_i}", bm_lf, t_mat, parent=root4)

    # Center Golden Eagle / Globe Pedestal (radius 1.1m -> easy to walk around)
    bm_ped = bmesh.new()
    bmesh.ops.create_cone(bm_ped, cap_ends=True, segments=24, radius1=0.95, radius2=0.75, depth=1.2)
    bmesh.ops.translate(bm_ped, vec=(0.0, 0.0, 0.80), verts=bm_ped.verts)
    create_mesh_obj("CenterPedestal", bm_ped, m_gold, parent=root4)

    export_glb(os.path.join(OUT_DIR, "bldg_park_block.glb"))


def build_street_traps():
    """
    Randomized Street Traps:
      1. trap_landmine.glb (Tactical Proximity Landmine with glowing red sensor dome)
      2. trap_spikes.glb (Steel Armor-Piercing Road Spike Strip)
      3. trap_laser_gate.glb (Twin Tactical Pylons with 3 Horizontal Red Laser Tripwires)
      4. trap_barrels.glb (Cluster of 3 High-Explosive Red Hazard Drums)
    """
    # 1. Proximity Landmine
    reset_scene()
    m_mine = make_mat("MineDarkOlive", (0.14, 0.16, 0.13), roughness=0.48, metallic=0.65)
    m_haz = make_mat("HazardYellow", (0.96, 0.74, 0.08), roughness=0.38)
    m_red = make_mat("MineSensorRed", (1.0, 0.08, 0.06), roughness=0.06, emission=(1.0, 0.06, 0.04), emission_strength=10.0)
    r_m = create_empty("LandmineRoot")

    bm_mb = bmesh.new()
    bmesh.ops.create_cone(bm_mb, cap_ends=True, segments=16, radius1=0.88, radius2=0.68, depth=0.22)
    bmesh.ops.translate(bm_mb, vec=(0.0, 0.0, 0.11), verts=bm_mb.verts)
    create_mesh_obj("MineCasing", bm_mb, m_mine, parent=r_m)

    bm_mring = bmesh.new()
    bmesh.ops.create_cone(bm_mring, cap_ends=True, segments=16, radius1=0.52, radius2=0.46, depth=0.06)
    bmesh.ops.translate(bm_mring, vec=(0.0, 0.0, 0.24), verts=bm_mring.verts)
    create_mesh_obj("MineHazardRing", bm_mring, m_haz, parent=r_m)

    bm_mdome = bmesh.new()
    bmesh.ops.create_uvsphere(bm_mdome, u_segments=18, v_segments=12, radius=0.24)
    bmesh.ops.scale(bm_mdome, vec=(1.0, 1.0, 0.55), verts=bm_mdome.verts)
    bmesh.ops.translate(bm_mdome, vec=(0.0, 0.0, 0.28), verts=bm_mdome.verts)
    create_mesh_obj("MineBlinkDome", bm_mdome, m_red, parent=r_m)
    export_glb(os.path.join(OUT_DIR, "trap_landmine.glb"))

    # 2. Street Spike Strip
    reset_scene()
    m_base = make_mat("SpikeBaseYellow", (0.92, 0.68, 0.08), roughness=0.45, metallic=0.3)
    m_spike = make_mat("SteelSpike", (0.85, 0.88, 0.94), roughness=0.14, metallic=0.96)
    r_s = create_empty("SpikeStripRoot")

    bm_sb = bmesh_rounded_box(5.4, 0.72, 0.14, bevel_w=0.02, bevel_seg=2, center=(0.0, 0.0, 0.07))
    create_mesh_obj("SpikeBeam", bm_sb, m_base, parent=r_s)
    for i in range(13):
        sx = -2.4 + i * 0.40
        for sy in (-0.18, 0.18):
            bm_sp = bmesh.new()
            bmesh.ops.create_cone(bm_sp, cap_ends=True, segments=10, radius1=0.075, radius2=0.004, depth=0.46)
            bmesh.ops.translate(bm_sp, vec=(sx, sy, 0.35), verts=bm_sp.verts)
            create_mesh_obj(f"Tooth_{i}_{sy}", bm_sp, m_spike, parent=r_s)
    export_glb(os.path.join(OUT_DIR, "trap_spikes.glb"))

    # 3. Laser Tripwire Gate
    reset_scene()
    m_pylon = make_mat("PylonDark", (0.12, 0.14, 0.18), roughness=0.35, metallic=0.82)
    m_beam = make_mat("TripwireLaser", (1.0, 0.08, 0.10), roughness=0.05, emission=(1.0, 0.06, 0.08), emission_strength=12.0)
    r_l = create_empty("LaserGateRoot")

    for sx in (-2.5, 2.5):
        bm_py = bmesh_rounded_box(0.32, 0.32, 1.85, bevel_w=0.03, bevel_seg=2, center=(sx, 0.0, 0.925))
        create_mesh_obj(f"LaserPylon_{'L' if sx < 0 else 'R'}", bm_py, m_pylon, parent=r_l)
    for bz in (0.45, 0.98, 1.50):
        bm_lb = bmesh.new()
        bmesh.ops.create_cone(bm_lb, cap_ends=True, segments=12, radius1=0.032, radius2=0.032, depth=4.8)
        bmesh.ops.rotate(bm_lb, cent=(0, 0, 0), matrix=Matrix.Rotation(math.pi * 0.5, 3, "Y"), verts=bm_lb.verts)
        bmesh.ops.translate(bm_lb, vec=(0.0, 0.0, bz), verts=bm_lb.verts)
        create_mesh_obj(f"LaserBeam_{bz}", bm_lb, m_beam, parent=r_l)
    export_glb(os.path.join(OUT_DIR, "trap_laser_gate.glb"))

    # 4. Explosive Fuel Barrels Cluster
    reset_scene()
    m_drum = make_mat("ExplosiveDrumRed", (0.86, 0.10, 0.08), roughness=0.36, metallic=0.45)
    m_band = make_mat("DrumWarnGold", (0.98, 0.78, 0.12), roughness=0.35)
    r_b = create_empty("BarrelsRoot")

    offsets = [(-0.52, -0.32), (0.52, -0.32), (0.0, 0.52)]
    for idx, (bx, by) in enumerate(offsets):
        bm_d = bmesh.new()
        bmesh.ops.create_cone(bm_d, cap_ends=True, segments=24, radius1=0.44, radius2=0.44, depth=1.18)
        bmesh.ops.translate(bm_d, vec=(bx, by, 0.59), verts=bm_d.verts)
        create_mesh_obj(f"FuelDrum_{idx}", bm_d, m_drum, parent=r_b)

        bm_rg = bmesh.new()
        bmesh.ops.create_cone(bm_rg, cap_ends=True, segments=24, radius1=0.46, radius2=0.46, depth=0.18)
        bmesh.ops.translate(bm_rg, vec=(bx, by, 0.62), verts=bm_rg.verts)
        create_mesh_obj(f"DrumStripe_{idx}", bm_rg, m_band, parent=r_b)
    export_glb(os.path.join(OUT_DIR, "trap_barrels.glb"))


if __name__ == "__main__":
    build_lincoln_stretch_limo()
    build_city_blocks()
    build_street_traps()
