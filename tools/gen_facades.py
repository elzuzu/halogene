"""Images sources des immeubles via Codex CLI -> tools/facades_src/. Puis tools/bake_facades.py. Relançable : saute l'existant.
usage : python tools/gen_facades.py DOSSIER_TEMPORAIRE [noms]"""
import subprocess, pathlib, shutil, sys, re, os
from concurrent.futures import ThreadPoolExecutor
ROOT = pathlib.Path(__file__).resolve().parent
OUT = ROOT / "facades_src"; OUT.mkdir(exist_ok=True); (OUT / ".gdignore").touch()
WORK = pathlib.Path(sys.argv[1]); WORK.mkdir(parents=True, exist_ok=True)
GEN = pathlib.Path.home() / ".codex" / "generated_images"
BASE = ("Photorealistic AAA game albedo texture, 2026 quality, razor sharp, strictly flat orthographic front elevation, zero perspective, filling the whole image edge to edge. "
 "Flat even overcast diffuse lighting: no cast shadows from a sun, no glow, no lit lamps. No sky, no ground, no people, no text, no letters, no logos. ")
KEY = ("CRITICAL: every single glass pane is painted as one perfectly flat, uniform, pure chroma green colour #00FF00 with crisp edges, no reflection, no gradient, nothing visible behind it (it is a mask to be replaced later). "
 "Nothing else in the image is green. ")
F = BASE + ("Square image: repeating module of a high-rise wall in a decaying cyberpunk harbour megacity, exactly 3 identical-height storeys stacked and exactly 4 equal window bays per storey, 12 windows in a strict regular grid. "
 "The top edge and the bottom edge both fall exactly on the horizontal slab line between two storeys so the module repeats vertically. ") + KEY
S = BASE + "Wide landscape 2:1 image: the ground floor only of a cyberpunk megacity building, one storey, pavement line exactly at the bottom edge, slab line exactly at the top edge. " + KEY
R = ("Photorealistic AAA game albedo texture, 2026 quality, razor sharp, strictly vertical top-down orthographic view, square, filling the whole image. Flat even diffuse lighting, no cast shadows. No text, no logos, no people. "
 "Rooftop surface of a cyberpunk megacity building at night in rain, only flat elements lower than 20 centimetres: ")
J = {
 "fac0": F + "Style: raw board-marked brutalist concrete, deep window reveals, steel two-pane windows, rust streaks under sills, exposed conduits running vertically between bays.",
 "fac1": F + "Style: dark graphite metal cladding panels with visible bolts and seams, very wide ribbon windows of three panes almost touching, thin steel fins.",
 "fac2": F + "Style: grimy dark brown-red brick tenement, steel lintels, narrow sash windows of two panes, small rusty balcony rails, cables stapled to the wall.",
 "fac3": F + "Style: stained off-white ceramic tile housing block, square four-pane windows, small dented air-conditioning units under some windows, drip stains.",
 "fac4": F + "Style: sleek black corporate curtain wall, tall full-height glass panes, thin dark bronze mullions, narrow opaque black spandrel strips between storeys.",
 "fac5": F + "Style: prefabricated capsule modules in worn grey-teal painted steel, large rounded-corner single-pane windows, hatches, vents, thick gaskets and pipes between capsules.",
 "fac6": F + "Style: dark concrete megastructure with projecting steel balconies seen frontally, large sliding two-pane glass doors, corrugated sheet infill, ventilation ducts.",
 "fac7": BASE + "Square image: windowless monolithic wall of a sinister corporate transmission tower: huge black ceramic armour plates in strict horizontal courses, recessed seams, antenna sockets, louvred vents, tiny dull red inlays. Top edge matches bottom edge for vertical repetition. No glass, no green.",
 "shop0": S + "A closed-looking noodle bar and a repair shop side by side: two wide shop windows, a metal double door with one glass pane, riveted dark steel frames, tiled plinth.",
 "shop1": S + "Industrial frontage: two rolled-down graffiti-free corrugated steel shutters, one steel security door with small glass porthole, one long high horizontal window strip, pipes, meters, concrete plinth.",
 "shop2": S + "Residential lobby: central recessed glass double door, tall narrow windows on both sides, dark stone cladding, brushed steel intercom panel, vents.",
 "shop3": S + "Clinic and arcade frontage: four tall glass bays separated by black metal pillars, a horizontal metal fascia above, scuffed black ceramic plinth.",
 "roof0": R + "dark bitumen membrane in overlapping strips, patched repairs, puddle stains, two flat drain grates, thin cable trays.",
 "roof1": R + "large concrete pavers with dark joints, moss-free grime, one long flat steel cable duct, scattered gravel in the corners.",
 "roof2": R + "ribbed dark zinc sheet roofing with standing seams, rust at the fixings, one flat square access hatch, one flat glassless skylight frame with metal cover.",
 "roof3": R + "black solar panels in a tidy grid over dark membrane, narrow maintenance walkway of steel grating, cable runs.",
 "hvac": "Photorealistic AAA game albedo texture sheet, razor sharp, flat orthographic views, even diffuse lighting, no shadows, no text. Exactly two equal square cells side by side, wide 2:1 image, filled edge to edge. Left cell: top view of a rooftop industrial air-conditioning unit, one big round fan behind a wire guard in a worn grey painted steel housing. Right cell: front view of the side of the same unit, horizontal louvres, bolts, warning-free dented panel, rust.",
 "rooms": "Game texture atlas for interior mapping, exact 4 columns by 2 rows grid of equal square cells, touching edge to edge, no borders, no text. Each cell is a strict one-point-perspective view into a small box-shaped room at night, camera exactly centred, vanishing point at the cell centre, the back wall is a centred square exactly half the cell width; floor, ceiling and both side walls fill the rest up to the cell edges. Photorealistic, lit from inside by its own lamps, rich detail, no people. Rooms: cramped apartment with warm lamp and bookshelves; cold white office with monitors; kitchen with cyan neon tube; living room with magenta holographic screen; workshop full of electronics with amber lamps; bedroom with curtains and dim orange light; server room with blue lights; hydroponic plant room with violet light.",
 "envcity": "Equirectangular 360 degree panorama, wide 2:1 image, night: horizon line at mid-height all around with a dense blurred cyberpunk skyline of thousands of small warm, cyan and magenta window lights and large neon billboards, low glowing orange-violet smog above the horizon fading to nearly black zenith, lower half dark wet ground reflecting the lights. Left and right edges match seamlessly. No text, no people.",
}
# --- Identité des cinq zones : Brumes, Pontons, Archives, Marémotrice, Phare ---------------------
G = ("Photorealistic AAA game albedo texture, 2026 quality, razor sharp, strictly vertical top-down orthographic view, square, filling the whole image, seamless tileable on all four edges, uniform detail density. "
 "Flat even diffuse lighting, no cast shadows, no puddle reflections, no text, no logos, no people, no objects standing on it: ")
