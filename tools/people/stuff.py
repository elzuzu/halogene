"""Matières carrelables peintes par Codex CLI : python stuff.py DOSSIER [noms]. Écrit nom.png."""
import subprocess, pathlib, shutil, sys, re, os
from concurrent.futures import ThreadPoolExecutor
from PIL import Image
D = pathlib.Path(sys.argv[1]); GEN = pathlib.Path.home() / ".codex/generated_images"
K = {
 "laiton": "polished old brass metal, warm gold tone, fine brushing, small dents, darker brown patina in the recesses, a few bright scratches",
 "cuivre": "polished copper metal, warm orange pink tone, fine brushing, heat tint hints of violet and gold, small scratches",
 "vertdegris": "turquoise verdigris patina over old copper, teal and mint tones, patches where bare orange copper shows through",
 "acier": "blackened gunmetal steel, cool dark blue grey, subtle brushed strokes, fine scratches, slight oil sheen variation",
 "argent": "worn bare steel, light cool grey, brushed, small nicks and scratches, slightly darker stains",
 "noyer": "dark walnut wood, oiled, flowing long horizontal grain, rich red brown, few fine dents",
 "cuir": "wrapped brown leather strips, diagonal overlapping bands with stitched edges, worn lighter ridges",
 "gomme": "black rubber grip surface, fine diamond checkered knurling, dark charcoal, slightly dusty",
 "email": "chipped glossy enamel paint in flat very light warm grey, scattered small chips and scratches exposing dark steel, thin dark outlines around the chips, most of the surface intact",
 "ceramique": "pearl white glazed ceramic, very clean, faint warm to cool cloudiness, a few hairline cracks",
 "plasma": "abstract glowing energy inside glass, greyscale only, bright white wavy filaments and soft swirls on mid grey, no black",
}
P = ("Use the built-in image_gen tool exactly once, then stop. Do not write any code or files. Output a square 1024x1024 image.\n"
 "A seamless tileable material texture, seen perfectly flat from the front, filling the whole image edge to edge: {k}. "
 "Even flat lighting, no shadow, no vignette, no perspective, no object, no border, no text, no logo. Uniform detail density over the whole surface. "
 "Style: premium hand painted texture of a stylised 2026 action game, confident crisp brush planes, readable shapes, rich colour variation, not photographic.")
def run(n):
    dst = D / f"{n}.png"
    if dst.exists(): return n + " déjà là"
    exe = shutil.which("codex.cmd") or shutil.which("codex")
    for _ in range(2):
        try: r = subprocess.run([exe, "exec", "--skip-git-repo-check", "--json", "-s", "read-only", "-C", str(D), "-"], input=P.format(k=K[n]), capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=500)
        except subprocess.TimeoutExpired: continue
        m = re.search(r'"thread_id":"([^"]+)"', r.stdout); f = sorted((GEN / m.group(1)).glob("*.png"), key=os.path.getmtime) if m else []
        if f: shutil.copy(f[-1], dst); return f"{n} ok {Image.open(dst).size}"
    return f"{n} ÉCHEC {r.stdout[-300:]}"
with ThreadPoolExecutor(6) as ex:
    for x in ex.map(run, sys.argv[2:] or K): print(x, flush=True)
