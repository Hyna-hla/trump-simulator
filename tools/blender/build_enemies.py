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


def build_enemy_sniper():
    """Detailed Black-Ops Marksman in tactical vest, headset, sunglasses, aiming Barrett-style sniper rifle."""
    reset_scene()
    m_suit = make_mat("AgentSuit", (0.035, 0.04, 0.055), roughness=0.52)
    m_vest = make_mat("TacVest", (0.08, 0.09, 0.11), roughness=0.68)
    m_shirt = make_mat("AgentShirt", (0.88, 0.89, 0.92), roughness=0.45)
    m_tie = make_mat("AgentBlackTie", (0.02, 0.02, 0.025), roughness=0.35)
    m_skin = make_mat("AgentSkin", (0.82, 0.58, 0.44), roughness=0.46, subsurface=0.15)
    m_hair = make_mat("AgentDarkHair", (0.06, 0.045, 0.035), roughness=0.48)
    m_metal = make_mat("Gunmetal", (0.14, 0.16, 0.19), roughness=0.25, metallic=0.90)
    m_lens = make_mat("LaserScopeRed", (1.0, 0.10, 0.08), roughness=0.08, emission=(1.0, 0.08, 0.06), emission_strength=9.0)
    m_shades = make_mat("DarkShades", (0.015, 0.018, 0.025), roughness=0.06, coat=0.85)

    root = create_empty("SniperRoot")

    # Legs + Combat Boots in firing stance
    for sx, s_lbl in ((-0.15, "L"), (0.15, "R")):
        y_off = -0.06 if sx < 0 else 0.08
        bm_leg = bmesh_capsule_limb(0.092, 0.070, 0.78, segs=20, rings=5, z_dir=1.0)
        bmesh.ops.translate(bm_leg, vec=(sx, y_off, 0.08), verts=bm_leg.verts)
        create_mesh_obj(f"AgentLeg_{s_lbl}", bm_leg, m_suit, parent=root)

        bm_boot = bmesh_rounded_box(0.11, 0.24, 0.09, bevel_w=0.02, bevel_seg=2, center=(sx, y_off + 0.04, 0.045))
        create_mesh_obj(f"AgentBoot_{s_lbl}", bm_boot, m_vest, parent=root)

    # Tailored Torso + Tactical Kevlar Vest & Mag Pouches
    bm_torso = bmesh_rounded_box(0.42, 0.26, 0.60, bevel_w=0.06, bevel_seg=3, center=(0.0, 0.0, 1.14))
    create_mesh_obj("AgentTorso", bm_torso, m_suit, parent=root)

    bm_vest = bmesh_rounded_box(0.45, 0.30, 0.40, bevel_w=0.03, bevel_seg=2, center=(0.0, 0.0, 1.16))
    create_mesh_obj("TacticalVest", bm_vest, m_vest, parent=root)

    for px in (-0.12, 0.0, 0.12):
        bm_pouch = bmesh_rounded_box(0.08, 0.05, 0.12, bevel_w=0.01, bevel_seg=2, center=(px, 0.175, 1.08))
        create_mesh_obj(f"MagPouch_{px}", bm_pouch, m_metal, parent=root)

    bm_v = bmesh_rounded_box(0.13, 0.04, 0.18, bevel_w=0.008, bevel_seg=2, center=(0.0, 0.145, 1.35))
    create_mesh_obj("AgentCollar", bm_v, m_shirt, parent=root)

    # Head + Cropped Hair + Wrap-around Sunglasses + Tactical Earpiece
    bm_head = bmesh.new()
    bmesh.ops.create_uvsphere(bm_head, u_segments=28, v_segments=20, radius=0.145)
    bmesh.ops.scale(bm_head, vec=(0.94, 1.02, 1.10), verts=bm_head.verts)
    bmesh.ops.translate(bm_head, vec=(0.0, 0.02, 1.60), verts=bm_head.verts)
    create_mesh_obj("AgentHead", bm_head, m_skin, parent=root)

    bm_hc = bmesh.new()
    bmesh.ops.create_uvsphere(bm_hc, u_segments=24, v_segments=14, radius=0.152)
    for v in bm_hc.verts:
        if v.co.z < 0.02 and v.co.y > -0.02:
            v.co.z = 0.02
    bmesh.ops.translate(bm_hc, vec=(0.0, 0.01, 1.63), verts=bm_hc.verts)
    create_mesh_obj("AgentHair", bm_hc, m_hair, parent=root)

    bm_vis = bmesh_rounded_box(0.24, 0.09, 0.058, bevel_w=0.016, bevel_seg=2, center=(0.0, 0.142, 1.615))
    create_mesh_obj("AgentSunglasses", bm_vis, m_shades, parent=root)

    # Articulated Arms aiming Anti-Materiel Sniper Rifle (+Y)
    for sx, s_lbl in ((-0.23, "L"), (0.23, "R")):
        bm_arm = bmesh_capsule_limb(0.068, 0.054, 0.54, segs=18, rings=4, z_dir=1.0)
        bmesh.ops.rotate(bm_arm, cent=(0, 0, 0), matrix=Matrix.Rotation(-1.38, 3, "X"), verts=bm_arm.verts)
        bmesh.ops.rotate(bm_arm, cent=(0, 0, 0), matrix=Matrix.Rotation(-sx * 0.95, 3, "Z"), verts=bm_arm.verts)
        bmesh.ops.translate(bm_arm, vec=(sx, 0.04, 1.35), verts=bm_arm.verts)
        create_mesh_obj(f"AgentArm_{s_lbl}", bm_arm, m_suit, parent=root)

    # Detailed Barrett-style Sniper Rifle: Buttstock, Receiver, Magazine, Fluted Barrel, Muzzle Brake, Scope
    bm_stk = bmesh_rounded_box(0.06, 0.34, 0.14, bevel_w=0.01, bevel_seg=2, center=(0.04, 0.08, 1.34))
    create_mesh_obj("RifleStock", bm_stk, m_vest, parent=root)

    bm_rec = bmesh_rounded_box(0.082, 0.62, 0.125, bevel_w=0.012, bevel_seg=2, center=(0.04, 0.50, 1.37))
    create_mesh_obj("RifleReceiver", bm_rec, m_metal, parent=root)

    bm_mag = bmesh_rounded_box(0.055, 0.14, 0.18, bevel_w=0.008, bevel_seg=2, center=(0.04, 0.48, 1.24))
    create_mesh_obj("RifleMag", bm_mag, m_vest, parent=root)

    bm_brl = bmesh.new()
    bmesh.ops.create_cone(bm_brl, cap_ends=True, segments=20, radius1=0.026, radius2=0.021, depth=0.92)
    bmesh.ops.rotate(bm_brl, cent=(0, 0, 0), matrix=Matrix.Rotation(-math.pi * 0.5, 3, "X"), verts=bm_brl.verts)
    bmesh.ops.translate(bm_brl, vec=(0.04, 1.22, 1.39), verts=bm_brl.verts)
    create_mesh_obj("RifleBarrel", bm_brl, m_metal, parent=root)

    bm_brk = bmesh_rounded_box(0.085, 0.14, 0.065, bevel_w=0.008, bevel_seg=2, center=(0.04, 1.70, 1.39))
    create_mesh_obj("MuzzleBrake", bm_brk, m_metal, parent=root)

    bm_scp = bmesh.new()
    bmesh.ops.create_cone(bm_scp, cap_ends=True, segments=20, radius1=0.038, radius2=0.048, depth=0.38)
    bmesh.ops.rotate(bm_scp, cent=(0, 0, 0), matrix=Matrix.Rotation(-math.pi * 0.5, 3, "X"), verts=bm_scp.verts)
    bmesh.ops.translate(bm_scp, vec=(0.04, 0.52, 1.49), verts=bm_scp.verts)
    create_mesh_obj("RifleScope", bm_scp, m_metal, parent=root)

    bm_lsr = bmesh.new()
    bmesh.ops.create_uvsphere(bm_lsr, u_segments=14, v_segments=10, radius=0.032)
    bmesh.ops.translate(bm_lsr, vec=(0.04, 0.72, 1.49), verts=bm_lsr.verts)
    create_mesh_obj("ScopeLaserLens", bm_lsr, m_lens, parent=root)

    export_glb(os.path.join(OUT_DIR, "enemy_sniper.glb"))


