"""Illustrations d'histoire peintes par Codex CLI : python scenes_img.py DOSSIER [noms]."""
import sys, images as I
FANAL="Fanal, a dark skinned woman with short grey curly hair, long black coat with amber seams, a glowing amber cybernetic forearm, holding a brass lantern"
MASC="Mascaret, a huge bearded man with a cloth headband and a steel mechanical arm, long black coat"
VD="Vingt-Deux, a young woman with messy crimson hair and goggles on her head, short black jacket coat"
CORM="Cormoran, a tall old man with a very long white braid, one glowing cyan eye, a cloak of black feathers and a long rifle on his back"
MAR="Marraine, an elderly black woman with grey curly hair, a green lit radio headset and a thick wool shawl"
SAUV="Aurele Sauvange, a severe woman with swept back white hair, a white pleated porcelain-like gown with a huge circular white collar like a halo"
ILSE="Ilse Varga, a thin fifty year old engineer woman with round glasses, short dark hair with a white streak, worn grey work coat"
ST=" Style: painterly graphic novel key art for a premium 2026 dark cyberpunk action game, crisp ink-like shapes, rich brushwork, rain, wet reflections, drowned art deco island city, cold blue violet night with one strong warm amber accent and small magenta neon, cinematic lighting, strong depth. No text, no letters, no logo, no signature, no frame. Output landscape 1536x1024."
P="Wide cinematic illustration: "
K={
"p1":"a drowned island city at night in the rain, five islands of tall black art deco towers linked by bridges, all windows dark except a gigantic white lighthouse in the centre whose cold beam sweeps the roofs",
"p2":"inside a cramped poor apartment, a family wrapped in blankets watches a coin operated electric meter on the wall as its last amber light dies, cold white searchlight passing behind the shutters",
"p3":f"a secret radio workshop under a bridge, {MAR}, sits among old tube radios lit in green, facing four people seen from behind in long black coats",
"p4":f"four heroes walking toward us down a flooded street at night: {FANAL}; {MASC}; {VD}; {CORM}",
"s3":f"a night square between dark buildings, {FANAL}, raises the lantern and speaks to a growing crowd of ordinary people in raincoats, faces lit in amber, shutters opening above",
"s5":"a heavy circular bank vault door open on a dock warehouse, inside hang hundreds of glass bottles filled with captured golden daylight, long light rays, silhouettes in black coats at the entrance",
"s7":"a chase on an elevated rain soaked highway at night, three armoured black trucks with white searchlights, a black sedan with amber headlights drawing level, sparks, sea below",
"s8":"a courtyard of stone barracks, rows of faceless guards in white helmets, one of them in front has taken off the helmet, revealing a frightened young man, lit by a warm lantern held in the foreground",
"s9":"a vast glass foundry, four monumental furnaces pouring molten black glass into giant lighthouse lenses, glowing orange pits, canals, small silhouettes in long coats on a walkway",
"s10":"three huge black antenna towers on a ridge of buildings, one of them collapsing in a cloud of dust and sparks, a hovering glider silhouette in the foreground, magenta radio waves in the rain",
"s11":f"a stormy sea wall at night, {MASC}, stands behind a barricade with townspeople holding lanterns, facing a line of hulking diving-suit-like enforcers in blackened riveted steel armour, their heads are smooth featureless ivory porcelain domes with a single round searchlight lamp in the centre, original design, not resembling any film franchise, heavy rain",
"ilse":f"{ILSE}, in a small boat at night with the dark city behind, holding a small engraved metal key that glows faintly violet, looking at the viewer with regret",
"lustre":f"the summit room of a white lighthouse, enormous rotating lens, {SAUV}, stands with her back to a huge round window over the dark city",
"f_voix":"dawn over a drowned art deco island city, thousands of windows lit in warm amber, people on every balcony and bridge raising lanterns, the great lighthouse dark and silent, sky turning rose gold, hopeful",
"f_emprise":f"a perfectly silent bright city square at dawn, a large crowd of people standing in perfect rows with calm empty faces and a small violet light on each temple, above them on a balcony a lone figure in a long black coat holding a violet glowing key, unsettling",
"f_braise":f"grey dawn on a dock, most of the city still dark with a few scattered amber windows, {FANAL}, hangs the lantern on a mooring post, lonely but tender",
"anselme":"PORTRAIT",
}
for k,v in K.items(): I.K[k]=P+v+"."+ST
I.K["ilse_p"]=f"Square bust portrait of {ILSE}, three quarter view, calm guilty eyes, drowned cyberpunk harbour at night behind, rain. Style: painterly graphic novel portrait for a premium 2026 dark cyberpunk game, teal and violet night with amber rim light. No text. Output a square 1024x1024 image."
I.K["anselme_p"]="Square bust portrait of Anselme, a tired young soldier of 25 with short brown hair and a small scar on the chin, white armour collar, holding a white faceless helmet under his arm, drowned cyberpunk harbour at night behind, rain. Style: painterly graphic novel portrait for a premium 2026 dark cyberpunk game, teal and violet night with amber rim light. No text. Output a square 1024x1024 image."
K.pop("anselme")
if __name__=="__main__": I.go(sys.argv[2:] or [*K,"ilse_p","anselme_p"])
