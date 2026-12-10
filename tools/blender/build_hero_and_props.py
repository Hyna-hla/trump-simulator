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
    add_subsurf,
    export_glb,
)

OUT_DIR = os.path.abspath(os.path.join(SCRIPT_DIR, "..", "..", "assets", "models"))


def bmesh_loft_tube(path_pts, radii, segs=16, scale_xy=(1.0, 1.0)):
    """Lofts a smooth closed 3D tube/strand along a list of Vector points with per-station radii."""
    bm = bmesh.new()
    n = len(path_pts)
    loops = []
    prev_up = Vector((0.0, 0.0, 1.0))
    for i in range(n):
        p = Vector(path_pts[i])
        if i == 0:
            tan = (Vector(path_pts[1]) - p).normalized()
        elif i == n - 1:
            tan = (p - Vector(path_pts[i - 1])).normalized()
        else:
            tan = (Vector(path_pts[i + 1]) - Vector(path_pts[i - 1])).normalized()
        if abs(tan.dot(prev_up)) > 0.94:
            prev_up = Vector((0.0, 1.0, 0.0))
        side = tan.cross(prev_up).normalized()
        up = side.cross(tan).normalized()
        prev_up = up
        r = radii[i]
        lp = []
        for s in range(segs):
            ang = 2.0 * math.pi * s / segs
            off = side * (math.cos(ang) * r * scale_xy[0]) + up * (math.sin(ang) * r * scale_xy[1])
            lp.append(bm.verts.new(p + off))
        loops.append(lp)

    for i in range(n - 1):
        for s in range(segs):
            sn = (s + 1) % segs
            bm.faces.new((loops[i][s], loops[i][sn], loops[i + 1][sn], loops[i + 1][s]))

    c0 = bm.verts.new(Vector(path_pts[0]))
    c1 = bm.verts.new(Vector(path_pts[-1]))
    for s in range(segs):
        sn = (s + 1) % segs
        bm.faces.new((c0, loops[0][sn], loops[0][s]))
        bm.faces.new((loops[-1][s], loops[-1][sn], c1))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def build_trump_character():
    """
    Sculpted high-detail stylized-PBR Trump -> Superman rig facing +Y (-> -Z Forward in Godot).
    Seamless tailored suit shoulders, sculpted face & expression, multi-lock swept golden hair,
    hands with fingers/thumbs, laced shoes, and hero gear attachments with zero coplanarity!
    """
    reset_scene()

    m_suit = make_mat("NavySuit", (0.020, 0.038, 0.115), roughness=0.52, coat=0.08)
    m_suit_lapel = make_mat("NavySuitLapel", (0.014, 0.026, 0.082), roughness=0.44, coat=0.14)
    m_shirt = make_mat("WhiteShirt", (0.96, 0.97, 0.99), roughness=0.36)
    m_tie = make_mat("CrimsonTie", (0.84, 0.022, 0.032), roughness=0.26, coat=0.32)
    m_skin = make_mat("WarmSkin", (0.90, 0.57, 0.40), roughness=0.44, subsurface=0.14)
    m_lip = make_mat("WarmLip", (0.85, 0.50, 0.37), roughness=0.40)
    m_hair = make_mat("GoldenHair", (0.97, 0.72, 0.19), roughness=0.34, metallic=0.06, coat=0.22)
    m_hair_hi = make_mat("GoldenHairHighlight", (1.0, 0.82, 0.32), roughness=0.28, metallic=0.08, coat=0.25)
    m_leather = make_mat("BlackShoe", (0.025, 0.025, 0.030), roughness=0.18, coat=0.55)
    m_sole = make_mat("ShoeSoleDark", (0.08, 0.06, 0.05), roughness=0.65)
    m_gold = make_mat("PureGold", (1.0, 0.78, 0.14), roughness=0.15, metallic=0.96, coat=0.35)
    m_cap_red = make_mat("RallyRed", (0.84, 0.028, 0.038), roughness=0.42, coat=0.10)
    m_cape = make_mat("HeroCape", (0.80, 0.022, 0.032), roughness=0.38, coat=0.16)
    m_eye_white = make_mat("EyeWhite", (0.97, 0.97, 0.98), roughness=0.08, coat=0.8)
    m_eye_iris = make_mat("EyeBlue", (0.11, 0.36, 0.72), roughness=0.08, coat=0.8)
    m_eye_pupil = make_mat("EyePupil", (0.01, 0.01, 0.015), roughness=0.04, coat=0.9)
    m_eye_spec = make_mat("EyeCatchlight", (1.0, 1.0, 1.0), roughness=0.02, emission=(1.0, 1.0, 1.0), emission_strength=2.2)
    m_eye_glow = make_mat("HeatVisionGlow", (1.0, 0.34, 0.05), roughness=0.08, emission=(1.0, 0.30, 0.04), emission_strength=14.0)
    m_energy_cyan = make_mat("KryptonCore", (0.20, 0.90, 1.0), roughness=0.08, emission=(0.18, 0.85, 1.0), emission_strength=7.0)

    root = create_empty("CharacterRoot", (0.0, 0.0, 0.0))
    body_pivot = create_empty("BodyPivot", (0.0, 0.0, 0.88), parent=root)

    # 1. Sculpted Tailored Brioni Suit Jacket Torso (anatomical broad shoulders, natural drape, open jacket hem)
    bm_torso = bmesh.new()
    rings = [
        # (z_rel, rx, ry, y_off, shoulder_sq)
        (-0.16, 0.238, 0.172, -0.005, 0.12), # flared jacket skirt hem
        (-0.04, 0.235, 0.178,  0.012, 0.10), # hips / waist button
        (0.08,  0.242, 0.188,  0.016, 0.10), # mid torso
        (0.24,  0.258, 0.186,  0.010, 0.16), # chest pectorals
        (0.39,  0.282, 0.168,  0.000, 0.32), # sculpted tailored shoulder line!
        (0.46,  0.225, 0.138, -0.004, 0.18), # sloped shoulder top
        (0.51,  0.108, 0.098, -0.004, 0.05), # suit collar neck ring
    ]
    segs = 40
    loops = []
    for z_rel, rx, ry, y_off, sq in rings:
        lp = []
        for s in range(segs):
            ang = 2.0 * math.pi * s / segs
            ca, sa = math.cos(ang), math.sin(ang)
            # Subtle superellipse squaring at shoulders for crisp tailored blazer structure
            r_mod = 1.0 + sq * (ca * ca * (1.0 - sa * sa))
            x = ca * rx * r_mod
            y = sa * ry + y_off
            # Slight back curve & open front V indent
            if sa > 0.55 and z_rel < -0.04:
                y -= 0.016 * (( -0.04 - z_rel) / 0.12) * (sa - 0.55)
            lp.append(bm_torso.verts.new((x, y, z_rel)))
        loops.append(lp)
    for i in range(len(loops) - 1):
        for s in range(segs):
            sn = (s + 1) % segs
            bm_torso.faces.new((loops[i][s], loops[i][sn], loops[i + 1][sn], loops[i + 1][s]))
    c_bot = bm_torso.verts.new((0.0, 0.0, -0.165))
    c_top = bm_torso.verts.new((0.0, -0.004, 0.515))
    for s in range(segs):
        sn = (s + 1) % segs
        bm_torso.faces.new((c_bot, loops[0][sn], loops[0][s]))
        bm_torso.faces.new((loops[-1][s], loops[-1][sn], c_top))
    bmesh.ops.recalc_face_normals(bm_torso, faces=bm_torso.faces)
    torso_obj = create_mesh_obj("Torso", bm_torso, m_suit, (0.0, 0.0, 0.0), parent=body_pivot)
    add_subsurf(torso_obj, 1)

    # Crisp White Dress Shirt Plastron & Spread Collar Points (proudly stepped +0.022m)
    bm_shirt = bmesh_rounded_box(0.145, 0.045, 0.34, bevel_w=0.012, bevel_seg=2, center=(0.0, 0.184, 0.30))
    create_mesh_obj("ShirtFront", bm_shirt, m_shirt, parent=torso_obj)

    for side, s_lbl in ((-1.0, "L"), (1.0, "R")):
        # Spread shirt collar points
        bm_col = bmesh_rounded_box(0.068, 0.036, 0.072, bevel_w=0.008, bevel_seg=2)
        bmesh.ops.rotate(bm_col, cent=(0, 0, 0), matrix=Matrix.Rotation(side * 0.42, 3, "Y"), verts=bm_col.verts)
        bmesh.ops.translate(bm_col, vec=(side * 0.052, 0.168, 0.468), verts=bm_col.verts)
        create_mesh_obj(f"CollarPoint_{s_lbl}", bm_col, m_shirt, parent=torso_obj)

        # Notched Suit Jacket Lapels (+0.032m proud of torso!)
        bm_lap = bmesh_rounded_box(0.062, 0.028, 0.34, bevel_w=0.008, bevel_seg=2)
        bmesh.ops.rotate(bm_lap, cent=(0, 0, 0), matrix=Matrix.Rotation(side * 0.25, 3, "Y"), verts=bm_lap.verts)
        bmesh.ops.translate(bm_lap, vec=(side * 0.088, 0.202, 0.275), verts=bm_lap.verts)
        create_mesh_obj(f"Lapel_{s_lbl}", bm_lap, m_suit_lapel, parent=torso_obj)

        # Tailored Blazer Pocket Flaps on hips
        bm_pkt = bmesh_rounded_box(0.095, 0.022, 0.036, bevel_w=0.005, bevel_seg=2)
        bmesh.ops.rotate(bm_pkt, cent=(0, 0, 0), matrix=Matrix.Rotation(side * 0.35, 3, "Z"), verts=bm_pkt.verts)
        bmesh.ops.translate(bm_pkt, vec=(side * 0.168, 0.155, -0.02), verts=bm_pkt.verts)
        create_mesh_obj(f"PocketFlap_{s_lbl}", bm_pkt, m_suit_lapel, parent=torso_obj)

    # Golden American Flag Lapel Pin + Brass Suit Buttons
    bm_pin = bmesh_rounded_box(0.028, 0.015, 0.019, bevel_w=0.003, bevel_seg=2, center=(-0.108, 0.222, 0.355))
    create_mesh_obj("LapelPin", bm_pin, m_gold, parent=torso_obj)
    for bz in (0.09, -0.01):
        bm_btn = bmesh.new()
        bmesh.ops.create_cone(bm_btn, cap_ends=True, segments=16, radius1=0.013, radius2=0.013, depth=0.012)
        bmesh.ops.rotate(bm_btn, cent=(0, 0, 0), matrix=Matrix.Rotation(math.pi * 0.5, 3, "X"), verts=bm_btn.verts)
        bmesh.ops.translate(bm_btn, vec=(-0.035, 0.205, bz), verts=bm_btn.verts)
        create_mesh_obj(f"SuitButton_{'Top' if bz > 0 else 'Bot'}", bm_btn, m_gold, parent=torso_obj)

    # Articulated Extra-Long Crimson Silk Tie (Windsor knot + flowing blade)
    tie_pivot = create_empty("TiePivot", (0.0, 0.214, 0.445), parent=torso_obj)
    bm_knot = bmesh_rounded_box(0.048, 0.032, 0.048, bevel_w=0.010, bevel_seg=2, center=(0.0, 0.012, -0.01))
    create_mesh_obj("TieKnot", bm_knot, m_tie, parent=tie_pivot)

    bm_tie = bmesh.new()
    levels_tie = [
        (-0.028, 0.020, 0.011),
        (-0.18,  0.032, 0.010),
        (-0.38,  0.044, 0.009),
        (-0.48,  0.046, 0.009),
        (-0.54,  0.004, 0.007),
    ]
    t_loops = []
    for zt, xw, yth in levels_tie:
        t_loops.append([
            bm_tie.verts.new((-xw, 0.004, zt)),
            bm_tie.verts.new((xw, 0.004, zt)),
            bm_tie.verts.new((xw * 0.88, 0.004 + yth * 2.0, zt)),
            bm_tie.verts.new((-xw * 0.88, 0.004 + yth * 2.0, zt)),
        ])
    for i in range(len(t_loops) - 1):
        for s in range(4):
            sn = (s + 1) % 4
            bm_tie.faces.new((t_loops[i][s], t_loops[i + 1][s], t_loops[i + 1][sn], t_loops[i][sn]))
    bm_tie.faces.new((t_loops[0][0], t_loops[0][1], t_loops[0][2], t_loops[0][3]))
    bm_tie.faces.new((t_loops[-1][3], t_loops[-1][2], t_loops[-1][1], t_loops[-1][0]))
    bmesh.ops.recalc_face_normals(bm_tie, faces=bm_tie.faces)
    tie_obj = create_mesh_obj("TieBlade", bm_tie, m_tie, parent=tie_pivot)
    add_bevel(tie_obj, 0.003, 2)

    # 2. Sculpted Expressive Head & Iconic Multi-Lock Swept Golden Hair!
    head_pivot = create_empty("HeadPivot", (0.0, 0.005, 0.515), parent=torso_obj)

    bm_neck = bmesh_capsule_limb(0.082, 0.094, 0.13, segs=28, rings=4, z_dir=1.0)
    bmesh.ops.translate(bm_neck, vec=(0.0, -0.005, -0.02), verts=bm_neck.verts)
    create_mesh_obj("Neck", bm_neck, m_skin, parent=head_pivot)

    # Sculpted Head with brow ridge, eye sockets, cheekbones, jaw & chin!
    bm_head = bmesh.new()
    bmesh.ops.create_uvsphere(bm_head, u_segments=48, v_segments=36, radius=0.162)
    for v in bm_head.verts:
        x, y, z = v.co.x, v.co.y, v.co.z
        x *= 0.93
        y *= 1.03
        z *= 1.13
        # Prominent brow ridge at z ~ 0.045, y > 0.10
        if y > 0.08 and 0.025 < z < 0.085:
            brow_f = math.exp(-((z - 0.055) / 0.024) ** 2) * max(0.0, 1.0 - (x / 0.13) ** 2)
            y += 0.016 * brow_f
        # Gentle eye socket recess so eyeballs sit naturally inside orbital rim!
        for sx in (-0.054, 0.054):
            d_eye = math.sqrt(((x - sx) / 0.042) ** 2 + ((z - 0.022) / 0.030) ** 2)
            if y > 0.08 and d_eye < 1.0:
                y -= 0.015 * (1.0 - d_eye * d_eye)
        # Sculpted cheekbones & square charismatic jawline/jowls
        if y > -0.02 and -0.09 < z < 0.01:
            jaw_w = math.exp(-((z + 0.045) / 0.05) ** 2)
            x *= (1.0 + 0.075 * jaw_w)
        # Defined chin prominence
        if y > 0.06 and -0.15 < z < -0.075 and abs(x) < 0.065:
            chin_f = math.exp(-((z + 0.115) / 0.03) ** 2) * (1.0 - (x / 0.065) ** 2)
            y += 0.018 * chin_f
        v.co = Vector((x, y, z))
    bmesh.ops.translate(bm_head, vec=(0.0, 0.008, 0.205), verts=bm_head.verts)
    head_obj = create_mesh_obj("Head", bm_head, m_skin, parent=head_pivot)
    add_subsurf(head_obj, 1)

    # Sculpted Bridge-and-Tip Nose
    nose_pts = [
        (0.0, 0.162, 0.242),
        (0.0, 0.180, 0.218),
        (0.0, 0.196, 0.194),
        (0.0, 0.175, 0.180),
    ]
    bm_nose = bmesh_loft_tube(nose_pts, [0.014, 0.017, 0.022, 0.018], segs=18, scale_xy=(0.95, 1.0))
    create_mesh_obj("NoseBridge", bm_nose, m_skin, parent=head_pivot)
    for sx in (-0.016, 0.016):
        bm_ns = bmesh.new()
        bmesh.ops.create_uvsphere(bm_ns, u_segments=12, v_segments=10, radius=0.013)
        bmesh.ops.translate(bm_ns, vec=(sx, 0.178, 0.186), verts=bm_ns.verts)
        create_mesh_obj(f"Nostril_{'L' if sx < 0 else 'R'}", bm_ns, m_skin, parent=head_pivot)

    # Expressive Confident Smirk / Pursed Mouth (subtle natural lip contour, never looking like a mustache)
    u_lip_pts = [(-0.035, 0.158, 0.147), (0.0, 0.173, 0.150), (0.037, 0.157, 0.150)]
    bm_ulip = bmesh_loft_tube(u_lip_pts, [0.004, 0.0065, 0.004], segs=12)
    create_mesh_obj("UpperLip", bm_ulip, m_lip, parent=head_pivot)

    l_lip_pts = [(-0.032, 0.157, 0.139), (0.0, 0.172, 0.137), (0.034, 0.156, 0.141)]
    bm_llip = bmesh_loft_tube(l_lip_pts, [0.004, 0.0085, 0.004], segs=12)
    create_mesh_obj("LowerLip", bm_llip, m_lip, parent=head_pivot)

    # Detailed 4-Layer Eyes + Upper Eyelids + Sculpted Ears + Angled Brows!
    for side, s_lbl in ((-1.0, "L"), (1.0, "R")):
        ex = side * 0.054
        # Ears with outer helix
        bm_ear = bmesh.new()
        bmesh.ops.create_uvsphere(bm_ear, u_segments=18, v_segments=14, radius=0.035)
        bmesh.ops.scale(bm_ear, vec=(0.42, 0.72, 1.18), verts=bm_ear.verts)
        bmesh.ops.translate(bm_ear, vec=(side * 0.154, -0.004, 0.202), verts=bm_ear.verts)
        create_mesh_obj(f"Ear_{s_lbl}", bm_ear, m_skin, parent=head_pivot)

        # Sclera at y = 0.152
        bm_ew = bmesh.new()
        bmesh.ops.create_uvsphere(bm_ew, u_segments=22, v_segments=16, radius=0.024)
        bmesh.ops.scale(bm_ew, vec=(1.05, 0.62, 0.88), verts=bm_ew.verts)
        bmesh.ops.translate(bm_ew, vec=(ex, 0.152, 0.228), verts=bm_ew.verts)
        create_mesh_obj(f"Eye_{s_lbl}", bm_ew, m_eye_white, parent=head_pivot)

        # Cobalt Iris stepped forward at y = 0.165
        bm_ir = bmesh.new()
        bmesh.ops.create_cone(bm_ir, cap_ends=True, segments=20, radius1=0.013, radius2=0.013, depth=0.006)
        bmesh.ops.rotate(bm_ir, cent=(0, 0, 0), matrix=Matrix.Rotation(math.pi * 0.5, 3, "X"), verts=bm_ir.verts)
        bmesh.ops.translate(bm_ir, vec=(ex, 0.166, 0.228), verts=bm_ir.verts)
        create_mesh_obj(f"Iris_{s_lbl}", bm_ir, m_eye_iris, parent=head_pivot)

        # Deep Black Pupil stepped forward at y = 0.171
        bm_pu = bmesh.new()
        bmesh.ops.create_cone(bm_pu, cap_ends=True, segments=16, radius1=0.0068, radius2=0.0068, depth=0.005)
        bmesh.ops.rotate(bm_pu, cent=(0, 0, 0), matrix=Matrix.Rotation(math.pi * 0.5, 3, "X"), verts=bm_pu.verts)
        bmesh.ops.translate(bm_pu, vec=(ex, 0.171, 0.228), verts=bm_pu.verts)
        create_mesh_obj(f"Pupil_{s_lbl}", bm_pu, m_eye_pupil, parent=head_pivot)

        # Crisp Corneal Catchlight Glint at y = 0.175
        bm_sp = bmesh.new()
        bmesh.ops.create_uvsphere(bm_sp, u_segments=10, v_segments=8, radius=0.0032)
        bmesh.ops.translate(bm_sp, vec=(ex - side * 0.004, 0.175, 0.233), verts=bm_sp.verts)
        create_mesh_obj(f"EyeGlint_{s_lbl}", bm_sp, m_eye_spec, parent=head_pivot)

        # Upper Eyelid crease
        lid_pts = [(ex - 0.025, 0.154, 0.232), (ex, 0.168, 0.242), (ex + 0.025, 0.154, 0.232)]
        bm_lid = bmesh_loft_tube(lid_pts, [0.004, 0.006, 0.004], segs=12)
        create_mesh_obj(f"UpperLid_{s_lbl}", bm_lid, m_skin, parent=head_pivot)

        # Expressive Golden Eyebrows (confident angled arch!)
        brow_pts = [
            (side * 0.024, 0.168, 0.254),
            (side * 0.056, 0.172, 0.264),
            (side * 0.088, 0.154, 0.255),
        ]
        bm_brow = bmesh_loft_tube(brow_pts, [0.009, 0.011, 0.006], segs=12, scale_xy=(1.2, 0.7))
        create_mesh_obj(f"Brow_{s_lbl}", bm_brow, m_hair, parent=head_pivot)

        # Toggleable Superman Heat-Vision Eye Emitters
        bm_glow = bmesh.new()
        bmesh.ops.create_uvsphere(bm_glow, u_segments=16, v_segments=12, radius=0.019)
        bmesh.ops.translate(bm_glow, vec=(ex, 0.180, 0.228), verts=bm_glow.verts)
        create_mesh_obj(f"Gear_EyeGlow{s_lbl}", bm_glow, m_eye_glow, parent=head_pivot)

    # Iconic Sculpted Multi-Lock Swept Golden Pompadour Hair!
    hair_grp = create_empty("HairSculptGroup", (0.0, 0.0, 0.0), parent=head_pivot)
    # Base sculpted hair volume covering crown, back nape, and feathered temples
    bm_hbase = bmesh.new()
    bmesh.ops.create_uvsphere(bm_hbase, u_segments=36, v_segments=26, radius=0.172)
    for v in bm_hbase.verts:
        # Leave face clear while hugging back of head & temples naturally
        if v.co.y > 0.02 and v.co.z < 0.065:
            v.co.y = 0.02
            v.co.z = max(v.co.z, 0.04)
        if v.co.z < -0.075:
            v.co.z = -0.075
        v.co.x *= 1.03
        v.co.z *= 1.05
    bmesh.ops.translate(bm_hbase, vec=(0.0, -0.006, 0.236), verts=bm_hbase.verts)
    hb_obj = create_mesh_obj("HairCapBase", bm_hbase, m_hair, parent=hair_grp)
    add_subsurf(hb_obj, 1)

    # Signature Sweeping Pompadour Front Wave Locks (lofted organic strands!)
    pomp_locks = [
        # Main front sweeping overhang wave (left -> center -> right crest!)
        ([(-0.125, 0.07, 0.31), (-0.05, 0.165, 0.355), (0.04, 0.195, 0.365), (0.125, 0.135, 0.335), (0.155, 0.03, 0.285)],
         [0.030, 0.048, 0.052, 0.040, 0.022], m_hair_hi),
        # Upper crown swept crest
        ([(-0.11, 0.01, 0.345), (-0.02, 0.125, 0.392), (0.07, 0.145, 0.388), (0.14, 0.05, 0.340)],
         [0.032, 0.046, 0.044, 0.025], m_hair),
        # Mid-crown volume wave sweeping back-right
        ([(-0.10, -0.07, 0.355), (0.0, 0.03, 0.402), (0.09, 0.04, 0.382), (0.145, -0.05, 0.320)],
         [0.034, 0.048, 0.042, 0.026], m_hair_hi),
        # Left feathered temple sweep back over left ear
        ([(-0.135, 0.09, 0.285), (-0.166, 0.01, 0.272), (-0.160, -0.09, 0.252), (-0.115, -0.155, 0.225)],
         [0.026, 0.034, 0.032, 0.020], m_hair),
        # Right feathered temple sweep back over right ear
        ([(0.135, 0.09, 0.285), (0.168, 0.01, 0.272), (0.162, -0.09, 0.252), (0.115, -0.155, 0.225)],
         [0.026, 0.034, 0.032, 0.020], m_hair_hi),
        # Rear layered ducktail waves (looks great from gameplay follow camera!)
        ([(-0.09, -0.145, 0.295), (0.0, -0.175, 0.285), (0.09, -0.145, 0.295)],
         [0.028, 0.038, 0.028], m_hair_hi),
        ([(-0.08, -0.140, 0.235), (0.0, -0.168, 0.222), (0.08, -0.140, 0.235)],
         [0.024, 0.034, 0.024], m_hair),
    ]
    for l_idx, (pts, rads, mat_h) in enumerate(pomp_locks):
        bm_lk = bmesh_loft_tube(pts, rads, segs=16, scale_xy=(1.25, 0.78))
        create_mesh_obj(f"HairLock_{l_idx}", bm_lk, mat_h, parent=hair_grp)

    # Toggleable Gear: Structured 6-Panel Red Rally Cap (fits cleanly over crown)
    cap_root = create_empty("Gear_RedCap", (0.0, 0.012, 0.325), parent=head_pivot)
    bm_crown = bmesh.new()
    bmesh.ops.create_uvsphere(bm_crown, u_segments=36, v_segments=18, radius=0.188)
    for v in bm_crown.verts:
        if v.co.z < -0.01:
            v.co.z = -0.01
        v.co.z *= 0.80
        v.co.y *= 1.06
    create_mesh_obj("CapCrown", bm_crown, m_cap_red, parent=cap_root)

    # Top cap button + curved stitched visor brim
    bm_cbtn = bmesh.new()
    bmesh.ops.create_uvsphere(bm_cbtn, u_segments=12, v_segments=8, radius=0.018)
    bmesh.ops.translate(bm_cbtn, vec=(0.0, 0.0, 0.152), verts=bm_cbtn.verts)
    create_mesh_obj("CapTopButton", bm_cbtn, m_gold, parent=cap_root)

    brim_pts = [(-0.125, 0.135, 0.002), (-0.065, 0.215, 0.012), (0.0, 0.242, 0.016), (0.065, 0.215, 0.012), (0.125, 0.135, 0.002)]
    bm_brim = bmesh_loft_tube(brim_pts, [0.028, 0.048, 0.056, 0.048, 0.028], segs=16, scale_xy=(1.4, 0.22))
    create_mesh_obj("CapCurvedBrim", bm_brim, m_cap_red, parent=cap_root)

    bm_badge = bmesh_rounded_box(0.145, 0.024, 0.056, bevel_w=0.006, bevel_seg=2, center=(0.0, 0.196, 0.068))
    create_mesh_obj("CapFrontBadge", bm_badge, m_shirt, parent=cap_root)
    bm_btrim = bmesh_rounded_box(0.155, 0.018, 0.012, bevel_w=0.003, bevel_seg=1, center=(0.0, 0.198, 0.035))
    create_mesh_obj("CapGoldStripe", bm_btrim, m_gold, parent=cap_root)

    # 3. Seamless Articulated Arms + Sculpted Hands with Fingers & Thumbs (NO ball shoulders!)
    for side, s_name in ((-1.0, "L"), (1.0, "R")):
        arm_piv = create_empty(f"Arm{s_name}", (side * 0.248, 0.0, 0.405), parent=torso_obj)
        # Sculpted curved suit sleeve with slight natural elbow bend (+Y)
        sleeve_pts = [
            (0.0, 0.0, 0.02),
            (side * 0.018, 0.005, -0.14),
            (side * 0.022, 0.022, -0.27),
            (side * 0.016, 0.048, -0.46),
        ]
        bm_slv = bmesh_loft_tube(sleeve_pts, [0.084, 0.074, 0.068, 0.060], segs=24)
        create_mesh_obj(f"Sleeve{s_name}", bm_slv, m_suit, parent=arm_piv)

        # Crisp French shirt cuff + gold cufflink
        cuff_pts = [(side * 0.016, 0.048, -0.46), (side * 0.015, 0.055, -0.505)]
        bm_cuff = bmesh_loft_tube(cuff_pts, [0.056, 0.054], segs=20)
        create_mesh_obj(f"Cuff{s_name}", bm_cuff, m_shirt, parent=arm_piv)

        # Sculpted Hand: Palm + 4 curled fingers + distinct thumb!
        hand_grp = create_empty(f"HandGrp{s_name}", (side * 0.015, 0.058, -0.548), parent=arm_piv)
        bm_palm = bmesh_rounded_box(0.056, 0.078, 0.082, bevel_w=0.018, bevel_seg=3, center=(0.0, 0.0, 0.0))
        create_mesh_obj(f"Palm{s_name}", bm_palm, m_skin, parent=hand_grp)
        for fi in range(4):
            fy = -0.024 + fi * 0.016
            bm_fg = bmesh_rounded_box(0.046, 0.015, 0.042, bevel_w=0.006, bevel_seg=2, center=(-side * 0.014, fy, -0.044))
            create_mesh_obj(f"Finger{s_name}_{fi}", bm_fg, m_skin, parent=hand_grp)
        bm_th = bmesh_rounded_box(0.024, 0.046, 0.026, bevel_w=0.008, bevel_seg=2, center=(-side * 0.026, 0.036, -0.012))
        create_mesh_obj(f"Thumb{s_name}", bm_th, m_skin, parent=hand_grp)

    # 4. Articulated Tailored Trousers + Wingtip Dress Shoes + Winged Golden High-Top Sneakers!
    for side, s_name in ((-1.0, "L"), (1.0, "R")):
        leg_piv = create_empty(f"Leg{s_name}", (side * 0.115, 0.0, -0.08), parent=body_pivot)
        leg_pts = [
            (0.0, 0.0, 0.02),
            (0.0, 0.010, -0.34),
            (0.0, -0.006, -0.71),
        ]
        bm_pant = bmesh_loft_tube(leg_pts, [0.102, 0.084, 0.072], segs=24, scale_xy=(0.94, 1.06))
        create_mesh_obj(f"Trouser{s_name}", bm_pant, m_suit_lapel, parent=leg_piv)

        # Standard Sculpted Oxford Dress Shoe (sole sits cleanly at z = -0.80 -> world Y = 0.0!)
        std_grp = create_empty(f"StdShoe{s_name}", (0.0, 0.0, 0.0), parent=leg_piv)
        bm_vamp = bmesh_rounded_box(0.108, 0.245, 0.076, bevel_w=0.026, bevel_seg=3, center=(0.0, 0.052, -0.748))
        create_mesh_obj(f"OxfordUpper{s_name}", bm_vamp, m_leather, parent=std_grp)
        bm_sole = bmesh_rounded_box(0.116, 0.258, 0.022, bevel_w=0.006, bevel_seg=2, center=(0.0, 0.052, -0.789))
        create_mesh_obj(f"OxfordSole{s_name}", bm_sole, m_sole, parent=std_grp)

        # Toggleable Upgrade: Winged Golden High-Top Victory Sneakers!
        gold_shoe_grp = create_empty(f"Gear_GoldShoe{s_name}", (0.0, 0.0, 0.0), parent=leg_piv)
        bm_gup = bmesh_rounded_box(0.124, 0.268, 0.118, bevel_w=0.026, bevel_seg=3, center=(0.0, 0.055, -0.728))
        create_mesh_obj(f"GoldSneakerUpper{s_name}", bm_gup, m_gold, parent=gold_shoe_grp)
        bm_gcol = bmesh_rounded_box(0.116, 0.135, 0.055, bevel_w=0.015, bevel_seg=2, center=(0.0, 0.005, -0.658))
        create_mesh_obj(f"GoldSneakerCollar{s_name}", bm_gcol, m_cap_red, parent=gold_shoe_grp)
        bm_gsol = bmesh_rounded_box(0.134, 0.282, 0.030, bevel_w=0.008, bevel_seg=2, center=(0.0, 0.056, -0.785))
        create_mesh_obj(f"GoldSneakerSole{s_name}", bm_gsol, m_shirt, parent=gold_shoe_grp)
        # Raised Golden Wing Relief on outer side of sneaker
        bm_wing = bmesh_rounded_box(0.018, 0.12, 0.048, bevel_w=0.005, bevel_seg=2, center=(side * 0.068, 0.045, -0.715))
        create_mesh_obj(f"SneakerWing{s_name}", bm_wing, m_energy_cyan, parent=gold_shoe_grp)

    # 5. Toggleable Upgrade: Gear_ArmorChest (5-Sided Diamond Superman Crest + Eagle Pauldrons + Hero Belt)
    armor_grp = create_empty("Gear_ArmorChest", (0.0, 0.0, 0.0), parent=torso_obj)
    # Iconic 5-sided Superman Diamond Shield on Chest (+0.058m proud of chest!)
    bm_dia = bmesh.new()
    dia_xy = [(-0.135, 0.355), (0.135, 0.355), (0.165, 0.285), (0.0, 0.165), (-0.165, 0.285)]
    vf = [bm_dia.verts.new((dx, 0.252, dz)) for (dx, dz) in dia_xy]
    vb = [bm_dia.verts.new((dx * 1.05, 0.215, dz)) for (dx, dz) in dia_xy]
    bm_dia.faces.new(vf)
    bm_dia.faces.new(list(reversed(vb)))
    for k in range(5):
        kn = (k + 1) % 5
        bm_dia.faces.new((vb[k], vb[kn], vf[kn], vf[k]))
    bmesh.ops.recalc_face_normals(bm_dia, faces=bm_dia.faces)
    dia_obj = create_mesh_obj("DiamondShieldPlaque", bm_dia, m_gold, parent=armor_grp)
    add_bevel(dia_obj, 0.006, 2)

    # Glowing 'T' Hero Emblem stepped +0.016m forward of plaque
    bm_t1 = bmesh_rounded_box(0.155, 0.020, 0.032, bevel_w=0.005, bevel_seg=2, center=(0.0, 0.264, 0.322))
    create_mesh_obj("CrestTTop", bm_t1, m_cap_red, parent=armor_grp)
    bm_t2 = bmesh_rounded_box(0.040, 0.020, 0.115, bevel_w=0.005, bevel_seg=2, center=(0.0, 0.264, 0.262))
    create_mesh_obj("CrestTStem", bm_t2, m_cap_red, parent=armor_grp)

    # Sculpted Golden Hero Belt + Diamond Buckle
    bm_belt = bmesh.new()
    bmesh.ops.create_cone(bm_belt, cap_ends=True, segments=36, radius1=0.256, radius2=0.256, depth=0.052)
    bmesh.ops.scale(bm_belt, vec=(1.0, 0.78, 1.0), verts=bm_belt.verts)
    bmesh.ops.translate(bm_belt, vec=(0.0, 0.014, 0.025), verts=bm_belt.verts)
    create_mesh_obj("HeroBelt", bm_belt, m_gold, parent=armor_grp)
    bm_bkl = bmesh_rounded_box(0.085, 0.035, 0.075, bevel_w=0.010, bevel_seg=2, center=(0.0, 0.218, 0.025))
    create_mesh_obj("HeroBuckle", bm_bkl, m_energy_cyan, parent=armor_grp)

    # Layered Eagle-Wing Shoulder Pauldrons
    for side, s_name in ((-1.0, "L"), (1.0, "R")):
        bm_paul = bmesh.new()
        bmesh.ops.create_uvsphere(bm_paul, u_segments=24, v_segments=14, radius=0.105)
        for v in bm_paul.verts:
            if v.co.z < -0.01:
                v.co.z = -0.01
            v.co.z *= 0.62
            v.co.x *= 1.18
        bmesh.ops.rotate(bm_paul, cent=(0, 0, 0), matrix=Matrix.Rotation(-side * 0.22, 3, "Y"), verts=bm_paul.verts)
        bmesh.ops.translate(bm_paul, vec=(side * 0.265, 0.0, 0.442), verts=bm_paul.verts)
        create_mesh_obj(f"Pauldron{s_name}", bm_paul, m_gold, parent=armor_grp)

    # 6. Toggleable Upgrade: Gear_Cape (High-Density Flowing Sculpted Crimson Superman Cape!)
    cape_pivot = create_empty("Gear_Cape", (0.0, -0.152, 0.445), parent=torso_obj)
    bm_cape = bmesh.new()
    rows_c, cols_c = 22, 24
    grid_v = []
    for r in range(rows_c + 1):
        tr = r / rows_c
        w_half = 0.21 + 0.38 * (tr ** 0.88)
        z_c = -1.22 * tr
        y_c = -0.025 - 0.18 * (tr ** 1.25)
        row_top, row_bot = [], []
        for c in range(cols_c + 1):
            tc = (c / cols_c) * 2.0 - 1.0
            pleat = 0.028 * math.sin(tc * math.pi * 4.0) * (0.20 + 0.80 * tr)
            x = tc * w_half
            y = y_c + pleat
            z = z_c + 0.025 * (1.0 - tc * tc)
            row_top.append(bm_cape.verts.new((x, y + 0.007, z)))
            row_bot.append(bm_cape.verts.new((x, y - 0.007, z)))
        grid_v.append((row_top, row_bot))
    for r in range(rows_c):
        t0, b0 = grid_v[r]
        t1, b1 = grid_v[r + 1]
        for c in range(cols_c):
            bm_cape.faces.new((t0[c], t0[c + 1], t1[c + 1], t1[c]))
            bm_cape.faces.new((b0[c], b1[c], b1[c + 1], b0[c + 1]))
        bm_cape.faces.new((t0[0], t1[0], b1[0], b0[0]))
        bm_cape.faces.new((t0[-1], b0[-1], b1[-1], t1[-1]))
    for c in range(cols_c):
        bm_cape.faces.new((grid_v[0][0][c], grid_v[0][1][c], grid_v[0][1][c + 1], grid_v[0][0][c + 1]))
        bm_cape.faces.new((grid_v[-1][0][c], grid_v[-1][0][c + 1], grid_v[-1][1][c + 1], grid_v[-1][1][c]))
    bmesh.ops.recalc_face_normals(bm_cape, faces=bm_cape.faces)
    create_mesh_obj("SupermanCapeMesh", bm_cape, m_cape, parent=cape_pivot)

    for side in (-1.0, 1.0):
        bm_clasp = bmesh.new()
        bmesh.ops.create_cone(bm_clasp, cap_ends=True, segments=24, radius1=0.044, radius2=0.038, depth=0.024)
        bmesh.ops.rotate(bm_clasp, cent=(0, 0, 0), matrix=Matrix.Rotation(math.pi * 0.5, 3, "X"), verts=bm_clasp.verts)
        bmesh.ops.translate(bm_clasp, vec=(side * 0.165, 0.02, 0.012), verts=bm_clasp.verts)
        create_mesh_obj(f"CapeClasp_{'L' if side < 0 else 'R'}", bm_clasp, m_gold, parent=cape_pivot)

    export_glb(os.path.join(OUT_DIR, "trump_character.glb"))