def build_enemy_drone():
    """Predator Quad-Rotor Hunter-Killer Drone with armored carapace & twin gatling pods."""
    reset_scene()
    m_carb = make_mat("DroneCarbon", (0.08, 0.09, 0.12), roughness=0.30, metallic=0.72)
    m_armor = make_mat("DroneSlate", (0.20, 0.23, 0.28), roughness=0.35, metallic=0.78)
    m_trim = make_mat("DroneCrimson", (0.86, 0.08, 0.10), roughness=0.32, metallic=0.45)
    m_eye = make_mat("DroneOpticEye", (1.0, 0.14, 0.06), roughness=0.06, emission=(1.0, 0.12, 0.05), emission_strength=10.0)
    m_blade = make_mat("RotorBladeBlur", (0.45, 0.50, 0.58), roughness=0.22, metallic=0.85)

    root = create_empty("DroneRoot")

    bm_pod = bmesh_rounded_box(0.68, 1.05, 0.34, bevel_w=0.10, bevel_seg=3, center=(0.0, 0.0, 0.02))
    create_mesh_obj("DroneCarapace", bm_pod, m_armor, parent=root)

    bm_top = bmesh_rounded_box(0.46, 0.72, 0.14, bevel_w=0.04, bevel_seg=2, center=(0.0, -0.05, 0.22))
    create_mesh_obj("DroneTopDeck", bm_top, m_trim, parent=root)

    # Gimballed Sensor Ball + Glowing Optic Eye
    bm_gim = bmesh.new()
    bmesh.ops.create_uvsphere(bm_gim, u_segments=22, v_segments=16, radius=0.18)
    bmesh.ops.translate(bm_gim, vec=(0.0, 0.44, -0.06), verts=bm_gim.verts)
    create_mesh_obj("SensorGimbal", bm_gim, m_carb, parent=root)

    bm_eye = bmesh.new()
    bmesh.ops.create_uvsphere(bm_eye, u_segments=18, v_segments=12, radius=0.11)
    bmesh.ops.translate(bm_eye, vec=(0.0, 0.55, -0.06), verts=bm_eye.verts)
    create_mesh_obj("DroneEye", bm_eye, m_eye, parent=root)

    for sx in (-1.0, 1.0):
        for sy in (-1.0, 1.0):
            rx, ry = sx * 0.72, sy * 0.68
            bm_arm = bmesh_rounded_box(0.085, 0.82, 0.065, bevel_w=0.015, bevel_seg=2)
            ang = math.atan2(rx, ry)
            bmesh.ops.rotate(bm_arm, cent=(0, 0, 0), matrix=Matrix.Rotation(-ang, 3, "Z"), verts=bm_arm.verts)
            bmesh.ops.translate(bm_arm, vec=(rx * 0.5, ry * 0.5, 0.04), verts=bm_arm.verts)
            create_mesh_obj(f"Arm_{'L' if sx < 0 else 'R'}_{'F' if sy > 0 else 'B'}", bm_arm, m_carb, parent=root)

            bm_sh = bmesh.new()
            segs_u, segs_v = 28, 10
            R, r = 0.33, 0.038
            loops = []
            for u in range(segs_u):
                au = 2.0 * math.pi * u / segs_u
                cu, su = math.cos(au), math.sin(au)
                lp = [bm_sh.verts.new(((R + r * math.cos(2 * math.pi * v / segs_v)) * cu + rx, (R + r * math.cos(2 * math.pi * v / segs_v)) * su + ry, r * math.sin(2 * math.pi * v / segs_v) + 0.06)) for v in range(segs_v)]
                loops.append(lp)
            for u in range(segs_u):
                un = (u + 1) % segs_u
                for v in range(segs_v):
                    vn = (v + 1) % segs_v
                    bm_sh.faces.new((loops[u][v], loops[un][v], loops[un][vn], loops[u][vn]))
            bmesh.ops.recalc_face_normals(bm_sh, faces=bm_sh.faces)
            create_mesh_obj(f"Shroud_{'L' if sx < 0 else 'R'}_{'F' if sy > 0 else 'B'}", bm_sh, m_trim, parent=root)

            rotor_piv = create_empty(f"Rotor_{'L' if sx < 0 else 'R'}_{'F' if sy > 0 else 'B'}", (rx, ry, 0.08), parent=root)
            for b_a in (0.0, math.pi * 0.5):
                bm_bl = bmesh_rounded_box(0.56, 0.065, 0.015, bevel_w=0.004, bevel_seg=1)
                bmesh.ops.rotate(bm_bl, cent=(0, 0, 0), matrix=Matrix.Rotation(b_a, 3, "Z"), verts=bm_bl.verts)
                create_mesh_obj(f"Blade_{'A' if b_a == 0 else 'B'}_{sx}_{sy}", bm_bl, m_blade, parent=rotor_piv)

    for sx in (-0.22, 0.22):
        bm_gun = bmesh.new()
        bmesh.ops.create_cone(bm_gun, cap_ends=True, segments=16, radius1=0.042, radius2=0.032, depth=0.62)
        bmesh.ops.rotate(bm_gun, cent=(0, 0, 0), matrix=Matrix.Rotation(-math.pi * 0.5, 3, "X"), verts=bm_gun.verts)
        bmesh.ops.translate(bm_gun, vec=(sx, 0.36, -0.20), verts=bm_gun.verts)
        create_mesh_obj(f"DroneGun_{'L' if sx < 0 else 'R'}", bm_gun, m_carb, parent=root)

    export_glb(os.path.join(OUT_DIR, "enemy_drone.glb"))


