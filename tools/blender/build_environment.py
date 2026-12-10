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
    bmesh_capsule_limb,
    add_bevel,
    export_glb,
)

OUT_DIR = os.path.abspath(os.path.join(SCRIPT_DIR, "..", "..", "assets", "models"))


def add_organic_tree(parent, name_prefix, pos_xyz, m_trunk, canopy_mats, scale_s=1.0):
    """Lush deciduous oak / cherry-blossom tree with branching trunk & 8 organic foliage clusters."""
    t_grp = create_empty(name_prefix, pos_xyz, parent=parent)
    # Main trunk + 2 upper branches
    bm_tr = bmesh.new()
    bmesh.ops.create_cone(bm_tr, cap_ends=True, segments=14, radius1=0.36 * scale_s, radius2=0.20 * scale_s, depth=2.6 * scale_s)
    bmesh.ops.translate(bm_tr, vec=(0.0, 0.0, 1.3 * scale_s), verts=bm_tr.verts)
    create_mesh_obj(name_prefix + "_Trunk", bm_tr, m_trunk, parent=t_grp)

    for b_side in (-1.0, 1.0):
        bm_br = bmesh.new()
        bmesh.ops.create_cone(bm_br, cap_ends=True, segments=10, radius1=0.14 * scale_s, radius2=0.08 * scale_s, depth=1.4 * scale_s)
        bmesh.ops.rotate(bm_br, cent=(0, 0, 0), matrix=Matrix.Rotation(b_side * 0.55, 3, "Y"), verts=bm_br.verts)
        bmesh.ops.translate(bm_br, vec=(b_side * 0.42 * scale_s, 0.0, 2.55 * scale_s), verts=bm_br.verts)
        create_mesh_obj(f"{name_prefix}_Br_{'L' if b_side < 0 else 'R'}", bm_br, m_trunk, parent=t_grp)

    # 7 organic icosphere foliage puffs
    puff_offsets = [
        (0.0, 0.0, 4.15, 1.65, 0),
        (-1.05, 0.35, 3.45, 1.28, 1),
        (1.08, -0.30, 3.50, 1.32, 0),
        (-0.45, -0.98, 3.55, 1.22, 1),
        (0.52, 0.95, 3.60, 1.25, 0),
        (-0.65, 0.55, 4.65, 1.12, 1),
        (0.68, -0.45, 4.60, 1.15, 0),
    ]
    for p_i, ( ox, oy, oz, rad, m_idx ) in enumerate(puff_offsets):
        bm_lf = bmesh.new()
        bmesh.ops.create_icosphere(bm_lf, subdivisions=2, radius=rad * scale_s)
        bmesh.ops.scale(bm_lf, vec=(1.08, 1.04, 0.84), verts=bm_lf.verts)
        bmesh.ops.translate(bm_lf, vec=(ox * scale_s, oy * scale_s, oz * scale_s), verts=bm_lf.verts)
        create_mesh_obj(f"{name_prefix}_Crown_{p_i}", bm_lf, canopy_mats[m_idx % len(canopy_mats)], parent=t_grp)


def add_secret_service_suv(parent, name_prefix, pos_xyz, mats):
    """Detailed Black Armored Secret Service SUV with wheels, tinted cabin, chrome grille & police lightbar."""
    suv = create_empty(name_prefix, pos_xyz, parent=parent)
    # Lower chassis body
    bm_low = bmesh_rounded_box(2.05, 4.85, 0.86, bevel_w=0.08, bevel_seg=3, center=(0.0, 0.0, 0.72))
    create_mesh_obj(name_prefix + "_Chassis", bm_low, mats["black_paint"], parent=suv)
    # Upper greenhouse cabin
    bm_cab = bmesh_rounded_box(1.82, 3.10, 0.68, bevel_w=0.10, bevel_seg=3, center=(0.0, -0.35, 1.42))
    create_mesh_obj(name_prefix + "_Cabin", bm_cab, mats["glass"], parent=suv)
    # Roof cap
    bm_rf = bmesh_rounded_box(1.76, 2.95, 0.08, bevel_w=0.02, bevel_seg=2, center=(0.0, -0.35, 1.78))
    create_mesh_obj(name_prefix + "_Roof", bm_rf, mats["black_paint"], parent=suv)
    # Emergency Red & Blue Strobe Lightbar on roof
    bm_lb_r = bmesh_rounded_box(0.55, 0.22, 0.11, bevel_w=0.02, bevel_seg=2, center=(-0.30, -0.10, 1.88))
    create_mesh_obj(name_prefix + "_StrobeR", bm_lb_r, mats["strobe_red"], parent=suv)
    bm_lb_b = bmesh_rounded_box(0.55, 0.22, 0.11, bevel_w=0.02, bevel_seg=2, center=(0.30, -0.10, 1.88))
    create_mesh_obj(name_prefix + "_StrobeB", bm_lb_b, mats["strobe_blue"], parent=suv)
    # Front Chrome Bullbar / Grille & Headlights (+Y front)
    bm_gr = bmesh_rounded_box(1.25, 0.08, 0.42, bevel_w=0.015, bevel_seg=2, center=(0.0, 2.45, 0.76))
    create_mesh_obj(name_prefix + "_Grille", bm_gr, mats["chrome"], parent=suv)
    for hx in (-0.76, 0.76):
        bm_hl = bmesh_rounded_box(0.32, 0.08, 0.18, bevel_w=0.015, bevel_seg=2, center=(hx, 2.45, 0.84))
        create_mesh_obj(f"{name_prefix}_Headlight_{'L' if hx < 0 else 'R'}", bm_hl, mats["lamp"], parent=suv)
    # 4 Tires + Alloy Rims
    for wx in (-0.98, 0.98):
        for wy in (-1.45, 1.48):
            bm_w = bmesh.new()
            bmesh.ops.create_cone(bm_w, cap_ends=True, segments=22, radius1=0.39, radius2=0.39, depth=0.28)
            bmesh.ops.rotate(bm_w, cent=(0, 0, 0), matrix=Matrix.Rotation(math.pi * 0.5, 3, "Y"), verts=bm_w.verts)
            bmesh.ops.translate(bm_w, vec=(wx, wy, 0.39), verts=bm_w.verts)
            create_mesh_obj(f"{name_prefix}_Wheel_{wx}_{wy}", bm_w, mats["tire"], parent=suv)


