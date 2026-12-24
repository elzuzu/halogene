"""Génère les images du jeu via `codex exec` (outil image_gen intégré). Relançable : saute l'existant."""
import subprocess, pathlib, shutil, sys, re, os
from concurrent.futures import ThreadPoolExecutor
ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "img"
WORK = pathlib.Path(sys.argv[1]); WORK.mkdir(parents=True, exist_ok=True)
GEN = pathlib.Path.home() / ".codex" / "generated_images"
STYLE = ("Original video game art, realistic cinematic cyberpunk concept art with visible brushwork, flooded megacity harbour at night in heavy rain, "
 "raw concrete, brushed steel, holographic panels, near-black and steel blue palette, cold cyan and magenta neon, with amber light reserved as a rare warm accent. "
 "Wholly original design, not resembling any existing franchise, film or game. No text, no letters, no logos, no watermark. ")
P = STYLE + "Square character portrait, bust, three-quarter view, dark misty background, cold cyan rim light. "
TEX = "Seamless tileable square game texture, flat orthographic view, even diffuse lighting with no directional shadows, no perspective, no text, no objects. "
J = {
 "keyart": STYLE + "Wide 3:2 landscape key art: four clearly different people in long black coats seen from behind on a rain-soaked steel footbridge: a curly-haired woman with a glowing amber forearm, a huge bearded man with a headscarf and hydraulic shoulders, a small woman with a coral bob and copper cables, a tall old man with a long white braid; in front of them an immense dark flooded megacity where one single district lights up. Large calm dark sky in the upper third for a title.",
 "op_fanal": P + "Woman about 40, brown skin, short silver-streaked curly hair, long black asymmetrical waxed coat with a high collar and amber glowing seam, translucent prosthetic forearm lit amber from inside, calm determined look.",
 "op_mascaret": P + "Very broad man about 50, North African, thick black beard with grey, dark patterned headscarf, long sleeveless black armoured coat over exposed teal-lit hydraulic shoulder prostheses, kind but stubborn expression.",
 "op_vingtdeux": P + "Young adult Japanese woman about 25, asymmetrical coral-dyed bob, long black glossy vinyl raincoat with coral glowing piping worn open over a technician jumpsuit, copper data cables plugged behind the ear, goggles on forehead, mischievous smirk.",
 "op_cormoran": P + "Tall thin Scandinavian man about 60, pale, long white braid, floor-length black coat made of overlapping feather-like blades, one pale blue glowing mechanical monocular eye, barrel of a long railgun over the shoulder, distant gaze.",
 "recrues": STYLE + "Character portrait sheet: exact 4 columns by 3 rows grid of equal square cells touching edge to edge with no borders, landscape 4:3 image. Each cell holds one bust portrait, head centred and fully inside its cell, dark misty background, cold cyan rim light, long black coat with high collar. Twelve clearly different adults of varied origins, ages and builds: a shaven-headed woman with a throat implant, a freckled red-haired young man, an old woman with round smoked glasses, a heavy man with a scarred cheek, a tall dark-skinned man with thin braids, a woman with a grey undercut, an androgynous person with a chrome jaw, a stocky woman with a woollen cap, a gaunt man with a bandaged eye, a South Asian man with a trimmed beard and copper earpiece, a young woman with a white streak and nose ring, an older man with tattooed temples.",
 "npc_dispatch": P + "Elderly Black woman radio operator, headset of brass and fibre optics, dark wool shawl, lit by green holographic dials, warm wise face.",
 "npc_director": P + "Austere androgynous executive about 55 in an immaculate white high-collared pleated coat with a halo-shaped porcelain headdress, cold white light instead of amber, unsettling serenity.",
 "map": STYLE + "Wide 3:2 top-down illustrated map of a harbour city built on five distinct islands joined by bridges, curved breakwaters, canals, docks, a giant lighthouse tower at the centre island; nearly everything unlit, ink-blue water, subtle engraved contour lines.",
 "m1": STYLE + "Wide 3:2 scene: foggy wharf with cranes and stacked fish crates, dead street lamps, one old electrical relay pillar sparking amber.",
 "m2": STYLE + "Wide 3:2 scene: a prison barge moored in a narrow canal between tall tenements, white searchlight beams, a small light in one porthole.",
 "m3": STYLE + "Wide 3:2 scene: a monumental archive hall like a cathedral with walls of glowing glass ledger cylinders, reflective flooded floor, empty.",
 "m4": STYLE + "Wide 3:2 scene: a tidal power station with huge bronze turbines behind an improvised barricade at night, waves crashing, amber flood lamps.",
 "m5": STYLE + "Wide 3:2 scene: a colossal white lighthouse tower rising from a plaza ringed by canals, its cold beam sweeping, a four-legged lamp-headed machine silhouette standing guard at its foot.",
 "tex_wall": TEX + "Brutalist megacity wall: dark raw concrete panels with steel seams, recessed cable conduits, water stains.",
 "tex_ground": TEX + "Dark wet megacity plaza floor: large black concrete slabs with narrow steel drainage joints, scuffs and oil stains.",
 "tex_road": TEX + "Dark worn asphalt with small cracks, patched repairs, fine gravel grain.",
 "tex_metal": TEX + "Corrugated shipping metal sheet painted matte charcoal, scratches and rust, one thin faded magenta stripe, vertical ridges.",
 "signs": "Game texture sheet, exact 4 columns by 2 rows grid of equal cells, pure black background. Each cell contains one glowing neon tube pictogram shop sign, centered with margin: a noodle bowl, an octopus, a mechanical hand, a pill capsule, a circuit heart, a crescent moon with anchor, a fish skeleton, a robot cat face. Colours magenta, cyan, violet, acid green. No letters, no text, no brand.",
 "ads": "Game texture sheet, exact 4 columns by 2 rows grid of equal cells, pure black background, each cell filled by one glowing translucent holographic advertisement picture with scanlines, all invented, no text, no letters, no logos, no brands: a giant koi fish, a chrome hand holding a pill, a masked dancer silhouette, a steaming noodle bowl, a blinking eye, a rotating perfume bottle, a jellyfish, a city skyline inside a light bulb. Colours magenta, cyan, violet.",
 "icons": "Game UI icon sheet, exact 4 columns by 2 rows grid of equal cells, pure black background, flat white bold simple glyphs, one centered per cell with generous margin. Row 1: burning flare, dome shield, lightning bolt crossing a circuit, harpoon. Row 2: medical cross with drop, boot with speed lines, lantern, target reticle. No text.",
}
def run(k):
    dst = OUT / f"{k}.png"
    if dst.exists(): return f"{k}: skip"
    d = WORK / k; d.mkdir(exist_ok=True)
    pr = "Use the built-in image_gen tool exactly once to create this image, then stop. Do not write any code or files.\n\n" + J[k]
    exe = shutil.which("codex.cmd") or shutil.which("codex")
    for _ in range(2):
        try:
            r = subprocess.run([exe, "exec", "--skip-git-repo-check", "--json", "-s", "read-only", "-C", str(d), "-"], input=pr, capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=900)
        except subprocess.TimeoutExpired: continue
        (d / "log.txt").write_text(r.stdout + "\n--ERR--\n" + r.stderr, encoding="utf-8")
        m = re.search(r'"thread_id":"([^"]+)"', r.stdout)
        if m:
            f = sorted((GEN / m.group(1)).glob("*.png"), key=os.path.getmtime)
            if f: shutil.copy(f[-1], dst); return f"{k}: ok"
    return f"{k}: FAILED {r.stdout[-300:]} {r.stderr[-200:]}"
only = sys.argv[2:] or list(J)
with ThreadPoolExecutor(6) as ex:
    for x in ex.map(run, only): print(x, flush=True)
