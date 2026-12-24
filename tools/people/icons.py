"""(Ancienne méthode, remplacée par icons.sh.) Icônes d'armes tirées des modèles : blender -b -P icons.py -- assets/arm assets/spr/arms.png"""
import bpy, sys, math, os, tempfile, subprocess
src, dst = sys.argv[sys.argv.index("--") + 1:][:2]; T = tempfile.mkdtemp()
N = ["fanal", "mascaret", "vingtdeux", "cormoran", "aiguille", "crecelle", "chalumeau", "foudre", "verrier", "meridien", "veilleuse", "petard"]
for n in N:
    bpy.ops.wm.read_factory_settings(use_empty=True); S = bpy.context.scene; bpy.ops.import_scene.gltf(filepath=os.path.abspath(f"{src}/{n}.glb")); o = [x for x in bpy.data.objects if x.type == "MESH"][0]; bpy.context.view_layer.update()
    im = bpy.data.images.load(os.path.abspath(f"{src}/{n}.png")); im.alpha_mode = "NONE"; m = bpy.data.materials.new("m"); m.use_nodes = True; t = m.node_tree.nodes.new("ShaderNodeTexImage"); t.image = im; m.node_tree.nodes.active = t; o.data.materials.clear(); o.data.materials.append(m)
    from mathutils import Vector, Matrix
    e = math.radians(24); y = math.radians(-90 + (55 if n == "petard" else 10)); f = Vector((math.sin(y) * math.cos(e), -math.cos(y) * math.cos(e), math.sin(e))); r = Vector((math.cos(y), math.sin(y), 0)); u = f.cross(r); P = [o.matrix_world @ v.co for v in o.data.vertices]
    a = [(min(p @ q for p in P), max(p @ q for p in P)) for q in (r, u)]; c = r * sum(a[0]) / 2 + u * sum(a[1]) / 2 + f * 5
    cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); S.collection.objects.link(cam); S.camera = cam; cam.data.type = "ORTHO"; cam.data.ortho_scale = max(a[0][1] - a[0][0], a[1][1] - a[1][0]) * 1.06; cam.matrix_world = Matrix(((r[0], u[0], f[0], c[0]), (r[1], u[1], f[1], c[1]), (r[2], u[2], f[2], c[2]), (0, 0, 0, 1)))
    S.render.engine = "BLENDER_WORKBENCH"; s = S.display.shading; s.light = "STUDIO"; s.color_type = "TEXTURE"; s.show_cavity = True; S.view_settings.view_transform = "Standard"; S.render.film_transparent = True; S.render.resolution_x = S.render.resolution_y = 1024; S.render.filepath = f"{T}/{n}.png"; bpy.ops.render.render(write_still=True)
subprocess.run(["python", "-c", '''
import sys
from PIL import Image, ImageFilter, ImageEnhance
T, dst, *N = sys.argv[1:]; W = Image.new("RGBA", (1024, 768))
for i, n in enumerate(N):
    q = Image.open(f"{T}/{n}.png").convert("RGBA"); a = q.getchannel("A"); c = ImageEnhance.Brightness(q.convert("RGB")).enhance(1.55); q = c.convert("RGBA"); q.putalpha(a)
    e = Image.new("RGBA", q.size, (190, 205, 220, 0)); e.putalpha(a.filter(ImageFilter.MaxFilter(9)).point(lambda v: int(v * .75))); W.paste(Image.alpha_composite(e, q).resize((256, 256), Image.LANCZOS), (i % 4 * 256, i // 4 * 256))
W.save(dst)
''', T, dst, *N], check=True)