def build_partitioned_road_segment():
    """
    40m National Mall / Pennsylvania Avenue Segment (Y: 0 -> 40 -> Godot Z: 0 -> -40).
    Strictly partitioned non-overlapping ground out to X = +/-95m, flanked by neoclassical federal buildings,
    organic oak & cherry-blossom trees, Secret Service SUVs, articulated cheering spectators, and street banners!
    """
    reset_scene()

    m_carpet = make_mat("RoyalCarpetRed", (0.68, 0.04, 0.055), roughness=0.68)
    m_gold_trim = make_mat("CarpetGoldTrim", (0.96, 0.76, 0.16), roughness=0.24, metallic=0.88)
    m_asphalt = make_mat("BoulevardAsphalt", (0.09, 0.10, 0.12), roughness=0.82)
    m_stripe = make_mat("RoadWhiteStripe", (0.92, 0.92, 0.90), roughness=0.55)
    m_curb = make_mat("GraniteCurb", (0.58, 0.59, 0.61), roughness=0.52)
    m_sidewalk = make_mat("PromenadeStone", (0.74, 0.72, 0.67), roughness=0.58)
    m_grass = make_mat("ParkEmeraldLawn", (0.11, 0.36, 0.13), roughness=0.86)
    m_iron = make_mat("CastIronDark", (0.08, 0.09, 0.11), roughness=0.34, metallic=0.82)
    m_lamp_glow = make_mat("LampWarmGlobe", (1.0, 0.93, 0.75), roughness=0.10, emission=(1.0, 0.88, 0.60), emission_strength=5.0)
    m_stand = make_mat("BleacherSteel", (0.22, 0.26, 0.34), roughness=0.42, metallic=0.62)
    m_bunting_blue = make_mat("RallyBlue", (0.06, 0.16, 0.46), roughness=0.48)
    m_banner_red = make_mat("BannerCrimson", (0.80, 0.06, 0.08), roughness=0.45)

    m_trunk = make_mat("OakTrunk", (0.24, 0.15, 0.09), roughness=0.86)
    m_oak_a = make_mat("OakEmerald", (0.09, 0.32, 0.12), roughness=0.78)
    m_oak_b = make_mat("OakSunlit", (0.16, 0.44, 0.15), roughness=0.76)
    m_cherry_a = make_mat("CherryBlossomPink", (0.94, 0.62, 0.72), roughness=0.72)
    m_cherry_b = make_mat("CherryBlossomLight", (0.98, 0.78, 0.84), roughness=0.70)

    m_bldg_stone = make_mat("FederalLimestone", (0.86, 0.83, 0.77), roughness=0.48)
    m_bldg_trim = make_mat("FederalCornice", (0.76, 0.73, 0.67), roughness=0.52)
    m_bldg_roof = make_mat("FederalCopperRoof", (0.18, 0.34, 0.30), roughness=0.45, metallic=0.35)
    m_bldg_glass = make_mat("FederalWinGlass", (0.08, 0.14, 0.22), roughness=0.10, metallic=0.45, coat=0.7)

    suv_mats = {
        "black_paint": make_mat("SUVBlack", (0.025, 0.028, 0.035), roughness=0.16, metallic=0.45, coat=0.85),
        "glass": make_mat("SUVTintedGlass", (0.04, 0.06, 0.09), roughness=0.06, coat=0.9),
        "chrome": make_mat("SUVChrome", (0.85, 0.88, 0.92), roughness=0.14, metallic=0.95),
        "tire": make_mat("SUVTire", (0.05, 0.05, 0.055), roughness=0.82),
        "lamp": m_lamp_glow,
        "strobe_red": make_mat("StrobeRed", (1.0, 0.08, 0.08), roughness=0.1, emission=(1.0, 0.06, 0.06), emission_strength=8.0),
        "strobe_blue": make_mat("StrobeBlue", (0.10, 0.38, 1.0), roughness=0.1, emission=(0.08, 0.35, 1.0), emission_strength=8.0),
    }

    crowd_mats = [
        make_mat("CrowdRed", (0.82, 0.08, 0.10), roughness=0.52),
        make_mat("CrowdBlue", (0.10, 0.28, 0.68), roughness=0.52),
        make_mat("CrowdGold", (0.94, 0.74, 0.18), roughness=0.48),
        make_mat("CrowdWhite", (0.92, 0.92, 0.94), roughness=0.52),
    ]
    m_crowd_skin = make_mat("CrowdSkin", (0.86, 0.60, 0.44), roughness=0.52)

    root = create_empty("RoadSegmentRoot")
    length_y = 40.0

    def add_strip(name, pts_xz, mat):
        bm = bmesh.new()
        y_steps = 8
        rows = []
        for yi in range(y_steps + 1):
            yv = (yi / y_steps) * length_y
            rows.append([bm.verts.new((px, yv, pz)) for (px, pz) in pts_xz])
        for yi in range(y_steps):
            r0, r1 = rows[yi], rows[yi + 1]
            for xi in range(len(pts_xz) - 1):
                bm.faces.new((r0[xi], r0[xi + 1], r1[xi + 1], r1[xi]))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        create_mesh_obj(name, bm, mat, parent=root, smooth=False)

    # Partitioned Boulevard & Wide National Mall Park Grounds out to +/-95m (zero overlap, zero horizon void!)
    add_strip("CenterRedCarpet", [(-1.82, 0.032), (1.82, 0.032)], m_carpet)
    add_strip("GoldTrimL", [(-2.02, 0.0), (-1.98, 0.034), (-1.82, 0.032)], m_gold_trim)
    add_strip("GoldTrimR", [(1.82, 0.032), (1.98, 0.034), (2.02, 0.0)], m_gold_trim)

    add_strip("InnerLaneL", [(-5.40, 0.0), (-2.02, 0.0)], m_asphalt)
    add_strip("InnerLaneR", [(2.02, 0.0), (5.40, 0.0)], m_asphalt)
    add_strip("LaneDividerL", [(-5.58, 0.0), (-5.55, 0.006), (-5.43, 0.006), (-5.40, 0.0)], m_stripe)
    add_strip("LaneDividerR", [(5.40, 0.0), (5.43, 0.006), (5.55, 0.006), (5.58, 0.0)], m_stripe)
    add_strip("OuterLaneL", [(-9.20, 0.0), (-5.58, 0.0)], m_asphalt)
    add_strip("OuterLaneR", [(5.58, 0.0), (9.20, 0.0)], m_asphalt)

    add_strip("CurbL", [(-9.65, 0.18), (-9.26, 0.18), (-9.20, 0.0)], m_curb)
    add_strip("CurbR", [(9.20, 0.0), (9.26, 0.18), (9.65, 0.18)], m_curb)

    add_strip("SidewalkL", [(-14.20, 0.18), (-9.65, 0.18)], m_sidewalk)
    add_strip("SidewalkR", [(9.65, 0.18), (14.20, 0.18)], m_sidewalk)
    add_strip("LawnL", [(-95.0, 0.15), (-14.25, 0.15), (-14.20, 0.18)], m_grass)
    add_strip("LawnR", [(14.20, 0.18), (14.25, 0.15), (95.0, 0.15)], m_grass)

    for side, s_lbl in ((-1.0, "L"), (1.0, "R")):
        lx = side * 10.35
        # 1. Ornate Twin-Globe Streetlamps + Vertical Patriotic Rally Banners!
        for idx, ly in enumerate((10.0, 30.0)):
            lamp_grp = create_empty(f"StreetLamp_{s_lbl}_{idx}", (lx, ly, 0.18), parent=root)
            bm_base = bmesh.new()
            bmesh.ops.create_cone(bm_base, cap_ends=True, segments=20, radius1=0.30, radius2=0.18, depth=0.72)
            bmesh.ops.translate(bm_base, vec=(0, 0, 0.36), verts=bm_base.verts)
            create_mesh_obj(f"LampBase_{s_lbl}_{idx}", bm_base, m_iron, parent=lamp_grp)

            bm_pole = bmesh.new()
            bmesh.ops.create_cone(bm_pole, cap_ends=True, segments=16, radius1=0.11, radius2=0.075, depth=4.6)
            bmesh.ops.translate(bm_pole, vec=(0, 0, 2.95), verts=bm_pole.verts)
            create_mesh_obj(f"LampPole_{s_lbl}_{idx}", bm_pole, m_iron, parent=lamp_grp)

            bm_arm = bmesh_rounded_box(1.05, 0.08, 0.08, bevel_w=0.015, bevel_seg=2, center=(0, 0, 5.15))
            create_mesh_obj(f"LampArm_{s_lbl}_{idx}", bm_arm, m_iron, parent=lamp_grp)
            for gx in (-0.46, 0.46):
                bm_gl = bmesh.new()
                bmesh.ops.create_uvsphere(bm_gl, u_segments=20, v_segments=14, radius=0.23)
                bmesh.ops.translate(bm_gl, vec=(gx, 0, 5.42), verts=bm_gl.verts)
                create_mesh_obj(f"LampGlobe_{s_lbl}_{idx}_{'A' if gx < 0 else 'B'}", bm_gl, m_lamp_glow, parent=lamp_grp)

            # Hanging Red-Gold-Blue Avenue Banner facing inward toward boulevard
            ban_x = -side * 0.48
            bm_rod = bmesh_rounded_box(0.82, 0.05, 0.05, bevel_w=0.01, bevel_seg=1, center=(ban_x, 0.0, 4.35))
            create_mesh_obj(f"BannerRod_{s_lbl}_{idx}", bm_rod, m_gold_trim, parent=lamp_grp)
            bm_ban = bmesh_rounded_box(0.68, 0.04, 1.75, bevel_w=0.01, bevel_seg=1, center=(ban_x, 0.0, 3.42))
            create_mesh_obj(f"BannerCloth_{s_lbl}_{idx}", bm_ban, m_banner_red if idx == 0 else m_bunting_blue, parent=lamp_grp)

        # 2. Security Barriers + Parked Secret Service Black SUV on Sidewalk Security Bay!
        for b_idx, by in enumerate((5.5, 14.2, 25.8, 34.5)):
            bm_bar = bmesh_rounded_box(0.09, 6.0, 0.95, bevel_w=0.015, bevel_seg=2, center=(side * 9.85, by, 0.66))
            create_mesh_obj(f"Barrier_{s_lbl}_{b_idx}", bm_bar, m_iron, parent=root)
            bm_bunt = bmesh_rounded_box(0.13, 5.4, 0.44, bevel_w=0.01, bevel_seg=2, center=(side * 9.85, by, 0.72))
            create_mesh_obj(f"Bunting_{s_lbl}_{b_idx}", bm_bunt, m_bunting_blue, parent=root)

        suv_y = 33.5 if side < 0 else 6.5
        add_secret_service_suv(root, f"SecretSUV_{s_lbl}", (side * 12.1, suv_y, 0.18), suv_mats)

        # 3. Tiered Grandstand with Articulated Cheering Spectators (heads, caps, raised waving arms & signs!)
        stand_grp = create_empty(f"Grandstand_{s_lbl}", (side * 16.2, 20.0, 0.16), parent=root)
        for tier in range(3):
            tx = side * (tier * 0.98)
            tz = 0.38 + tier * 0.56
            bm_step = bmesh_rounded_box(0.90, 14.4, tz, bevel_w=0.02, bevel_seg=2, center=(tx, 0.0, tz * 0.5))
            create_mesh_obj(f"BleacherTier_{s_lbl}_{tier}", bm_step, m_stand, parent=stand_grp)

            for p_i, py in enumerate((-5.4, -2.7, 0.0, 2.7, 5.4)):
                c_mat = crowd_mats[(tier * 5 + p_i + (0 if side < 0 else 2)) % len(crowd_mats)]
                # Torso
                bm_p = bmesh_rounded_box(0.34, 0.44, 0.62, bevel_w=0.09, bevel_seg=2, center=(tx, py, tz + 0.32))
                create_mesh_obj(f"SpecTorso_{s_lbl}_{tier}_{p_i}", bm_p, c_mat, parent=stand_grp)
                # Head + Rally Cap
                bm_h = bmesh.new()
                bmesh.ops.create_uvsphere(bm_h, u_segments=14, v_segments=10, radius=0.15)
                bmesh.ops.translate(bm_h, vec=(tx, py, tz + 0.80), verts=bm_h.verts)
                create_mesh_obj(f"SpecHead_{s_lbl}_{tier}_{p_i}", bm_h, m_crowd_skin, parent=stand_grp)
                if (p_i + tier) % 2 == 0:
                    bm_cp = bmesh_rounded_box(0.28, 0.28, 0.10, bevel_w=0.03, bevel_seg=2, center=(tx, py, tz + 0.93))
                    create_mesh_obj(f"SpecCap_{s_lbl}_{tier}_{p_i}", bm_cp, crowd_mats[0], parent=stand_grp)
                # Raised Cheering Arm + Mini Rally Placard!
                bm_ca = bmesh_capsule_limb(0.055, 0.045, 0.44, segs=10, rings=2, z_dir=1.0)
                bmesh.ops.rotate(bm_ca, cent=(0, 0, 0), matrix=Matrix.Rotation(-side * 0.35, 3, "Y"), verts=bm_ca.verts)
                bmesh.ops.translate(bm_ca, vec=(tx, py + 0.22, tz + 0.52), verts=bm_ca.verts)
                create_mesh_obj(f"SpecArm_{s_lbl}_{tier}_{p_i}", bm_ca, c_mat, parent=stand_grp)
                if p_i % 2 == 1:
                    bm_sgn = bmesh_rounded_box(0.04, 0.52, 0.36, bevel_w=0.01, bevel_seg=1, center=(tx - side * 0.16, py + 0.22, tz + 1.12))
                    create_mesh_obj(f"SpecSign_{s_lbl}_{tier}_{p_i}", bm_sgn, crowd_mats[2], parent=stand_grp)

        # 4. Lush Organic Deciduous Oak & Washington Cherry-Blossom Trees!
        add_organic_tree(root, f"OakTree_{s_lbl}_A", (side * 23.0, 7.5, 0.15), m_trunk, [m_oak_a, m_oak_b], 1.12)
        add_organic_tree(root, f"CherryTree_{s_lbl}_B", (side * 21.5, 32.5, 0.15), m_trunk, [m_cherry_a, m_cherry_b], 0.95)
        add_organic_tree(root, f"OakTree_{s_lbl}_C", (side * 31.0, 20.5, 0.15), m_trunk, [m_oak_b, m_oak_a], 1.25)

        # 5. Grand Neoclassical Federal Architecture Backdrop at X = +/-46m (frames the sky & horizon!)
        bldg_x = side * 46.0
        bldg_h = 15.5 if side < 0 else 17.5
        bldg_grp = create_empty(f"FederalBldg_{s_lbl}", (bldg_x, 20.0, 0.15), parent=root)
        bm_bbody = bmesh_rounded_box(14.0, 34.0, bldg_h, bevel_w=0.08, bevel_seg=2, center=(0.0, 0.0, bldg_h * 0.5))
        create_mesh_obj(f"BldgHull_{s_lbl}", bm_bbody, m_bldg_stone, parent=bldg_grp)

        bm_bcorn = bmesh_rounded_box(14.8, 34.8, 0.85, bevel_w=0.06, bevel_seg=2, center=(0.0, 0.0, bldg_h + 0.42))
        create_mesh_obj(f"BldgCornice_{s_lbl}", bm_bcorn, m_bldg_trim, parent=bldg_grp)

        bm_broof = bmesh_rounded_box(13.2, 33.0, 1.8, bevel_w=0.12, bevel_seg=2, center=(0.0, 0.0, bldg_h + 1.72))
        create_mesh_obj(f"BldgRoof_{s_lbl}", bm_broof, m_bldg_roof, parent=bldg_grp)

        # Front Colonnade Pillars & Recessed Windows facing boulevard (-side * 7.0)
        face_x = -side * 7.12
        for wy in (-12.0, -6.0, 0.0, 6.0, 12.0):
            bm_pil = bmesh.new()
            bmesh.ops.create_cone(bm_pil, cap_ends=True, segments=16, radius1=0.48, radius2=0.42, depth=bldg_h - 1.2)
            bmesh.ops.translate(bm_pil, vec=(face_x - side * 0.35, wy + 3.0, (bldg_h - 1.2) * 0.5 + 0.6), verts=bm_pil.verts)
            create_mesh_obj(f"BldgCol_{s_lbl}_{wy}", bm_pil, m_bldg_trim, parent=bldg_grp)

            for wz in (4.2, 9.8):
                bm_bw = bmesh_rounded_box(0.12, 2.4, 3.2, bevel_w=0.02, bevel_seg=1, center=(face_x, wy, wz))
                create_mesh_obj(f"BldgWin_{s_lbl}_{wy}_{wz}", bm_bw, m_bldg_glass, parent=bldg_grp)

    export_glb(os.path.join(OUT_DIR, "road_segment.glb"))