def build_coin_dollar():
    """Gleaming beveled Presidential Gold Coin with star crown & raised '$' relief."""
    reset_scene()
    m_gold = make_mat("CoinGold", (1.0, 0.78, 0.14), roughness=0.14, metallic=0.97, coat=0.35)
    m_rim = make_mat("CoinBrightGold", (1.0, 0.88, 0.36), roughness=0.09, metallic=0.99, emission=(0.45, 0.30, 0.03), emission_strength=0.55)

    root = create_empty("CoinRoot")
    bm_disc = bmesh.new()
    bmesh.ops.create_cone(bm_disc, cap_ends=True, cap_tris=False, segments=48, radius1=0.40, radius2=0.40, depth=0.085)
    bmesh.ops.rotate(bm_disc, cent=(0, 0, 0), matrix=Matrix.Rotation(math.pi * 0.5, 3, "X"), verts=bm_disc.verts)
    disc_obj = create_mesh_obj("CoinDisc", bm_disc, m_gold, (0.0, 0.0, 0.48), parent=root)
    add_bevel(disc_obj, 0.012, 3)

    bm_torus = bmesh.new()
    segs_u, segs_v = 48, 16
    R, r = 0.385, 0.054
    loops = []
    for u in range(segs_u):
        au = 2.0 * math.pi * u / segs_u
        cu, su = math.cos(au), math.sin(au)
        lp = [bm_torus.verts.new(((R + r * math.cos(2 * math.pi * v / segs_v)) * cu, r * math.sin(2 * math.pi * v / segs_v), (R + r * math.cos(2 * math.pi * v / segs_v)) * su + 0.48)) for v in range(segs_v)]
        loops.append(lp)
    for u in range(segs_u):
        un = (u + 1) % segs_u
        for v in range(segs_v):
            vn = (v + 1) % segs_v
            bm_torus.faces.new((loops[u][v], loops[un][v], loops[un][vn], loops[u][vn]))
    bmesh.ops.recalc_face_normals(bm_torus, faces=bm_torus.faces)
    create_mesh_obj("CoinRim", bm_torus, m_rim, parent=root)

    for side in (-1.0, 1.0):
        y_c = side * 0.056
        bm_bar = bmesh_rounded_box(0.048, 0.038, 0.46, bevel_w=0.008, bevel_seg=2, center=(0.0, y_c, 0.48))
        create_mesh_obj(f"DollarStem_{'F' if side > 0 else 'B'}", bm_bar, m_rim, parent=root)
        bars = [
            (0.0, 0.61, 0.22, 0.052),
            (0.0, 0.48, 0.22, 0.052),
            (0.0, 0.35, 0.22, 0.052),
            (-0.088, 0.545, 0.052, 0.13),
            (0.088, 0.415, 0.052, 0.13),
        ]
        for idx, (bx, bz, sx, sz) in enumerate(bars):
            bm_s = bmesh_rounded_box(sx, 0.036, sz, bevel_w=0.007, bevel_seg=2, center=(bx, y_c, bz))
            create_mesh_obj(f"DollarSeg_{'F' if side > 0 else 'B'}_{idx}", bm_s, m_rim, parent=root)

    export_glb(os.path.join(OUT_DIR, "coin_dollar.glb"))


