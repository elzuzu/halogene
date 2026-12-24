#!/bin/bash
# machs.sh DOSSIER SORTIE noms... : modèles et guides des machines, trois à la fois.
D=$1; O=$2; shift 2; H=$(dirname "$0")
printf '%s\n' "$@" | xargs -P 3 -I{} timeout 100 /d/tools/blender/blender.exe -b --python-exit-code 1 -P "$H/mach.py" -- "$D" {} "$O/{}.glb" 2>&1 | grep -E "triangles|Error|line "
python - "$D" "$@" <<'P'
from PIL import Image; import sys
D,*N=sys.argv[1:]
for n in N:
    for a in ('fb','lr'):
        w=Image.new('RGB',(1536,1024)); [w.paste(Image.open(f'{D}/{n}_{v}.png').convert('RGB'),(j*768,0)) for j,v in enumerate(a)]; w.save(f'{D}/{n}_{a}.png')
P