def build_enemy_gunship():
    """Angular Apache/Comanche Stealth Attack Helicopter."""
    reset_scene()
    m_hull = make_mat("StealthGunshipHull", (0.12, 0.15, 0.19), roughness=0.34, metallic=0.76)
    m_panel = make_mat("StealthAccent", (0.20, 0.24, 0.30), roughness=0.38, metallic=0.70)
    m_canopy = make_mat("AmberCanopy", (0.98, 0.52, 0.08), roughness=0.08, metallic=0.45, coat=0.85, emission=(0.65, 0.24, 0.02), emission_strength=1.4)
    m_dark = make_mat("WeaponPodDark", (0.06, 0.07, 0.09), roughness=0.38, metallic=0.86)
    m_thruster = make_mat("GunshipWarnRed", (1.0, 0.16, 0.08), roughness=0.08, emission=(1.0, 0.14, 0.06), emission_strength=7.0)

    root = create_empty("GunshipRoot")

    bm_fuse = bmesh_rounded_box(1.30, 4.1, 1.18, bevel_w=0.22, bevel_seg=3, center=(0.0, 0.2, 0.0))
    for v in bm_fuse.verts:
        if v.co.y > 0.8:
            v.co.x *= 0.58
            v.co.z *= 0.64
    create_mesh_obj("GunshipFuselage", bm_fuse, m_hull, parent=root)

    # Twin Engine Cowlings flanking upper hull
    for sx in (-0.68, 0.68):
        bm_eng = bmesh_rounded_box(0.46, 1.85, 0.52, bevel_w=0.08, bevel_seg=2, center=(sx, -0.15, 0.42))
        create_mesh_obj(f"EnginePod_{'L' if sx < 0 else 'R'}", bm_eng, m_panel, parent=root)

    bm_can = bmesh_rounded_box(0.84, 1.65, 0.58, bevel_w=0.12, bevel_seg=3, center=(0.0, 0.92, 0.44))
    create_mesh_obj("GunshipCanopy", bm_can, m_canopy, parent=root)

    bm_tail = bmesh_rounded_box(0.42, 3.0, 0.44, bevel_w=0.08, bevel_seg=2, center=(0.0, -2.75, 0.18))
    create_mesh_obj("TailBoom", bm_tail, m_hull, parent=root)
    bm_fin = bmesh_rounded_box(0.14, 0.92, 1.25, bevel_w=0.03, bevel_seg=2, center=(0.0, -3.95, 0.72))
    create_mesh_obj("TailFin", bm_fin, m_panel, parent=root)
    bm_hstab = bmesh_rounded_box(1.45, 0.42, 0.10, bevel_w=0.02, bevel_seg=2, center=(0.0, -4.05, 1.18))
    create_mesh_obj("TailHorizStab", bm_hstab, m_hull, parent=root)

    bm_wing = bmesh_rounded_box(4.2, 1.02, 0.16, bevel_w=0.04, bevel_seg=2, center=(0.0, 0.12, -0.05))
    create_mesh_obj("StubWings", bm_wing, m_panel, parent=root)

    for sx in (-1.62, 1.62):
        bm_pod = bmesh.new()
        bmesh.ops.create_cone(bm_pod, cap_ends=True, segments=22, radius1=0.28, radius2=0.26, depth=1.35)
        bmesh.ops.rotate(bm_pod, cent=(0, 0, 0), matrix=Matrix.Rotation(-math.pi * 0.5, 3, "X"), verts=bm_pod.verts)
        bmesh.ops.translate(bm_pod, vec=(sx, 0.25, -0.35), verts=bm_pod.verts)
        create_mesh_obj(f"RocketPod_{'L' if sx < 0 else 'R'}", bm_pod, m_dark, parent=root)

        bm_tip = bmesh.new()
        bmesh.ops.create_cone(bm_tip, cap_ends=True, segments=20, radius1=0.20, radius2=0.20, depth=0.06)
        bmesh.ops.rotate(bm_tip, cent=(0, 0, 0), matrix=Matrix.Rotation(-math.pi * 0.5, 3, "X"), verts=bm_tip.verts)
        bmesh.ops.translate(bm_tip, vec=(sx, 0.96, -0.35), verts=bm_tip.verts)
        create_mesh_obj(f"PodGlow_{'L' if sx < 0 else 'R'}", bm_tip, m_thruster, parent=root)

    bm_chin = bmesh.new()
    bmesh.ops.create_cone(bm_chin, cap_ends=True, segments=16, radius1=0.11, radius2=0.08, depth=1.25)
    bmesh.ops.rotate(bm_chin, cent=(0, 0, 0), matrix=Matrix.Rotation(-math.pi * 0.5, 3, "X"), verts=bm_chin.verts)
    bmesh.ops.translate(bm_chin, vec=(0.0, 2.05, -0.45), verts=bm_chin.verts)
    create_mesh_obj("ChinGatling", bm_chin, m_dark, parent=root)

    rotor_piv = create_empty("MainRotor", (0.0, 0.0, 0.92), parent=root)
    bm_hub = bmesh.new()
    bmesh.ops.create_cone(bm_hub, cap_ends=True, segments=22, radius1=0.30, radius2=0.20, depth=0.36)
    create_mesh_obj("RotorHub", bm_hub, m_dark, parent=rotor_piv)
    for b_ang in (0.0, math.pi * 0.5):
        bm_rb = bmesh_rounded_box(5.2, 0.26, 0.032, bevel_w=0.008, bevel_seg=1, center=(0.0, 0.0, 0.12))
        bmesh.ops.rotate(bm_rb, cent=(0, 0, 0.12), matrix=Matrix.Rotation(b_ang, 3, "Z"), verts=bm_rb.verts)
        create_mesh_obj(f"RotorCross_{'A' if b_ang == 0 else 'B'}", bm_rb, m_dark, parent=rotor_piv)

    export_glb(os.path.join(OUT_DIR, "enemy_gunship.glb"))