def build_cash_briefcase():
    reset_scene()
    m_case = make_mat("CaseLeather", (0.11, 0.07, 0.045), roughness=0.32, coat=0.35)
    m_gold = make_mat("BullionGold", (1.0, 0.78, 0.14), roughness=0.13, metallic=0.98, emission=(0.35, 0.24, 0.02), emission_strength=0.45)
    m_cash = make_mat("DollarGreen", (0.14, 0.56, 0.22), roughness=0.45)

    root = create_empty("BriefcaseRoot")
    bm_body = bmesh_rounded_box(0.74, 0.23, 0.50, bevel_w=0.028, bevel_seg=3, center=(0.0, 0.0, 0.30))
    create_mesh_obj("CaseBody", bm_body, m_case, parent=root)

    for sx in (-1.0, 1.0):
        bm_strap = bmesh_rounded_box(0.062, 0.262, 0.53, bevel_w=0.008, bevel_seg=2, center=(sx * 0.22, 0.0, 0.30))
        create_mesh_obj(f"GoldStrap_{'L' if sx < 0 else 'R'}", bm_strap, m_gold, parent=root)
    bm_h1 = bmesh_rounded_box(0.24, 0.045, 0.045, bevel_w=0.01, bevel_seg=2, center=(0.0, 0.0, 0.63))
    create_mesh_obj("HandleBar", bm_h1, m_gold, parent=root)
    for sx in (-1.0, 1.0):
        bm_hp = bmesh_rounded_box(0.04, 0.04, 0.09, bevel_w=0.008, bevel_seg=2, center=(sx * 0.095, 0.0, 0.585))
        create_mesh_obj(f"HandlePost_{'L' if sx < 0 else 'R'}", bm_hp, m_gold, parent=root)
    for sy in (-1.0, 1.0):
        bm_med = bmesh_rounded_box(0.20, 0.032, 0.20, bevel_w=0.01, bevel_seg=2, center=(0.0, sy * 0.132, 0.30))
        create_mesh_obj(f"CenterPlaque_{'F' if sy > 0 else 'B'}", bm_med, m_cash, parent=root)

    export_glb(os.path.join(OUT_DIR, "cash_briefcase.glb"))


