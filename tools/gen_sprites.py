"""Planches de sprites brutes via `codex exec`. Relançable : saute l'existant. usage: gen_sprites.py <tmp> [noms]"""
import subprocess, pathlib, shutil, sys, re, os
from concurrent.futures import ThreadPoolExecutor
ROOT=pathlib.Path(__file__).resolve().parent.parent; OUT=ROOT/"assets"/"sheets"; IMG=ROOT/"assets"/"img"
WORK=pathlib.Path(sys.argv[1]); GEN=pathlib.Path.home()/".codex"/"generated_images"
BASE=("Game sprite sheet for an isometric tactics game, genuinely transparent background, no text, no labels, no grid lines, no ground, no cast shadows. "
"Wholly original character design, not resembling any existing franchise. Crisp realistic painted cyberpunk style, realistic slender adult human proportions with small head, about seven heads tall, strong readable silhouette, "
"neutral even lighting, camera looking down at about 45 degrees. Same character, same scale, same costume in every cell, full body with clear empty margin around each figure, nothing touching or overlapping. ")
GRID=("Portrait image, exact grid of 4 columns by 6 rows, evenly spaced. "
"Row 1: character faces the viewer (front view). Row 2: faces diagonally toward the lower LEFT of the image. Row 3: pure side profile facing LEFT. "
"Row 4: seen from behind at three quarters, facing the upper LEFT. Row 5: seen directly from behind, facing away. "
"In rows 1 to 5 the four columns are: standing ready, walking with left leg forward, walking with legs passing, walking with right leg forward. "
"Row 6, four different poses: hunched and dazed; kneeling on one knee working with hands; toppling backward; lying flat on the ground. Character: ")
VEH=("Landscape image, exact grid of 5 columns by 2 rows, evenly spaced, one vehicle per cell, no people. The same vehicle at the same scale in all ten cells, seen from above at about 45 degrees. Columns: vehicle pointing toward the viewer (front view); pointing to the lower LEFT; pure side profile pointing LEFT; pointing to the upper LEFT, seen from behind; pointing directly away from the viewer (rear view). Row 1: intact. Row 2: the same five views as a burnt-out, crushed, unlit wreck. Vehicle: ")
C={
"fanal":("op_fanal",GRID+"the woman of the reference portrait: long black asymmetrical coat to the calves with amber glowing seam, short silver-streaked curly hair, amber-lit translucent prosthetic left forearm, holding a short dark steel arc carbine."),
"mascaret":("op_mascaret",GRID+"the very broad man of the reference portrait: long sleeveless black armoured coat to the calves, big teal-lit hydraulic arm prostheses, patterned headscarf, black beard, holding a fat short-barrelled scattergun."),
"vingtdeux":("op_vingtdeux",GRID+"the young adult woman of the reference portrait: coral bob, goggles on forehead, long black glossy vinyl raincoat with coral glowing piping, copper data cables on the back, holding a compact rivet gun."),
"cormoran":("op_cormoran",GRID+"the tall thin old man of the reference portrait: long white braid, floor-length black coat of overlapping feather-like blades, pale blue glowing monocular eye, holding a very long railgun."),
"guard":(None,GRID+"a corporate militia trooper in matte graphite segmented armour over a dark padded bodysuit, short split tabard, faceless wide flat disc-shaped black helmet with one narrow glowing red light slit, thin red light line on the chest, holding a slim dark rifle with a lamp."),
"heavy":(None,GRID+"a massive corporate militia trooper in a thick matte graphite exoskeleton with exposed pistons, faceless wide flat disc-shaped black helmet with narrow glowing red light slit, red-lit power cell on the back, holding a heavy multi-barrel gun."),
"civ_a":(None,GRID+"an unarmed adult dock worker man, transparent rain poncho over dusty blue work clothes, breathing filter around the neck, empty hands."),
"civ_b":(None,GRID+"an unarmed adult woman street vendor, plum hooded raincoat with a thin violet light strip, leggings, rubber boots, empty hands."),
"ilse":(None,GRID+"an unarmed adult woman engineer about 45, short grey hair, round glasses, long magenta-plum lab coat, data tubes strapped on the back."),
"drone":(None,"Landscape image, exact grid of 5 columns by 2 rows, evenly spaced. A bat-like flying surveillance drone: matte graphite oval body, one round glowing red eye, two folded membrane wings of black fabric and steel ribs. Columns: front view facing viewer; facing lower LEFT; side profile facing LEFT; facing upper LEFT from behind; seen from directly behind. Row 1 wings raised, row 2 wings lowered."),
"boss":(None,"Portrait image, exact grid of 3 columns by 5 rows, evenly spaced. A giant four-legged walking machine: matte black armoured lighthouse lantern room as body with a glowing red-white glass lamp under an angular steel roof, four long jointed graphite legs with exposed pistons, two short cannons in front. Row 1 front view facing viewer; row 2 facing lower LEFT; row 3 side profile facing LEFT; row 4 from behind facing upper LEFT; row 5 seen from directly behind. Columns: standing; stepping with one diagonal leg pair raised; stepping with the other diagonal pair raised."),
"props":(None,"Landscape image, exact grid of 4 columns by 2 rows, evenly spaced, eight separate objects, one per cell. Dark cyberpunk industrial design, black steel and carbon. Row 1: a single square armoured cargo case with thin cyan light strip; two stacked cargo cases strapped together; a black capacitor drum with glowing orange band; a tall electrical relay pylon with three rings and amber glass insulators. Row 2: a tall glass cylinder of glowing teal data on a dark hexagonal pedestal with steel cap; a tall thin black steel street lamp with an amber glass light head centered on top; a steel mooring bollard with cable; a small moored black cargo skiff with tarpaulin and tiny lamp."),
"berline":(None,VEH+"a compact civilian electric town car of 2091, matte black body with thin amber light strips, rain-slick rounded roof, covered wheels."),
"fourgon":(None,VEH+"a boxy armoured six-wheeled cargo truck, matte graphite plates, narrow red light slit instead of a windscreen, small twin gun turret on the roof."),
"glisseur":(None,VEH+"a wingless hovering flyer without wheels, long black dragonfly-like hull, four round glowing cyan ducted fans at the corners, glass canopy."),
"rhino":(None,VEH+"a low heavy tracked battle vehicle, matte graphite angular armour, one short thick cannon pointing straight forward, single round glowing red lens."),
}
def transparent(f):
    import cv2
    i=cv2.imread(str(f),-1)
    return i is not None and i.ndim==3 and i.shape[2]==4 and (i[:,:,3]<10).mean()>.4
