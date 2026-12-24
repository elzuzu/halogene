"""Images de la Veillée peintes par Codex CLI : python images.py DOSSIER [noms]. Écrit nom.png."""
import subprocess, pathlib, shutil, sys, re, os
from concurrent.futures import ThreadPoolExecutor
from PIL import Image
D = pathlib.Path(sys.argv[1]); GEN = pathlib.Path.home() / ".codex/generated_images"
T = ("A seamless tileable material texture, seen perfectly flat from the front, filling the whole image edge to edge: {k}. Even flat lighting, no shadow, no vignette, no perspective, no object, no border, no text. Uniform detail density. "
 "Style: premium hand painted texture of a stylised 2026 action game, confident crisp brush planes, readable shapes, not photographic. Output a square 1024x1024 image.")
S = ("A sprite sheet of 16 square game icons in a strict 4 columns by 4 rows grid, equal cells of 256 pixels, one centred object per cell filling about 75 percent of its cell, plain pure black background everywhere, no frames, no borders, no text, no numbers. Output a square 1024x1024 image. "
 "Style: premium hand painted icons of a stylised dark cyberpunk 2026 action game, crisp silhouettes, blackened steel and worn brass, strong coloured glow, each icon a different dominant colour. Cells in reading order: {k}.")
K = {
 "aile": T.format(k="dusty moth wing scales, charcoal and ash violet with fine pale branching veins and soft darker bands"),
 "chitine": T.format(k="glossy black insect chitin plates, cool blue and violet sheen, fine ridges and pores"),
 "poil": T.format(k="short dense dark grey fur in overlapping tufts, pale tips, slightly violet"),
 "icones": S.format(k="1 three small brass lanterns orbiting in a circle, amber; 2 a forked lightning bolt leaving a copper coil, electric violet; 3 a circular wave of sea foam, teal; 4 a fan of flying steel rivets, coral red; 5 a long steel harpoon in flight, ice blue; 6 an iron brazier with a pool of fire, orange; 7 three glowing mechanical fireflies, lime green; 8 a lighthouse lamp throwing a beam, pale gold; "
   "9 a clenched mechanical fist with sparks, red; 10 a clockwork gear with a running hand, cyan; 11 a glass lens with expanding rings, turquoise; 12 a horseshoe magnet pulling embers, orange; 13 a riveted steel breastplate, steel blue; 14 a winged boot, green; 15 a glass heart filled with light, pink; 16 a four leaf clover made of brass, gold green"),
 "evolutions": S.format(k="1 a crown of eight burning lanterns like a small sun, white gold; 2 a storm cloud caged in copper with many lightning bolts, violet white; 3 a huge breaking tidal wave ring, bright teal; 4 a spinning ring of a hundred rivets like a saw blade, scarlet; 5 three crossed harpoons with frost, ice white; 6 an erupting volcano shaped iron furnace, molten orange; 7 a swarm of fireflies shaped like a bird, bright green; 8 a double headed lighthouse lamp with two opposite beams, radiant yellow; "
   "9 a closed armoured steel chest with a glowing amber seam; 10 the same chest wide open with golden light bursting out; 11 a small red first aid lantern with a white cross shape; 12 a white flash bomb with a star burst; 13 a glowing ember crystal, amber; 14 a glowing ember crystal, teal; 15 a glowing ember crystal, crimson; 16 a moth skull with glowing eyes, magenta"),
 "veillee": "A wide cinematic key art illustration for a dark cyberpunk action game. Four silhouetted figures in long black coats stand back to back in the middle of a flooded night plaza, holding a single blazing amber lantern; all around them, in the dark, thousands of giant mechanical moths with magenta eyes spiral towards the light; rain, wet reflections, tall black art deco towers. Painterly graphic novel style, strong contrast of warm amber centre and cold blue violet night. No text, no logo. Output landscape 1536x1024.",
}
def run(n):
    dst = D / f"{n}.png"
    if dst.exists(): return n + " déjà là"
    exe = shutil.which("codex.cmd") or shutil.which("codex")
    for _ in range(2):
        try: r = subprocess.run([exe, "exec", "--skip-git-repo-check", "--json", "-s", "read-only", "-C", str(D), "-"], input="Use the built-in image_gen tool exactly once, then stop. Do not write any code or files.\n" + K[n], capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=500)
        except subprocess.TimeoutExpired: continue
        m = re.search(r'"thread_id":"([^"]+)"', r.stdout); f = sorted((GEN / m.group(1)).glob("*.png"), key=os.path.getmtime) if m else []
        if f: shutil.copy(f[-1], dst); return f"{n} ok {Image.open(dst).size}"
    return f"{n} ÉCHEC {r.stdout[-300:]}"
def go(names):
    with ThreadPoolExecutor(6) as ex:
        for x in ex.map(run, names): print(x, flush=True)
if __name__ == "__main__": go(sys.argv[2:] or K)
