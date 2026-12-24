#!/bin/bash
# icons.sh BRUT planche.png : icônes de l'interface tirées des modèles cuits (grille 4 x 3, cases de 256).
B=$1; O=$2; H=$(dirname "$0"); X=/d/tools/blender/blender.exe; mkdir -p "$B/ico"
N="fanal mascaret vingtdeux cormoran aiguille crecelle chalumeau foudre verrier meridien veilleuse petard"
printf '%s\n' $N | xargs -P 3 -n 4 timeout 110 $X -b --python-exit-code 1 -P "$H/guns_look.py" -- "$B" "$B/ico" icones 2>&1 | grep -E "Error|line [0-9]+, in"
python - "$B" "$O" $N <<'P'
import sys
from PIL import Image, ImageFilter, ImageEnhance
B, O, *N = sys.argv[1:]; W = Image.new("RGBA", (1024, 768))
for i, n in enumerate(N):
    q = Image.open(f"{B}/ico/{n}_0.png").convert("RGBA"); a = q.getchannel("A"); c = ImageEnhance.Color(ImageEnhance.Brightness(q.convert("RGB")).enhance(1.35)).enhance(1.15); q = c.convert("RGBA"); q.putalpha(a)
    e = Image.new("RGBA", q.size, (190, 205, 220, 0)); e.putalpha(a.filter(ImageFilter.MaxFilter(7)).point(lambda v: int(v * .7))); W.paste(Image.alpha_composite(e, q).resize((256, 256), Image.LANCZOS), (i % 4 * 256, i // 4 * 256))
W.save(O)
P
