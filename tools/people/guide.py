"""Guides de peinture : -- DOSSIER nom. Écrit nom_fb.png (face, dos), nom_lr.png (profils), nom.npz (maillage, UV, caméras) et nom.blend."""
import bpy, sys, os, math, numpy as np
sys.path.insert(0, os.path.dirname(__file__)); out, name = sys.argv[sys.argv.index("--") + 1:][:2]
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.preferences.addon_enable(module="bl_ext.user_default.mpfb"); import shape
S = bpy.context.scene; ob, rig, k, waist = shape.build(name); me = ob.data
bpy.ops.object.select_all(action="DESELECT"); ob.select_set(True); bpy.context.view_layer.objects.active = ob
bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.mesh.normals_make_consistent(inside=False); bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=.0025, area_weight=.3); bpy.ops.object.mode_set(mode="OBJECT")
V = np.array([v.co[:] for v in me.vertices]); H = V[:, 2].max(); ELEV = math.radians(22); cams = {}
S.render.engine = "BLENDER_WORKBENCH"; s = S.display.shading; s.light = "STUDIO"; s.show_cavity = True; s.cavity_type = "BOTH"; s.show_object_outline = True; S.view_settings.view_transform = "Standard"
s.background_type = "VIEWPORT"; s.background_color = (1, 1, 1); S.render.resolution_x = 768; S.render.resolution_y = 1024
cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); S.collection.objects.link(cam); S.camera = cam; cam.data.type = "ORTHO"; cam.data.clip_end = 100
yaw = {"f": 0., "b": math.pi, "l": math.pi / 2, "r": -math.pi / 2}; P = []
for v, y in yaw.items():
    f = np.array([math.sin(y) * math.cos(ELEV), -math.cos(y) * math.cos(ELEV), math.sin(ELEV)]); rt = np.array([math.cos(y), math.sin(y), 0]); up = np.cross(f, rt); P.append((v, f, rt, up))
span = max(max((V @ up).max() - (V @ up).min(), ((V @ rt).max() - (V @ rt).min()) * 1024 / 768) for _, _, rt, up in P) * 1.06
from mathutils import Matrix, Vector
for v, f, rt, up in P:
    c = rt * ((V @ rt).max() + (V @ rt).min()) / 2 + up * ((V @ up).max() + (V @ up).min()) / 2 + f * 12
    cam.matrix_world = Matrix(((*[rt[0], up[0], f[0]], c[0]), (*[rt[1], up[1], f[1]], c[1]), (*[rt[2], up[2], f[2]], c[2]), (0, 0, 0, 1))); cam.data.ortho_scale = span
    S.render.filepath = f"{out}/{name}_{v}.png"; bpy.ops.render.render(write_still=True); cams[v] = np.array([*rt, *up, *f, *c, span])
me.calc_loop_triangles(); T = np.array([t.vertices[:] for t in me.loop_triangles]); L = np.array([t.loops[:] for t in me.loop_triangles]); U = np.array([d.uv[:] for d in me.uv_layers.active.data])
np.savez(f"{out}/{name}.npz", V=V, T=T, U=U[L], **{"cam_" + a: b for a, b in cams.items()}); bpy.data.objects.remove(cam); rig["k"] = k; bpy.ops.wm.save_as_mainfile(filepath=f"{out}/{name}.blend"); print(name, len(T), "triangles", "H %.2f" % H)
