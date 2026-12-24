"""Peint les guides avec Codex CLI : python paint.py DOSSIER [noms]. Écrit nom_fb_p.png et nom_lr_p.png."""
import subprocess, pathlib, shutil, sys, re, os
from concurrent.futures import ThreadPoolExecutor
from PIL import Image
D = pathlib.Path(sys.argv[1]); SH = pathlib.Path(__file__).resolve().parents[2] / "assets/sheets"; GEN = pathlib.Path.home() / ".codex/generated_images"
WHO = {
 "fanal": "a commander woman around 45, brown skin, short curly dark hair with one bold silver streak, black waxed leather long coat with thin glowing amber piping along every edge, short capelet, her LEFT forearm and hand are translucent glass prosthetic glowing amber gold inside, black trousers, laced black boots",
 "mascaret": "a massive bearded dock worker, olive skin, black and grey patterned keffiyeh wrapped on his head with a tail in the back, sleeveless black long leather coat open on a dark shirt, both arms fully mechanical in brushed steel with small teal lights, brown belt, heavy boots",
 "vingtdeux": "a young punk electrician woman, East Asian, vivid coral pink spiky hair shaved on one side, brass goggles on the forehead, glossy black vinyl long coat with coral red piping, dark cargo trousers, copper cables across the back, black gloves on both hands",
 "cormoran": "an old tall sniper man, pale skin, long white hair, braid and white beard, one eye replaced by a glowing cyan lens, long cloak made of layered black crow feathers with blue and violet iridescent tips, dark leather sleeves",
 "ilse": "a scientist woman around 60, short silver hair, round glasses, burgundy long coat with dark lapels, black vest and trousers, backpack with two glowing violet glass tanks and tubes",
 "guard": "a faceless corporate enforcer, black lacquered steel armour plates with worn silver edges, wide conical black metal hat, full black helmet with one thin glowing red visor slit, short black armoured skirt with torn dark red lining, black gloves, armoured boots",
 "heavy": "a huge faceless armoured trooper, thick black and gunmetal plates with worn edges, small red status lights, flat black disc cap, black helmet with glowing red visor slit, exposed hydraulic parts, backpack with a big glowing red reactor tank, black gloves",
 "civ_a": "a tired dock resident man, medium brown skin, short black hair, worn translucent grey-blue raincoat, respirator hanging at the neck, denim-blue work trousers, brown boots",
 "civ_b": "a hooded resident woman (hood up; in the profile views the hood side is plain fabric and only the real modelled face in front of it is skin, never paint a second face on the hood), dark plum purple oilskin raincoat with thin violet reflective piping, black trousers, tall black rubber boots",
}
MACH = {
 "berline": "a compact civilian electric city car: glossy black wet paint, large dark tinted windscreen, side windows and rear window with cool blue reflections, clear door seams and handles, one thin amber light strip across the front and one across the back, dark alloy wheels",
 "fourgon": "an armoured corporate riot truck, 8 wheels: matte black and gunmetal riveted plates with worn silver edges, narrow dark windscreen, one glowing red light strip above the windscreen, small red markers on the sides, roof hatches and vents, twin gun turret",
 "rhino": "a heavy assault tank: black and gunmetal armour plates with chipped edges, rivets, hatches, grilles, faded dark red stripes, muddy steel tracks, one round glowing red eye lens low at the front, thick cannon",
 "glisseur": "a dragonfly shaped flying shuttle: glossy black segmented carapace with blue petrol iridescence, big dark glass cockpit canopy on the nose with cool reflections, four ducted rotors with thin glowing cyan light rings",
 "drone": "a mechanical bat surveillance drone: black gunmetal body with panel lines, one big glowing red eye lens at the front, dark leathery grey wing membranes with visible veins and metal bones",
 "boss": "a giant four legged walking lighthouse: black forged iron pagoda roof with ribs, round lantern room with bright glowing red glass panes behind iron bars, gunmetal octagonal platform with rivets and small red lights, pistons and worn steel on the insect legs, twin guns",
}
PROP = {
 "caisse": ((0, 0), "a sci-fi armoured cargo crate: black gunmetal steel, dark recessed panels, worn silver edges and corner caps, latches, an X brace on the lid, one small glowing cyan strip on each side plate, a few faded white stencil marks without letters"),
 "pile": ((1, 0), "two stacked sci-fi armoured cargo crates held by two brown webbing straps with metal buckles: black gunmetal steel, worn silver edges, small glowing cyan strips on the side plates"),
 "baril": ((2, 0), "an explosive electric capacitor barrel: black gunmetal steel with bolted clamps and worn edges, one glowing orange amber ring all around the raised middle band, small faded hazard stripes"),
 "relais": ((3, 0), "an electric relay tower on a dock: black forged iron lattice base with worn silver edges, three iron rings carrying ribbed insulators made of glowing AMBER ORANGE glass, small control cabinet with a tiny amber screen"),
 "console": ((0, 1), "a data terminal: black gunmetal octagonal pedestal with small glowing teal screens, tall glass cylinder filled with bright glowing TEAL data streams, bolted dark metal cap"),
 "barque": ((3, 1), "a small canal cargo barge: black tarred hull with worn edges and black rubber fenders, olive green tarpaulin with straps over the cargo, rusty dark steel cabin with one small glowing amber window, little amber lantern on a mast"),
 "lampadaire": ((1, 1), "a dock street lamp: black cast iron post with worn silver edges and bolts, octagonal lantern on top with bright warm amber glowing glass panes between iron bars, dark metal cap"),
}
MACH |= {k: v[1] for k, v in PROP.items()}
ARMS = {
 "a_fanal": "an arc carbine: blackened steel receiver, polished BRASS cage and fittings, warm brown leather wrapped stock and grip, bright glowing AMBER glass coil rings around the barrel",
 "a_mascaret": "a double barrel blunderbuss: heavy flared barrels in TURQUOISE verdigris copper with worn bright copper rims, dark walnut wood stock, small glowing teal strip on the receiver",
 "a_vingtdeux": "an industrial rivet gun: glossy CORAL RED enamel body with chipped paint and white warning stripes, big round steel drum magazine with copper rivet heads, polished steel air tank at the back, black rubber grip",
 "a_cormoran": "a long harpoon rifle: BONE WHITE and pale blue lacquered body, blued steel barrel, sharp bright silver harpoon tip, scope with a glowing icy BLUE lens, spool of pale cable",
 "a_aiguille": "a silent needle pistol: PEARL WHITE ceramic body, long matte grey silencer, glass vial of glowing CYAN liquid on top, dark blue rubber grip",
 "a_veilleuse": "a regulation corporate rifle: matte charcoal black angular body with ONE bold crimson RED band and small white number-like ticks, worn silver edges, a red glowing lantern lens under the barrel",
 "a_crecelle": "a rotary machine gun: gunmetal grey body, six dark steel barrels with heat-blued tips, drum with bold YELLOW and black hazard stripes, yellow carrying handle",
 "a_chalumeau": "a flamethrower: two bright ORANGE gas bottles with white bands, copper pipes, soot blackened flared steel nozzle, small glowing orange pilot light",
 "a_foudre": "a tuning fork lightning gun: deep VIOLET lacquered body, white ceramic ribbed insulators, two polished copper prongs with glowing violet rings",
 "a_verrier": "a shoulder launcher: OLIVE GREEN tube with white stencil bars and chipped paint, dark steel ends, front shell made of glowing EMERALD GREEN glass",
 "a_meridien": "a precision beam rifle: polished GOLD rails and rings, IVORY white body, dark red wood stock, big glowing pale yellow lens at the front",
 "a_petard": "a demolition shaped charge: dark steel disc with bold ORANGE and black hazard stripes on the rim, four rubber clamps, a glowing orange ring on the front",
}
MACH |= {k: v + ". Strong saturated colour blocks, instantly recognisable from far away; every part of the model is painted" for k, v in ARMS.items()}
WHO |= MACH
BASE = ("Use the built-in image_gen tool exactly once in EDIT mode, with image 1 as the picture to edit, then stop. Do not write any code or files. Output landscape 1536x1024.\n"
 "Image 1 is a grey 3D clay render showing the same character twice side by side ({views}). Paint over it to make it a finished colour texture reference that will be projected back on the 3D model. "
 "ABSOLUTE RULE: keep exactly the same silhouettes, poses, proportions, positions, scale, camera and layout as image 1, pixel aligned; do not move, resize, crop or add anything outside the silhouettes; empty open hands, no weapon, nothing held. Background stays pure flat white. "
 "{ref}"
 "Character: {who}. Paint details inside the shapes: seams, buckles, straps, stitching, zips, folds, metal wear, face features with clear readable eyes. "
 "Style: premium hand painted stylised action game character of 2026, graphic novel feeling: confident chiselled brush planes, crisp shapes, solid ink-black accents in the creases, bold readable colour blocks, slightly brighter mid tones than reality so black leather reads as dark blue-grey with lighter painted edges. "
 "Soft neutral even light from above, no strong directional light, no cast shadow, no rim light, no glow bleeding outside the shapes. No text, no logo.")