def build_enemy_mech():
    """4.6m Articulated Heavy Titan Battle Mech with multi-plate armor, jetpack thrusters & rotary plasma gatlings."""
    reset_scene()
    m_armor = make_mat("MechTitanium", (0.18, 0.22, 0.28), roughness=0.30, metallic=0.85)
    m_dark = make_mat("MechFrame", (0.07, 0.08, 0.10), roughness=0.40, metallic=0.90)
    m_hazard = make_mat("MechGoldTrim", (0.94, 0.64, 0.12), roughness=0.25, metallic=0.80)
    m_visor = make_mat("MechCrimsonVisor", (1.0, 0.10, 0.14), roughness=0.06, emission=(1.0, 0.08, 0.10), emission_strength=12.0)
    m_plasma = make_mat("PlasmaMuzzle", (0.20, 0.88, 1.0), roughness=0.08, emission=(0.18, 0.82, 1.0), emission_strength=10.0)

    root = create_empty("MechRoot")

    for sx, s_lbl in ((-0.92, "L"), (0.92, "R")):
        leg_grp = create_empty(f"MechLeg_{s_lbl}", (sx, 0.0, 2.05), parent=root)
        bm_thigh = bmesh_rounded_box(0.56, 0.66, 1.05, bevel_w=0.06, bevel_seg=2, center=(0.0, 0.10, -0.44))
        create_mesh_obj(f"MechThigh_{s_lbl}", bm_thigh, m_armor, parent=leg_grp)

        bm_shin = bmesh_rounded_box(0.50, 0.60, 1.14, bevel_w=0.05, bevel_seg=2, center=(0.0, -0.06, -1.35))
        create_mesh_obj(f"MechShin_{s_lbl}", bm_shin, m_dark, parent=leg_grp)

        bm_shin_pl = bmesh_rounded_box(0.54, 0.18, 0.85, bevel_w=0.04, bevel_seg=2, center=(0.0, 0.28, -1.35))
        create_mesh_obj(f"MechShinArmor_{s_lbl}", bm_shin_pl, m_armor, parent=leg_grp)

        bm_knee = bmesh_rounded_box(0.60, 0.34, 0.40, bevel_w=0.04, bevel_seg=2, center=(0.0, 0.36, -0.88))
        create_mesh_obj(f"MechKneeShield_{s_lbl}", bm_knee, m_hazard, parent=leg_grp)

        # Clamped Heavy 2-Toe Armored Foot
        bm_foot = bmesh_rounded_box(0.76, 1.25, 0.34, bevel_w=0.05, bevel_seg=2, center=(0.0, 0.18, -1.88))
        create_mesh_obj(f"MechFoot_{s_lbl}", bm_foot, m_armor, parent=leg_grp)

    bm_pelvis = bmesh_rounded_box(1.55, 1.02, 0.50, bevel_w=0.06, bevel_seg=2, center=(0.0, 0.0, 2.15))
    create_mesh_obj("MechPelvis", bm_pelvis, m_dark, parent=root)

    torso_piv = create_empty("MechTorsoPivot", (0.0, 0.0, 2.45), parent=root)
    bm_chest = bmesh_rounded_box(2.25, 1.62, 1.55, bevel_w=0.14, bevel_seg=3, center=(0.0, 0.08, 0.85))
    create_mesh_obj("MechChestHull", bm_chest, m_armor, parent=torso_piv)

    # Armored Command Head Pod + Crimson Cylon Visor
    bm_mhead = bmesh_rounded_box(0.88, 0.82, 0.52, bevel_w=0.08, bevel_seg=2, center=(0.0, 0.25, 1.82))
    create_mesh_obj("MechHeadPod", bm_mhead, m_dark, parent=torso_piv)

    bm_vis = bmesh_rounded_box(0.76, 0.14, 0.16, bevel_w=0.02, bevel_seg=2, center=(0.0, 0.64, 1.84))
    create_mesh_obj("MechHeadVisor", bm_vis, m_visor, parent=torso_piv)

    bm_core = bmesh.new()
    bmesh.ops.create_cone(bm_core, cap_ends=True, segments=28, radius1=0.34, radius2=0.34, depth=0.16)
    bmesh.ops.rotate(bm_core, cent=(0, 0, 0), matrix=Matrix.Rotation(math.pi * 0.5, 3, "X"), verts=bm_core.verts)
    bmesh.ops.translate(bm_core, vec=(0.0, 0.90, 0.82), verts=bm_core.verts)
    create_mesh_obj("MechChestCore", bm_core, m_visor, parent=torso_piv)

    for sx, s_lbl in ((-1.0, "L"), (1.0, "R")):
        bm_mpod = bmesh_rounded_box(0.72, 0.92, 0.68, bevel_w=0.05, bevel_seg=2, center=(sx * 0.98, -0.05, 1.92))
        create_mesh_obj(f"ShoulderPod_{s_lbl}", bm_mpod, m_hazard, parent=torso_piv)

        bm_shld = bmesh_rounded_box(0.64, 0.76, 0.72, bevel_w=0.07, bevel_seg=2, center=(sx * 1.48, 0.05, 0.98))
        create_mesh_obj(f"MechShoulder_{s_lbl}", bm_shld, m_armor, parent=torso_piv)

        # 3-Barrel Rotary Plasma Gatling Cannon!
        for b_i in range(3):
            b_ang = 2.0 * math.pi * b_i / 3.0
            bx = sx * 1.48 + math.cos(b_ang) * 0.11
            bz = 0.72 + math.sin(b_ang) * 0.11
            bm_gun = bmesh.new()
            bmesh.ops.create_cone(bm_gun, cap_ends=True, segments=14, radius1=0.075, radius2=0.070, depth=1.75)
            bmesh.ops.rotate(bm_gun, cent=(0, 0, 0), matrix=Matrix.Rotation(-math.pi * 0.5, 3, "X"), verts=bm_gun.verts)
            bmesh.ops.translate(bm_gun, vec=(bx, 0.95, bz), verts=bm_gun.verts)
            create_mesh_obj(f"GatlingBarrel_{s_lbl}_{b_i}", bm_gun, m_dark, parent=torso_piv)

        bm_muz = bmesh.new()
        bmesh.ops.create_uvsphere(bm_muz, u_segments=16, v_segments=12, radius=0.19)
        bmesh.ops.translate(bm_muz, vec=(sx * 1.48, 1.85, 0.72), verts=bm_muz.verts)
        create_mesh_obj(f"PlasmaMuzzle_{s_lbl}", bm_muz, m_plasma, parent=torso_piv)

    export_glb(os.path.join(OUT_DIR, "enemy_mech.glb"))


