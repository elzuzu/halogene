#!/bin/bash
# guns.sh MATIERES BRUT noms... : modèles, cuissons et aperçus, trois à la fois.
G=$1; B=$2; shift 2; H=$(dirname "$0"); X=/d/tools/blender/blender.exe
printf '%s\n' "$@" | xargs -P 3 -I{} timeout 170 $X -b --python-exit-code 1 -P "$H/guns.py" -- "$G" {} "$B" ${SIZE:-1024} 2>&1 | grep -E "triangles|Error|line [0-9]+, in|processeur"
mkdir -p "$B/look"; timeout 110 $X -b --python-exit-code 1 -P "$H/guns_look.py" -- "$B" "$B/look" "$@" 2>&1 | grep -E "Error|line [0-9]+, in"
python - "$B" "$@" <<'P'
from PIL import Image; import sys
B,*N=sys.argv[1:]; W=Image.new("RGB",(1800,len(N)*420))
for i,n in enumerate(N): [W.paste(Image.open(f"{B}/look/{n}_{k}.png").convert("RGB").resize((900,420)),(k*900,i*420)) for k in (0,1)]
W.save(f"{B}/look.jpg",quality=90)
P