def run(j):
    n, a = j; dst = D / f"{n}_{a}_p.png"
    if dst.exists(): return f"{n} {a}: skip"
    rp = D / f"{n}_ref.png"
    if n in ARMS: rp = None
    elif n in PROP:
        (x, y), _ = PROP[n]; q = Image.open(pathlib.Path(__file__).resolve().parent / "src/props.png").convert("RGBA"); w = Image.new("RGB", (384, 384), (120, 120, 120)); q = q.crop((x * 384, y * 384, x * 384 + 384, y * 384 + 384)); w.paste(q, (0, 0), q); w.resize((768, 768)).save(rp)
    elif n in MACH:
        q = Image.open(SH.parents[1] / "archive_v6/spr" / f"{n}.png").convert("RGBA"); q = q.crop((0, 0, q.width, q.height // (5 if n == "boss" else 2))); w = Image.new("RGB", q.size, (120, 120, 120)); w.paste(q, (0, 0), q); w.save(rp)
    else:
      sh = Image.open(SH / f"{n}.png").convert("RGB"); w, h = sh.size; r = Image.new("RGB", (w // 2, h // 6)); r.paste(sh.crop((0, 0, w // 4, h // 6)), (0, 0)); r.paste(sh.crop((0, 4 * h // 6, w // 4, 5 * h // 6)), (w // 4, 0)); r.resize((w, h // 3), Image.LANCZOS).save(rp)
    im = [D / f"{n}_{a}.png"] + ([rp] if rp else []); ref = "Image 2 shows the costume and colours to follow (ignore its pose and weapon). " if rp else ""
    if a == "lr": im.append(D / f"{n}_fb_p.png"); ref += f"Image {len(im)} is the already painted front and back of the very same model: match its colours, materials, details and paint style exactly. "
    pr = BASE.format(views="front and back" if a == "fb" else "left profile and right profile", ref=ref, who=WHO[n])
    if n in MACH: pr = pr.replace("same character", "same machine").replace("empty open hands, no weapon, nothing held", "no added parts").replace("costume", "design").replace("(ignore its pose and weapon)", "(ignore its angle)").replace("Character:", "Machine:").replace("seams, buckles, straps, stitching, zips, folds, metal wear, face features with clear readable eyes", "panel lines, bolts, hatches, vents, glass, lights, metal wear, chipped edges").replace("black leather reads", "black metal reads")
    exe = shutil.which("codex.cmd") or shutil.which("codex")
    for _ in range(2):
        try: r = subprocess.run([exe, "exec", "--skip-git-repo-check", "--json", "-s", "read-only", "-C", str(D), *[x for i in im for x in ("-i", str(i))], "-"], input=pr, capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=600)
        except subprocess.TimeoutExpired: continue
        m = re.search(r'"thread_id":"([^"]+)"', r.stdout)
        f = sorted((GEN / m.group(1)).glob("*.png"), key=os.path.getmtime) if m else []
        if f: shutil.copy(f[-1], dst); return f"{n} {a}: ok {Image.open(dst).size}"
    return f"{n} {a}: FAILED {r.stdout[-300:]} {r.stderr[-200:]}"
def both(n): return run((n, "fb")) + " | " + run((n, "lr"))
with ThreadPoolExecutor(9) as ex:
    for x in ex.map(both, sys.argv[2:] or [n for n in WHO if n not in MACH]): print(x, flush=True)
