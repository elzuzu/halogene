"""Assemble les cuissons : python guns_pack.py BRUT SORTIE noms... -> nom.png (couleur, alpha = lueur), nom_m.png (occlusion, rugosité, métal), nom_n.png, nom.glb"""
import sys, shutil
from PIL import Image
S, D, *N = sys.argv[1:]
for n in N:
    a = Image.open(f"{S}/{n}_c.png").convert("RGB").convert("RGBA"); a.putalpha(Image.open(f"{S}/{n}_g.png").convert("L")); a.save(f"{D}/{n}.png"); shutil.copy(f"{S}/{n}_m.png", f"{D}/{n}_m.png"); shutil.copy(f"{S}/{n}_n.png", f"{D}/{n}_n.png"); shutil.copy(f"{S}/{n}.glb", f"{D}/{n}.glb")