def run(k):
    dst=OUT/f"{k}.png"
    if dst.exists(): return f"{k}: skip"
    d=WORK/("s_"+k); d.mkdir(parents=True,exist_ok=True); ref,p=C[k]
    exe=shutil.which("codex.cmd") or shutil.which("codex")
    cmd=[exe,"exec","--skip-git-repo-check","--json","-s","read-only","-C",str(d)]
    if ref: cmd+=["-i",str(IMG/f"{ref}.png")]
    pr="Use the built-in image_gen tool exactly once to create this image with a transparent background, then stop. Do not write code or files.\n\n"+BASE+p
    for _ in range(4):
        try: r=subprocess.run(cmd+["-"],input=pr,capture_output=True,text=True,encoding="utf-8",errors="replace",timeout=600)
        except subprocess.TimeoutExpired: continue
        (d/"log.txt").write_text(r.stdout+"\n--ERR--\n"+r.stderr,encoding="utf-8")
        m=re.search(r'"thread_id":"([^"]+)"',r.stdout)
        f=sorted((GEN/m.group(1)).glob("*.png"),key=os.path.getmtime) if m else []
        if f and transparent(f[-1]): shutil.copy(f[-1],dst); return f"{k}: ok"
    return f"{k}: FAILED {r.stdout[-300:]}"
with ThreadPoolExecutor(6) as ex:
    for x in ex.map(run,sys.argv[2:] or list(C)): print(x,flush=True)