def build_white_house():
    """Upgraded White House South Portico + Curved Stairs + Roof Balustrade + Hedges + 3-Tier Fountain."""
    reset_scene()

    m_white = make_mat("WhiteHouseMarble", (0.95, 0.94, 0.90), roughness=0.38, coat=0.08)
    m_trim = make_mat("NeoclassicalTrim", (0.86, 0.84, 0.79), roughness=0.44)
    m_glass = make_mat("WindowDarkGlass", (0.06, 0.12, 0.20), roughness=0.08, metallic=0.40, coat=0.75)
    m_roof = make_mat("SlateRoof", (0.16, 0.19, 0.23), roughness=0.52)
    m_gold = make_mat("FlagGold", (1.0, 0.78, 0.16), roughness=0.16, metallic=0.96)
    m_flag_blue = make_mat("FlagCantonBlue", (0.06, 0.16, 0.46), roughness=0.48)
    m_flag_red = make_mat("FlagStripeRed", (0.78, 0.08, 0.10), roughness=0.48)
    m_hedge = make_mat("BoxwoodHedge", (0.08, 0.28, 0.10), roughness=0.82)
    m_water = make_mat("FountainWater", (0.10, 0.55, 0.72), roughness=0.06, coat=0.9, emission=(0.05, 0.25, 0.38), emission_strength=0.45)

    root = create_empty("WhiteHouseRoot")

    bm_plinth = bmesh_rounded_box(32.0, 14.5, 0.68, bevel_w=0.05, bevel_seg=2, center=(0.0, -4.0, 0.34))
    create_mesh_obj("FoundationPlinth", bm_plinth, m_trim, parent=root)

    bm_main = bmesh_rounded_box(28.5, 12.5, 10.6, bevel_w=0.06, bevel_seg=2, center=(0.0, -4.25, 5.98))
    create_mesh_obj("ResidenceMain", bm_main, m_white, parent=root)

    for side, s_lbl in ((-1.0, "W"), (1.0, "E")):
        bm_wing = bmesh_rounded_box(13.5, 9.5, 6.4, bevel_w=0.05, bevel_seg=2, center=(side * 21.1, -4.8, 3.88))
        create_mesh_obj(f"Wing_{s_lbl}", bm_wing, m_white, parent=root)
        bm_wcorn = bmesh_rounded_box(14.1, 10.1, 0.48, bevel_w=0.04, bevel_seg=2, center=(side * 21.1, -4.8, 7.32))
        create_mesh_obj(f"WingCornice_{s_lbl}", bm_wcorn, m_trim, parent=root)
        # Wing windows
        for wwx in (-3.6, 0.0, 3.6):
            bm_ww = bmesh_rounded_box(1.35, 0.12, 2.35, bevel_w=0.02, bevel_seg=1, center=(side * 21.1 + wwx, 0.02, 3.9))
            create_mesh_obj(f"WingWin_{s_lbl}_{wwx}", bm_ww, m_glass, parent=root)

        # Trimmed Boxwood Hedges flanking South Lawn
        bm_hdg = bmesh_rounded_box(9.5, 1.35, 1.15, bevel_w=0.28, bevel_seg=3, center=(side * 12.5, 5.2, 0.72))
        create_mesh_obj(f"SouthHedge_{s_lbl}", bm_hdg, m_hedge, parent=root)

    bm_cornice = bmesh_rounded_box(29.6, 13.5, 0.72, bevel_w=0.05, bevel_seg=2, center=(0.0, -4.25, 11.64))
    create_mesh_obj("MainCornice", bm_cornice, m_trim, parent=root)

    bm_attic = bmesh_rounded_box(27.0, 11.4, 1.25, bevel_w=0.04, bevel_seg=2, center=(0.0, -4.25, 12.62))
    create_mesh_obj("RoofAttic", bm_attic, m_white, parent=root)

    # Roof Balustrade Posts along front roofline
    for bx in range(-12, 13, 2):
        bm_bal = bmesh_rounded_box(0.28, 0.28, 0.75, bevel_w=0.03, bevel_seg=1, center=(float(bx), 1.65, 12.38))
        create_mesh_obj(f"Baluster_{bx}", bm_bal, m_trim, parent=root)

    bm_hip = bmesh_rounded_box(25.2, 10.0, 0.95, bevel_w=0.08, bevel_seg=2, center=(0.0, -4.25, 13.72))
    create_mesh_obj("SlateRoofCap", bm_hip, m_roof, parent=root)

    # South Portico Drum, Balcony, Columns & Dome
    bm_pbase = bmesh.new()
    bmesh.ops.create_cone(bm_pbase, cap_ends=True, segments=44, radius1=5.6, radius2=5.3, depth=0.76)
    bmesh.ops.translate(bm_pbase, vec=(0.0, 2.2, 1.00), verts=bm_pbase.verts)
    create_mesh_obj("PorticoCurvedBase", bm_pbase, m_trim, parent=root)

    bm_balc = bmesh.new()
    bmesh.ops.create_cone(bm_balc, cap_ends=True, segments=44, radius1=5.25, radius2=5.25, depth=0.45)
    bmesh.ops.translate(bm_balc, vec=(0.0, 2.2, 5.92), verts=bm_balc.verts)
    create_mesh_obj("TrumanBalcony", bm_balc, m_trim, parent=root)

    bm_ptop = bmesh.new()
    bmesh.ops.create_cone(bm_ptop, cap_ends=True, segments=44, radius1=5.45, radius2=5.35, depth=0.66)
    bmesh.ops.translate(bm_ptop, vec=(0.0, 2.2, 11.52), verts=bm_ptop.verts)
    create_mesh_obj("PorticoEntablature", bm_ptop, m_white, parent=root)

    bm_pdome = bmesh.new()
    bmesh.ops.create_cone(bm_pdome, cap_ends=True, segments=44, radius1=5.55, radius2=0.55, depth=1.62)
    bmesh.ops.translate(bm_pdome, vec=(0.0, 2.2, 12.66), verts=bm_pdome.verts)
    create_mesh_obj("PorticoCapRoof", bm_pdome, m_roof, parent=root)

    for ci in range(6):
        ang = -math.pi * 0.42 + (math.pi * 0.84) * (ci / 5.0)
        cx = math.sin(ang) * 4.72
        cy = 2.2 + math.cos(ang) * 4.72
        bm_col = bmesh.new()
        bmesh.ops.create_cone(bm_col, cap_ends=True, segments=28, radius1=0.43, radius2=0.37, depth=9.85)
        bmesh.ops.translate(bm_col, vec=(cx, cy, 6.26), verts=bm_col.verts)
        create_mesh_obj(f"PorticoColumn_{ci}", bm_col, m_white, parent=root)

        bm_cap = bmesh_rounded_box(1.06, 1.06, 0.38, bevel_w=0.04, bevel_seg=2, center=(cx, cy, 11.08))
        create_mesh_obj(f"ColCapital_{ci}", bm_cap, m_trim, parent=root)
        bm_cb = bmesh_rounded_box(1.08, 1.08, 0.36, bevel_w=0.04, bevel_seg=2, center=(cx, cy, 1.52))
        create_mesh_obj(f"ColBase_{ci}", bm_cb, m_trim, parent=root)

    win_xs = [-11.6, -8.9, -6.3, 6.3, 8.9, 11.6]
    win_zs = [3.25, 7.65]
    for wi, wx in enumerate(win_xs):
        for zi, wz in enumerate(win_zs):
            bm_wf = bmesh_rounded_box(1.58, 0.14, 2.60, bevel_w=0.02, bevel_seg=2, center=(wx, 2.08, wz))
            create_mesh_obj(f"WinFrame_{wi}_{zi}", bm_wf, m_trim, parent=root)
            bm_wg = bmesh_rounded_box(1.24, 0.06, 2.22, bevel_w=0.01, bevel_seg=1, center=(wx, 2.18, wz))
            create_mesh_obj(f"WinGlass_{wi}_{zi}", bm_wg, m_glass, parent=root)
            if zi == 0:
                bm_wp = bmesh_rounded_box(1.80, 0.24, 0.28, bevel_w=0.02, bevel_seg=2, center=(wx, 2.13, wz + 1.46))
                create_mesh_obj(f"WinHeader_{wi}_{zi}", bm_wp, m_white, parent=root)

    # Flagpole + Multi-Stripe American Flag
    bm_fp = bmesh.new()
    bmesh.ops.create_cone(bm_fp, cap_ends=True, segments=16, radius1=0.10, radius2=0.06, depth=6.4)
    bmesh.ops.translate(bm_fp, vec=(0.0, -2.0, 17.0), verts=bm_fp.verts)
    create_mesh_obj("RoofFlagpole", bm_fp, m_white, parent=root)

    bm_finial = bmesh.new()
    bmesh.ops.create_uvsphere(bm_finial, u_segments=16, v_segments=12, radius=0.22)
    bmesh.ops.translate(bm_finial, vec=(0.0, -2.0, 20.3), verts=bm_finial.verts)
    create_mesh_obj("FlagFinial", bm_finial, m_gold, parent=root)

    bm_flag = bmesh_rounded_box(3.0, 0.08, 1.60, bevel_w=0.015, bevel_seg=2, center=(1.55, -2.0, 19.15))
    create_mesh_obj("FlagBanner", bm_flag, m_flag_red, parent=root)
    bm_canton = bmesh_rounded_box(1.22, 0.13, 0.86, bevel_w=0.01, bevel_seg=1, center=(0.72, -2.0, 19.52))
    create_mesh_obj("FlagCanton", bm_canton, m_flag_blue, parent=root)

    # 3-Tier Sculpted South Lawn Fountain at Y = +10.2m
    f_y = 10.2
    bm_fbase = bmesh.new()
    bmesh.ops.create_cone(bm_fbase, cap_ends=True, segments=56, radius1=4.4, radius2=4.15, depth=0.48)
    bmesh.ops.translate(bm_fbase, vec=(0.0, f_y, 0.24), verts=bm_fbase.verts)
    create_mesh_obj("FountainBasin", bm_fbase, m_trim, parent=root)

    bm_wat = bmesh.new()
    bmesh.ops.create_cone(bm_wat, cap_ends=True, segments=56, radius1=3.82, radius2=3.82, depth=0.08)
    bmesh.ops.translate(bm_wat, vec=(0.0, f_y, 0.52), verts=bm_wat.verts)
    create_mesh_obj("FountainWaterDisc", bm_wat, m_water, parent=root)

    bm_fped = bmesh.new()
    bmesh.ops.create_cone(bm_fped, cap_ends=True, segments=28, radius1=0.72, radius2=0.38, depth=1.75)
    bmesh.ops.translate(bm_fped, vec=(0.0, f_y, 1.32), verts=bm_fped.verts)
    create_mesh_obj("FountainPedestal", bm_fped, m_white, parent=root)

    bm_bowl = bmesh.new()
    bmesh.ops.create_cone(bm_bowl, cap_ends=True, segments=32, radius1=0.42, radius2=1.35, depth=0.36)
    bmesh.ops.translate(bm_bowl, vec=(0.0, f_y, 1.85), verts=bm_bowl.verts)
    create_mesh_obj("FountainUpperBowl", bm_bowl, m_trim, parent=root)

    bm_fsp = bmesh.new()
    bmesh.ops.create_uvsphere(bm_fsp, u_segments=20, v_segments=14, radius=0.34)
    bmesh.ops.translate(bm_fsp, vec=(0.0, f_y, 2.38), verts=bm_fsp.verts)
    create_mesh_obj("FountainCrown", bm_fsp, m_gold, parent=root)

    export_glb(os.path.join(OUT_DIR, "white_house.glb"))


