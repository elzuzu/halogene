"""Planche d'argile : blender -b -P tools/people/clay.py -- SORTIE.png noms..."""
import bpy, sys, os, math
sys.path.insert(0, os.path.dirname(__file__)); bpy.ops.preferences.addon_enable(module="bl_ext.user_default.mpfb"); import shape
out, *names = sys.argv[sys.argv.index("--") + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.preferences.addon_enable(module="bl_ext.user_default.mpfb"); S = bpy.context.scene
for i, n in enumerate(names):
    ob, rig, k, w = shape.build(n); rig.location.x = i * 1.35; print(n, "sommets", len(ob.data.vertices), "faces", len(ob.data.polygons), "k %.2f" % k)
    d = ob.copy(); r2 = rig.copy(); bpy.context.collection.objects.link(r2); bpy.context.collection.objects.link(d); d.parent = r2; d.modifiers[0].object = r2; r2.location = (i * 1.35, 0, -2.15); r2.rotation_euler.z = math.pi * .8
cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); S.collection.objects.link(cam); S.camera = cam; cam.data.type = "ORTHO"; cam.location = ((len(names) - 1) * .675, -20, -.05); cam.rotation_euler = (math.pi / 2, 0, 0)
W, H = 1.35 * len(names), 4.35; cam.data.ortho_scale = max(W, H); S.render.resolution_x = int(420 * len(names)); S.render.resolution_y = int(420 * H / 1.35)
S.render.engine = "BLENDER_WORKBENCH"; s = S.display.shading; s.light = "STUDIO"; s.show_cavity = True; s.show_shadows = False; S.render.film_transparent = False; S.render.filepath = out; bpy.ops.render.render(write_still=True)