N = ("Texture atlas, exact 4 columns by 2 rows grid of equal square cells, wide 2:1 image, pure black #000000 background everywhere, no borders, no text, no letters. Each cell holds one single centred glowing neon tube street sign icon, "
 "clean tube lines with soft glow, filling about 70 percent of the cell, never touching the cell edges. ")
J.update({
 "fac8": F + "Style: old fishermen's harbour house, tarred black and faded sea-green overlapping timber planks, small two-pane windows with worn wooden frames and side shutters, rope hooks, salt stains.",
 "fac9": F + "Style: sooty old dockside brick warehouse with exposed dark timber beams, patches of rusty tin sheet nailed over the brick, small arched windows with four panes, iron tie plates.",
 "fac10": F + "Style: dwellings made of stacked shipping containers, corrugated steel, each window bay a different faded paint colour (rust orange, mustard yellow, dirty turquoise, brick red), wide cut-out windows with welded frames, locking bars.",
 "fac11": F + "Style: floating shanty wall built from salvaged boat hull plates, varnished planks, blue tarpaulin patches and bamboo poles, big round porthole-like windows in riveted rings, ropes and tyres.",
 "fac12": F + "Style: monumental state archive, pale limestone, tall fluted pilasters between bays, one very narrow very tall window per bay deeply set, blank carved bas-relief panels, sober and severe.",
 "fac13": F + "Style: state archive book-stack building, polished black-green marble slabs with bronze lattice grilles, one tall slender window per bay framed in bronze, bronze spandrels with engraved filing-drawer motif without letters.",
 "fac14": F + "Style: tidal power station, riveted heavy steel plates painted worn ochre and grey, thick vertical pipes with flanges between bays, small square wire-glass windows of two panes, faded yellow hazard stripes, oil leaks.",
 "fac15": F + "Style: colossal dam concrete with formwork marks, heavy buttresses between bays, wide low slot windows, long white salt and rust stains, steel ladders and cable trays.",
 "fac16": F + "Style: elite sanctuary tower, glossy white porcelain panels with softly rounded edges, slim polished gold trims, tall elegant arched windows, immaculate.",
 "fac17": F + "Style: elite luxury tower, pearl-white vertical fins edged with brushed gold, tall full-height glass panes, cream stone spandrels with fan-shaped art deco relief.",
 "shop4": S + "Old harbour fishmonger and tavern: tarred timber front, two wide small-paned windows, a stable door with one glass pane, hanging hooks, crates painted flat, stone plinth.",
 "shop5": S + "Shipping container converted to a floating market stall: corrugated painted steel in rust orange and turquoise, one very wide window hatch, one round porthole, plank door, tyres as fenders.",
 "shop6": S + "Entrance of a monumental state archive: pale limestone columns, tall bronze double door with two narrow glass panes, two tall narrow windows on each side, granite steps drawn flat.",
 "shop7": S + "Power plant ground floor: huge riveted steel sliding door with faded yellow hazard stripes, thick pipes with valves and gauges, two small wire-glass windows, concrete plinth.",
 "shop8": S + "Luxury lobby: white porcelain wall with gold art deco trims, wide arched revolving door of glass, two large arched windows, polished black plinth.",
 "roof4": G + "old fishing town roof covering, overlapping dark blue-grey slate tiles in strict horizontal rows, some replaced by rusty tin and red clay tiles, a little moss.",
 "roof5": G + "patchwork shanty roof seen from above: corrugated sheets in faded orange, turquoise and mustard, stretched blue and ochre tarpaulins, planks, ropes, tyres laid flat.",
 "roof6": G + "monumental copper roof with verdigris patina, turquoise-green standing seam sheets in strict parallel bands, darker brown copper streaks.",
 "roof7": G + "power plant roof: heavy grey steel plates with rows of rivets, wide ventilation gratings, flat pipes, worn yellow hazard marking lines, oil stains.",
 "roof8": G + "luxury roof terrace: large cream white marble slabs, thin brass inlay lines forming art deco fan motifs, a few dark green square flat planting beds.",
 "zsol0": G + "old harbour quay paving, irregular rounded dark granite cobblestones, wet moss and sand in the joints, a few fish scales and rope fibres.",
 "zsol1": G + "pontoon deck, long weathered grey-brown wooden planks laid in one direction, nail heads, dark gaps between planks, some replaced lighter planks, algae stains.",
 "zsol2": G + "ceremonial forecourt of a state archive, large pale grey granite slabs in a strict rectangular bond, fine dark joints, slender bronze inlay strips, light wear.",
 "zsol3": G + "industrial power station floor, steel diamond tread plate panels alternating with stained concrete panels, bolts, worn yellow paint lines, oil stains.",
 "zsol4": G + "luxury promenade floor, polished black and cream terrazzo with large art deco fan pattern outlined by thin brass inlays, immaculate.",
 "zvoie0": G + "worn dark asphalt street with patches where old cobblestones show through, tar repairs, cracks, no painted lines.",
 "zvoie1": G + "floating roadway made of dark riveted anti-slip steel deck plates, rust at the seams, no painted lines.",
 "zvoie2": G + "avenue paved with small dark basalt setts in tidy concentric arcs, clean, no painted lines.",
 "zvoie3": G + "heavy industrial concrete roadway, large cracked slabs with tar-filled joints, tyre marks, rust and oil stains, no painted lines.",
 "zvoie4": G + "smooth flawless near-black stone-mastic asphalt with very fine light sparkling grains, no painted lines, no cracks.",
 "zsgn0": N + "Harbour town, amber, red and warm white tubes: fish, lantern, beer mug, anchor, lobster, crescent moon over waves, knot of rope, steaming teapot.",
 "zsgn1": N + "Floating market, orange, turquoise and yellow tubes: crab, paper boat, chilli pepper, diving helmet, pineapple, propeller, parrot, bowl with chopsticks.",
 "zsgn2": N + "State archive district, cold white, pale blue and gold tubes: open book, closed eye, key, hourglass, owl, quill pen, balance scales, fingerprint.",
 "zsgn3": N + "Power station district, sodium orange, red and yellow tubes: lightning bolt, gear wheel, turbine rotor, flame, wrench, wave, light bulb, warning triangle without symbol.",
 "zsgn4": N + "Elite island, refined thin white and gold tubes: lighthouse, sunburst fan, champagne glass, swan, orchid, diamond, peacock feather, violin.",
 "zbriq": G.replace("strictly vertical top-down orthographic view", "strictly flat front elevation") + "old kiln brickwork wall, dark red and burnt orange bricks in strict horizontal courses, sooty mortar, a few glazed blackened bricks.",
 "zplaq": G.replace("strictly vertical top-down orthographic view", "strictly flat front elevation") + "heavy industrial steel cladding, worn medium grey painted plates with rivet rows at the seams, scratches and light rust runs.",
 "ztole": G.replace("strictly vertical top-down orthographic view", "strictly flat front elevation") + "side of a shipping container, deep vertical corrugated trapezoid ribs in strict regular rhythm, plain pale grey paint with dents, scratches and rust along the ribs.",
 "zhaie": G + "dense clipped boxwood hedge foliage, tiny dark green leaves with a few pale highlights and tiny white flowers.",
 "zporc": G + "glossy off-white glazed porcelain cladding, large rounded panels with thin polished gold seams, hairline craquelure.",
})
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
with ThreadPoolExecutor(8) as ex:
    for x in ex.map(run, only): print(x, flush=True)