def build_rally_podium():
    """Presidential Rally Stage + Bunting + Speaker Line-Arrays + Lectern + Giant Golden Microphones!"""
    reset_scene()

    m_stage = make_mat("StageNavyDeck", (0.05, 0.10, 0.25), roughness=0.46)
    m_bunt_red = make_mat("StageBuntRed", (0.82, 0.06, 0.08), roughness=0.48)
    m_wood = make_mat("LecternMahogany", (0.28, 0.11, 0.05), roughness=0.26, coat=0.55)
    m_gold = make_mat("MicPureGold", (1.0, 0.80, 0.16), roughness=0.12, metallic=0.98, coat=0.38, emission=(0.45, 0.30, 0.03), emission_strength=0.75)
    m_steel = make_mat("TrussChrome", (0.68, 0.72, 0.78), roughness=0.24, metallic=0.90)
    m_speaker = make_mat("SpeakerBlack", (0.07, 0.08, 0.10), roughness=0.45, metallic=0.5)
    m_glass = make_mat("TeleprompterGlass", (0.50, 0.80, 0.96), roughness=0.08, metallic=0.2, emission=(0.10, 0.35, 0.52), emission_strength=0.5)
    m_beacon = make_mat("MilestoneBeacon", (1.0, 0.85, 0.25), roughness=0.08, emission=(1.0, 0.80, 0.20), emission_strength=6.0)

    root = create_empty("RallyPodiumRoot")

    bm_deck = bmesh.new()
    yz_pts = [(-4.8, 0.038), (-2.4, 0.44), (2.4, 0.44), (4.8, 0.038)]
    v_left = [bm_deck.verts.new((-6.4, y, z)) for (y, z) in yz_pts]
    v_right = [bm_deck.verts.new((6.4, y, z)) for (y, z) in yz_pts]
    for i in range(len(yz_pts) - 1):
        bm_deck.faces.new((v_left[i], v_right[i], v_right[i + 1], v_left[i + 1]))
    vb_l0, vb_l1 = bm_deck.verts.new((-6.4, -4.8, 0.0)), bm_deck.verts.new((-6.4, 4.8, 0.0))
    vb_r0, vb_r1 = bm_deck.verts.new((6.4, -4.8, 0.0)), bm_deck.verts.new((6.4, 4.8, 0.0))
    bm_deck.faces.new((vb_l0, v_left[0], v_left[1], v_left[2], v_left[3], vb_l1))
    bm_deck.faces.new((vb_r1, v_right[3], v_right[2], v_right[1], v_right[0], vb_r0))
    bmesh.ops.recalc_face_normals(bm_deck, faces=bm_deck.faces)
    create_mesh_obj("StagePlatform", bm_deck, m_stage, parent=root, smooth=False)

    for sx in (-1.0, 1.0):
        bm_trim = bmesh_rounded_box(0.20, 4.9, 0.48, bevel_w=0.02, bevel_seg=2, center=(sx * 6.50, 0.0, 0.24))
        create_mesh_obj(f"StageSideGold_{'L' if sx < 0 else 'R'}", bm_trim, m_gold, parent=root)

    bm_lec = bmesh_rounded_box(1.18, 0.80, 1.30, bevel_w=0.04, bevel_seg=3, center=(0.0, 0.0, 1.08))
    create_mesh_obj("PresidentialLectern", bm_lec, m_wood, parent=root)

    bm_top = bmesh_rounded_box(1.42, 0.98, 0.16, bevel_w=0.03, bevel_seg=2, center=(0.0, 0.0, 1.76))
    bmesh.ops.rotate(bm_top, cent=(0.0, 0.0, 1.76), matrix=Matrix.Rotation(-0.18, 3, "X"), verts=bm_top.verts)
    create_mesh_obj("LecternDeskTop", bm_top, m_wood, parent=root)

    for sy in (-1.0, 1.0):
        bm_seal = bmesh.new()
        bmesh.ops.create_cone(bm_seal, cap_ends=True, segments=32, radius1=0.36, radius2=0.36, depth=0.06)
        bmesh.ops.rotate(bm_seal, cent=(0, 0, 0), matrix=Matrix.Rotation(math.pi * 0.5, 3, "X"), verts=bm_seal.verts)
        bmesh.ops.translate(bm_seal, vec=(0.0, sy * 0.44, 1.20), verts=bm_seal.verts)
        create_mesh_obj(f"PresidentialSeal_{'F' if sy > 0 else 'B'}", bm_seal, m_gold, parent=root)

    for sx in (-0.28, 0.28):
        bm_stem = bmesh.new()
        bmesh.ops.create_cone(bm_stem, cap_ends=True, segments=16, radius1=0.035, radius2=0.025, depth=0.50)
        bmesh.ops.rotate(bm_stem, cent=(0, 0, 0), matrix=Matrix.Rotation(0.25, 3, "X"), verts=bm_stem.verts)
        bmesh.ops.translate(bm_stem, vec=(sx, -0.05, 2.04), verts=bm_stem.verts)
        create_mesh_obj(f"MicBoom_{'L' if sx < 0 else 'R'}", bm_stem, m_steel, parent=root)

        bm_mic = bmesh.new()
        bmesh.ops.create_uvsphere(bm_mic, u_segments=24, v_segments=18, radius=0.115)
        bmesh.ops.scale(bm_mic, vec=(0.85, 1.25, 0.95), verts=bm_mic.verts)
        bmesh.ops.translate(bm_mic, vec=(sx, -0.14, 2.28), verts=bm_mic.verts)
        create_mesh_obj(f"GoldenMicHead_{'L' if sx < 0 else 'R'}", bm_mic, m_gold, parent=root)

    for sx in (-1.90, 1.90):
        bm_tp_pole = bmesh.new()
        bmesh.ops.create_cone(bm_tp_pole, cap_ends=True, segments=14, radius1=0.04, radius2=0.03, depth=1.55)
        bmesh.ops.translate(bm_tp_pole, vec=(sx, -0.3, 1.22), verts=bm_tp_pole.verts)
        create_mesh_obj(f"TelePole_{'L' if sx < 0 else 'R'}", bm_tp_pole, m_steel, parent=root)

        bm_tp = bmesh_rounded_box(0.58, 0.04, 0.46, bevel_w=0.01, bevel_seg=2, center=(sx, -0.3, 2.08))
        bmesh.ops.rotate(bm_tp, cent=(sx, -0.3, 2.08), matrix=Matrix.Rotation(0.32, 3, "X"), verts=bm_tp.verts)
        create_mesh_obj(f"TeleGlass_{'L' if sx < 0 else 'R'}", bm_tp, m_glass, parent=root)

    # Archway + Hanging Concert Line-Array Speaker Stacks + Pleated Bunting
    for sx in (-6.8, 6.8):
        bm_pillar = bmesh_rounded_box(0.72, 0.72, 8.6, bevel_w=0.05, bevel_seg=2, center=(sx, 0.0, 4.35))
        create_mesh_obj(f"ArchPillar_{'L' if sx < 0 else 'R'}", bm_pillar, m_steel, parent=root)
        for sy in (-0.40, 0.40):
            bm_strip = bmesh_rounded_box(0.20, 0.06, 7.6, bevel_w=0.015, bevel_seg=1, center=(sx, sy, 4.35))
            create_mesh_obj(f"ArchBeacon_{'L' if sx < 0 else 'R'}_{'F' if sy > 0 else 'B'}", bm_strip, m_beacon, parent=root)

        # Hanging Curved Speaker Array Stack
        spk_x = sx * 0.80
        for sk in range(4):
            bm_spk = bmesh_rounded_box(0.86, 0.58, 0.36, bevel_w=0.03, bevel_seg=2, center=(spk_x, 0.0, 7.85 - sk * 0.42))
            create_mesh_obj(f"LineArray_{'L' if sx < 0 else 'R'}_{sk}", bm_spk, m_speaker, parent=root)

    bm_beam = bmesh_rounded_box(14.6, 0.90, 1.02, bevel_w=0.06, bevel_seg=2, center=(0.0, 0.0, 8.85))
    create_mesh_obj("ArchHeaderBeam", bm_beam, m_stage, parent=root)
    bm_btrim = bmesh_rounded_box(14.8, 1.00, 0.24, bevel_w=0.03, bevel_seg=2, center=(0.0, 0.0, 9.48))
    create_mesh_obj("ArchHeaderGold", bm_btrim, m_gold, parent=root)

    # Patriotic Bunting Scallops under Arch Beam
    for bx in (-4.2, -2.1, 0.0, 2.1, 4.2):
        bm_sc = bmesh.new()
        bmesh.ops.create_cone(bm_sc, cap_ends=True, segments=24, radius1=0.88, radius2=0.88, depth=0.94)
        bmesh.ops.rotate(bm_sc, cent=(0, 0, 0), matrix=Matrix.Rotation(math.pi * 0.5, 3, "X"), verts=bm_sc.verts)
        for v in bm_sc.verts:
            if v.co.z > 0.0:
                v.co.z = 0.0
        bmesh.ops.translate(bm_sc, vec=(bx, 0.0, 8.35), verts=bm_sc.verts)
        create_mesh_obj(f"ArchBunting_{bx}", bm_sc, m_bunt_red if abs(bx) > 1.0 else m_gold, parent=root)

    bm_gmic_body = bmesh.new()
    bmesh.ops.create_cone(bm_gmic_body, cap_ends=True, segments=28, radius1=0.34, radius2=0.48, depth=1.20)
    bmesh.ops.translate(bm_gmic_body, vec=(0.0, 0.0, 10.22), verts=bm_gmic_body.verts)
    create_mesh_obj("CrownMicHandle", bm_gmic_body, m_steel, parent=root)

    bm_gmic_head = bmesh.new()
    bmesh.ops.create_uvsphere(bm_gmic_head, u_segments=32, v_segments=24, radius=0.72)
    bmesh.ops.scale(bm_gmic_head, vec=(1.0, 1.0, 1.25), verts=bm_gmic_head.verts)
    bmesh.ops.translate(bm_gmic_head, vec=(0.0, 0.0, 11.35), verts=bm_gmic_head.verts)
    create_mesh_obj("CrownMicGlobe", bm_gmic_head, m_gold, parent=root)

    export_glb(os.path.join(OUT_DIR, "rally_podium.glb"))


