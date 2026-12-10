import os
import math
import bpy
import bmesh
from mathutils import Vector, Matrix, Euler


def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def set_bsdf(bsdf, name, val):
    sock = bsdf.inputs.get(name)
    if sock is not None:
        sock.default_value = val


def make_mat(
    name,
    color=(0.8, 0.8, 0.8, 1.0),
    roughness=0.45,
    metallic=0.0,
    coat=0.0,
    subsurface=0.0,
    emission=None,
    emission_strength=0.0,
):
    if len(color) == 3:
        color = (color[0], color[1], color[2], 1.0)
    if name in bpy.data.materials:
        mat = bpy.data.materials[name]
        mat.node_tree.nodes.clear()
    else:
        mat = bpy.data.materials.new(name)
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    out.location = (320, 0)
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.location = (0, 0)
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

    set_bsdf(bsdf, "Base Color", color)
    set_bsdf(bsdf, "Roughness", roughness)
    set_bsdf(bsdf, "Metallic", metallic)
    if coat > 0.0:
        set_bsdf(bsdf, "Coat Weight", coat)
        set_bsdf(bsdf, "Coat Roughness", 0.12)
    if subsurface > 0.0:
        set_bsdf(bsdf, "Subsurface Weight", subsurface)
        set_bsdf(bsdf, "Subsurface Scale", 0.015)
    if emission is not None and emission_strength > 0.0:
        if len(emission) == 3:
            emission = (emission[0], emission[1], emission[2], 1.0)
        set_bsdf(bsdf, "Emission Color", emission)
        set_bsdf(bsdf, "Emission Strength", emission_strength)
    return mat


def assign_mat(obj, mat):
    if obj.data.materials:
        obj.data.materials[0] = mat
    else:
        obj.data.materials.append(mat)


def smooth_mesh(obj, auto_angle_deg=None):
    for poly in obj.data.polygons:
        poly.use_smooth = True


def add_bevel(obj, width=0.015, segments=3):
    mod = obj.modifiers.new("Bevel", "BEVEL")
    mod.width = width
    mod.segments = segments
    mod.limit_method = "ANGLE"
    mod.angle_limit = math.radians(32.0)
    mod.harden_normals = False
    return mod


def add_subsurf(obj, levels=2):
    mod = obj.modifiers.new("Subsurf", "SUBSURF")
    mod.levels = levels
    mod.render_levels = levels
    return mod


def create_empty(name, loc=(0.0, 0.0, 0.0), parent=None):
    empty = bpy.data.objects.new(name, None)
    empty.location = Vector(loc)
    bpy.context.collection.objects.link(empty)
    if parent is not None:
        empty.parent = parent
    return empty


def create_mesh_obj(name, bm, mat=None, loc=(0.0, 0.0, 0.0), parent=None, smooth=True):
    mesh = bpy.data.meshes.new(name + "_Mesh")
    bm.normal_update()
    bm.to_mesh(mesh)
    bm.free()
    if smooth:
        for p in mesh.polygons:
            p.use_smooth = True
    obj = bpy.data.objects.new(name, mesh)
    obj.location = Vector(loc)
    bpy.context.collection.objects.link(obj)
    if mat is not None:
        assign_mat(obj, mat)
    if parent is not None:
        obj.parent = parent
    return obj


def bmesh_rounded_box(sx, sy, sz, bevel_w=0.02, bevel_seg=3, center=(0.0, 0.0, 0.0)):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=(sx, sy, sz), verts=bm.verts)
    if bevel_w > 0.0 and bevel_seg > 0:
        bmesh.ops.bevel(
            bm,
            geom=list(bm.verts) + list(bm.edges),
            offset=bevel_w,
            segments=bevel_seg,
            profile=0.5,
            affect="EDGES",
        )
    if center != (0.0, 0.0, 0.0):
        bmesh.ops.translate(bm, vec=center, verts=bm.verts)
    return bm


def bmesh_capsule_limb(radius_top, radius_bot, length, segs=24, rings=8, z_dir=-1.0):
    """Creates a smooth tapered limb along Z starting at 0 going to z_dir * length."""
    bm = bmesh.new()
    total_rings = rings + 6
    prev_loop = None
    for i in range(total_rings + 1):
        t = i / total_rings
        # hemispherical caps at ends
        if t < 0.12:
            u = t / 0.12
            r = radius_top * math.sqrt(max(0.02, 1.0 - (1.0 - u) ** 2))
            z = z_dir * (t * length)
        elif t > 0.88:
            u = (1.0 - t) / 0.12
            r = radius_bot * math.sqrt(max(0.02, 1.0 - (1.0 - u) ** 2))
            z = z_dir * (t * length)
        else:
            mid_t = (t - 0.12) / 0.76
            r = radius_top * (1.0 - mid_t) + radius_bot * mid_t
            z = z_dir * (t * length)
        loop = []
        for s in range(segs):
            ang = 2.0 * math.pi * s / segs
            v = bm.verts.new((math.cos(ang) * r, math.sin(ang) * r, z))
            loop.append(v)
        if prev_loop is not None:
            for s in range(segs):
                s_next = (s + 1) % segs
                if z_dir < 0:
                    bm.faces.new((prev_loop[s], loop[s], loop[s_next], prev_loop[s_next]))
                else:
                    bm.faces.new((prev_loop[s], prev_loop[s_next], loop[s_next], loop[s]))
        else:
            # cap start
            c = bm.verts.new((0.0, 0.0, 0.0))
            for s in range(segs):
                s_next = (s + 1) % segs
                if z_dir < 0:
                    bm.faces.new((c, loop[s_next], loop[s]))
                else:
                    bm.faces.new((c, loop[s], loop[s_next]))
        prev_loop = loop
    c_end = bm.verts.new((0.0, 0.0, z_dir * length))
    for s in range(segs):
        s_next = (s + 1) % segs
        if z_dir < 0:
            bm.faces.new((prev_loop[s], c_end, prev_loop[s_next]))
        else:
            bm.faces.new((prev_loop[s], prev_loop[s_next], c_end))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def export_glb(filepath):
    os.makedirs(os.path.dirname(filepath), exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=filepath,
        export_format="GLB",
        export_yup=True,
        export_apply=True,
        export_normals=True,
        export_materials="EXPORT",
    )
    print(f"[EXPORTED] {filepath}")