def build_enemy_ufo():
    """Alien Dreadnought Mothership Saucer with tiered armored hull & 12 plasma emitters."""
    reset_scene()
    m_saucer = make_mat("AlienChromeHull", (0.42, 0.48, 0.58), roughness=0.18, metallic=0.94, coat=0.45)
    m_dark_ring = make_mat("AlienObsidian", (0.08, 0.06, 0.15), roughness=0.24, metallic=0.88)
    m_dome = make_mat("AlienDomeViolet", (0.52, 0.18, 0.98), roughness=0.08, coat=0.92, emission=(0.42, 0.12, 0.92), emission_strength=2.8)
    m_core = make_mat("AlienTractorCyan", (0.12, 0.95, 0.88), roughness=0.06, emission=(0.10, 0.92, 0.85), emission_strength=9.5)

    root = create_empty("UfoRoot")

    bm_hull = bmesh.new()
    segs = 56
    profile = [
        (0.01, -0.58),
        (1.45, -0.48),
        (2.65, -0.22),
        (3.35, -0.06),
        (3.40, 0.06),
        (2.55, 0.28),
        (1.60, 0.50),
        (0.01, 0.54),
    ]
    loops = []
    for r_p, z_p in profile:
        loops.append([bm_hull.verts.new((math.cos(2 * math.pi * s / segs) * r_p, math.sin(2 * math.pi * s / segs) * r_p, z_p)) for s in range(segs)])
    for i in range(len(loops) - 1):
        for s in range(segs):
            sn = (s + 1) % segs
            bm_hull.faces.new((loops[i][s], loops[i][sn], loops[i + 1][sn], loops[i + 1][s]))
    bmesh.ops.recalc_face_normals(bm_hull, faces=bm_hull.faces)
    create_mesh_obj("SaucerHull", bm_hull, m_saucer, parent=root)

    bm_dome = bmesh.new()
    bmesh.ops.create_uvsphere(bm_dome, u_segments=36, v_segments=20, radius=1.38)
    for v in bm_dome.verts:
        if v.co.z < 0.0:
            v.co.z = 0.0
        v.co.z *= 0.66
    bmesh.ops.translate(bm_dome, vec=(0.0, 0.0, 0.48), verts=bm_dome.verts)
    create_mesh_obj("CommandDome", bm_dome, m_dome, parent=root)

    bm_orb = bmesh.new()
    bmesh.ops.create_uvsphere(bm_orb, u_segments=28, v_segments=16, radius=0.86)
    bmesh.ops.scale(bm_orb, vec=(1.0, 1.0, 0.45), verts=bm_orb.verts)
    bmesh.ops.translate(bm_orb, vec=(0.0, 0.0, -0.56), verts=bm_orb.verts)
    create_mesh_obj("OrbitalCore", bm_orb, m_core, parent=root)

    ring_piv = create_empty("OuterRingPivot", (0.0, 0.0, 0.0), parent=root)
    for k in range(12):
        ang = 2.0 * math.pi * k / 12.0
        nx, ny = math.cos(ang) * 3.48, math.sin(ang) * 3.48
        bm_nd = bmesh_rounded_box(0.32, 0.32, 0.18, bevel_w=0.05, bevel_seg=2, center=(nx, ny, 0.0))
        create_mesh_obj(f"RimNode_{k}", bm_nd, m_core if k % 2 == 0 else m_dark_ring, parent=ring_piv)

    export_glb(os.path.join(OUT_DIR, "enemy_ufo.glb"))