def build_skyline_vista():
    """
    Distant Washington D.C. Monumental Skyline Vista (Washington Monument Obelisk + Capitol Dome + Flanking Towers)
    Follows player Z at a grand horizon distance (-290m) so the avenue always aims toward an epic capital skyline!
    """
    reset_scene()
    m_marble = make_mat("VistaMarble", (0.90, 0.88, 0.84), roughness=0.45)
    m_trim = make_mat("VistaTrim", (0.80, 0.78, 0.73), roughness=0.50)
    m_dome = make_mat("CapitolWhiteDome", (0.94, 0.93, 0.89), roughness=0.38)
    m_beacon = make_mat("MonumentRedBeacon", (1.0, 0.15, 0.10), roughness=0.1, emission=(1.0, 0.12, 0.08), emission_strength=10.0)

    root = create_empty("SkylineVistaRoot")

    # 1. Iconic Washington Monument Obelisk slightly right of avenue axis (X = +26m, height 72m!)
    ob_x = 28.0
    bm_shaft = bmesh.new()
    v0 = [bm_shaft.verts.new((ob_x + dx, dy, 0.0)) for (dx, dy) in [(-3.6, -3.6), (3.6, -3.6), (3.6, 3.6), (-3.6, 3.6)]]
    v1 = [bm_shaft.verts.new((ob_x + dx, dy, 64.0)) for (dx, dy) in [(-2.3, -2.3), (2.3, -2.3), (2.3, 2.3), (-2.3, 2.3)]]
    v_tip = bm_shaft.verts.new((ob_x, 0.0, 72.5))
    for k in range(4):
        kn = (k + 1) % 4
        bm_shaft.faces.new((v0[k], v0[kn], v1[kn], v1[k]))
        bm_shaft.faces.new((v1[k], v1[kn], v_tip))
    bmesh.ops.recalc_face_normals(bm_shaft, faces=bm_shaft.faces)
    create_mesh_obj("WashingtonMonument", bm_shaft, m_marble, parent=root, smooth=False)

    bm_bcn = bmesh.new()
    bmesh.ops.create_uvsphere(bm_bcn, u_segments=14, v_segments=10, radius=0.55)
    bmesh.ops.translate(bm_bcn, vec=(ob_x, 0.0, 72.9), verts=bm_bcn.verts)
    create_mesh_obj("MonumentBeacon", bm_bcn, m_beacon, parent=root)

    # 2. U.S. Capitol Neoclassical Rotunda & Dome slightly left of avenue axis (X = -32m)
    cap_x = -32.0
    bm_cbase = bmesh_rounded_box(46.0, 16.0, 15.0, bevel_w=0.15, bevel_seg=2, center=(cap_x, 0.0, 7.5))
    create_mesh_obj("CapitolWings", bm_cbase, m_trim, parent=root)

    bm_cdrum = bmesh.new()
    bmesh.ops.create_cone(bm_cdrum, cap_ends=True, segments=40, radius1=10.5, radius2=9.8, depth=14.0)
    bmesh.ops.translate(bm_cdrum, vec=(cap_x, 0.0, 21.5), verts=bm_cdrum.verts)
    create_mesh_obj("CapitolDrum", bm_cdrum, m_marble, parent=root)

    bm_cdome = bmesh.new()
    bmesh.ops.create_uvsphere(bm_cdome, u_segments=40, v_segments=24, radius=9.6)
    for v in bm_cdome.verts:
        if v.co.z < 0.0:
            v.co.z = 0.0
        v.co.z *= 1.32
    bmesh.ops.translate(bm_cdome, vec=(cap_x, 0.0, 28.2), verts=bm_cdome.verts)
    create_mesh_obj("CapitolDome", bm_cdome, m_dome, parent=root)

    bm_cup = bmesh.new()
    bmesh.ops.create_cone(bm_cup, cap_ends=True, segments=20, radius1=1.8, radius2=0.4, depth=6.5)
    bmesh.ops.translate(bm_cup, vec=(cap_x, 0.0, 43.5), verts=bm_cup.verts)
    create_mesh_obj("CapitolCupola", bm_cup, m_dome, parent=root)

    export_glb(os.path.join(OUT_DIR, "skyline_vista.glb"))


if __name__ == "__main__":
    build_partitioned_road_segment()
    build_white_house()
    build_rally_podium()
    build_skyline_vista()