def build_shield_pickup():
    reset_scene()
    m_core = make_mat("CoreCyan", (0.18, 0.90, 1.0), roughness=0.08, emission=(0.15, 0.85, 1.0), emission_strength=6.5)
    m_gold = make_mat("GyroGold", (1.0, 0.80, 0.18), roughness=0.16, metallic=0.96)

    root = create_empty("ShieldRoot")
    bm_ico = bmesh.new()
    bmesh.ops.create_icosphere(bm_ico, subdivisions=2, radius=0.25)
    bmesh.ops.translate(bm_ico, vec=(0.0, 0.0, 0.52), verts=bm_ico.verts)
    create_mesh_obj("EnergyCore", bm_ico, m_core, parent=root)

    for idx, rot_ang in enumerate((0.48, -0.48)):
        bm_ring = bmesh.new()
        segs_u, segs_v = 40, 12
        R = 0.40 + idx * 0.065
        r = 0.028
        loops = []
        for u in range(segs_u):
            au = 2.0 * math.pi * u / segs_u
            cu, su = math.cos(au), math.sin(au)
            lp = [bm_ring.verts.new(((R + r * math.cos(2 * math.pi * v / segs_v)) * cu, r * math.sin(2 * math.pi * v / segs_v), (R + r * math.cos(2 * math.pi * v / segs_v)) * su)) for v in range(segs_v)]
            loops.append(lp)
        for u in range(segs_u):
            un = (u + 1) % segs_u
            for v in range(segs_v):
                vn = (v + 1) % segs_v
                bm_ring.faces.new((loops[u][v], loops[un][v], loops[un][vn], loops[u][vn]))
        bmesh.ops.rotate(bm_ring, cent=(0, 0, 0), matrix=Matrix.Rotation(rot_ang, 3, "Y"), verts=bm_ring.verts)
        bmesh.ops.translate(bm_ring, vec=(0.0, 0.0, 0.52), verts=bm_ring.verts)
        bmesh.ops.recalc_face_normals(bm_ring, faces=bm_ring.faces)
        create_mesh_obj(f"GyroRing_{idx}", bm_ring, m_gold, parent=root)

    export_glb(os.path.join(OUT_DIR, "shield_pickup.glb"))


if __name__ == "__main__":
    build_trump_character()
    build_coin_dollar()
    build_cash_briefcase()
    build_shield_pickup()