def build_projectiles():
    reset_scene()
    m_brass = make_mat("BulletBrass", (1.0, 0.72, 0.16), roughness=0.12, metallic=0.97, emission=(1.0, 0.50, 0.08), emission_strength=4.5)
    m_tip = make_mat("BulletTracerRed", (1.0, 0.22, 0.06), roughness=0.08, emission=(1.0, 0.18, 0.05), emission_strength=9.0)
    root_b = create_empty("BulletRoot")

    bm_case = bmesh.new()
    bmesh.ops.create_cone(bm_case, cap_ends=True, segments=20, radius1=0.085, radius2=0.085, depth=0.42)
    bmesh.ops.rotate(bm_case, cent=(0, 0, 0), matrix=Matrix.Rotation(-math.pi * 0.5, 3, "X"), verts=bm_case.verts)
    bmesh.ops.translate(bm_case, vec=(0.0, -0.12, 0.0), verts=bm_case.verts)
    create_mesh_obj("BulletCase", bm_case, m_brass, parent=root_b)

    bm_nose = bmesh.new()
    bmesh.ops.create_cone(bm_nose, cap_ends=True, segments=20, radius1=0.085, radius2=0.005, depth=0.35)
    bmesh.ops.rotate(bm_nose, cent=(0, 0, 0), matrix=Matrix.Rotation(-math.pi * 0.5, 3, "X"), verts=bm_nose.verts)
    bmesh.ops.translate(bm_nose, vec=(0.0, 0.26, 0.0), verts=bm_nose.verts)
    create_mesh_obj("BulletTip", bm_nose, m_tip, parent=root_b)
    export_glb(os.path.join(OUT_DIR, "proj_bullet.glb"))

    reset_scene()
    m_body = make_mat("MissileWhite", (0.88, 0.89, 0.92), roughness=0.28, metallic=0.48)
    m_warhead = make_mat("WarheadCrimson", (0.92, 0.10, 0.08), roughness=0.20, emission=(0.85, 0.10, 0.05), emission_strength=3.0)
    m_fin = make_mat("MissileFinDark", (0.12, 0.14, 0.18), roughness=0.35, metallic=0.82)
    m_exh = make_mat("ThrusterFlame", (1.0, 0.55, 0.10), roughness=0.08, emission=(1.0, 0.50, 0.08), emission_strength=12.0)
    root_m = create_empty("MissileRoot")

    bm_mb = bmesh.new()
    bmesh.ops.create_cone(bm_mb, cap_ends=True, segments=24, radius1=0.145, radius2=0.145, depth=1.02)
    bmesh.ops.rotate(bm_mb, cent=(0, 0, 0), matrix=Matrix.Rotation(-math.pi * 0.5, 3, "X"), verts=bm_mb.verts)
    create_mesh_obj("MissileTube", bm_mb, m_body, parent=root_m)

    bm_mw = bmesh.new()
    bmesh.ops.create_cone(bm_mw, cap_ends=True, segments=24, radius1=0.145, radius2=0.01, depth=0.40)
    bmesh.ops.rotate(bm_mw, cent=(0, 0, 0), matrix=Matrix.Rotation(-math.pi * 0.5, 3, "X"), verts=bm_mw.verts)
    bmesh.ops.translate(bm_mw, vec=(0.0, 0.71, 0.0), verts=bm_mw.verts)
    create_mesh_obj("MissileNose", bm_mw, m_warhead, parent=root_m)

    for f_ang in (0.0, math.pi * 0.5):
        bm_fn = bmesh_rounded_box(0.62, 0.28, 0.026, bevel_w=0.005, bevel_seg=1, center=(0.0, -0.36, 0.0))
        bmesh.ops.rotate(bm_fn, cent=(0.0, -0.36, 0.0), matrix=Matrix.Rotation(f_ang, 3, "Y"), verts=bm_fn.verts)
        create_mesh_obj(f"MissileFin_{'A' if f_ang == 0 else 'B'}", bm_fn, m_fin, parent=root_m)

    bm_thr = bmesh.new()
    bmesh.ops.create_uvsphere(bm_thr, u_segments=14, v_segments=10, radius=0.12)
    bmesh.ops.translate(bm_thr, vec=(0.0, -0.54, 0.0), verts=bm_thr.verts)
    create_mesh_obj("MissileExhaust", bm_thr, m_exh, parent=root_m)
    export_glb(os.path.join(OUT_DIR, "proj_missile.glb"))


if __name__ == "__main__":
    build_enemy_sniper()
    build_enemy_drone()
    build_enemy_gunship()
    build_enemy_mech()
    build_enemy_ufo()
    build_projectiles()
