# HALOGÈNE

Tactique temps réel en 3D isométrique (Godot 4.7). Jeu original : univers, personnages, cartes, images, sons et musique créés pour ce projet.

Lancer : `build/Halogene.exe`, ou ouvrir `project.godot` avec Godot 4.7.

| Commande | Effet |
|---|---|
| Clic gauche / cadre | Sélectionner |
| Clic droit | Aller, attaquer, ranimer, copier, libérer, relever |
| 1 à 4, Tab | Un passeur, toute l'équipe |
| Espace | Pause tactique (les ordres restent possibles) |
| R | Capacité, puis clic gauche pour viser |
| E / G / F / X | Surtension / soin / discrétion / stop |
| T | Tempo : sang-froid, mesure, fureur |
| H / N | Appel (rallier) / Emprise (contrôler) |
| B | Gadget |
| J / K | Barricade / diversion par les ralliés |
| U | Tir ciblé : immeuble, véhicule ou sol (lance-verre, charge creuse) |
| Y / I | Arme suivante / inventaire |
| Clic droit sur un véhicule | Monter, puis clic droit pour rouler ou voler ; O pour descendre |
| Clic droit sur un véhicule ennemi paralysé | Le détourner (Court-circuit de Vingt-Deux) |
| Clic droit sur une navette | Embarquer, puis clic droit sur l'eau ou un quai |
| ZQSD, flèches, bords | Caméra |
| C, V, clic molette | Pivoter |
| Minicarte | Clic gauche : y déplacer la caméra ; clic droit : y envoyer l'équipe |

## Mort définitive

- Une personne à terre depuis 45 s meurt pour de bon, tout de suite sauvegardé. Même sort pour qui est à terre quand la mission échoue ou qu'on la quitte. À terre au moment de la victoire : simple blessure.
- Ses greffes sont perdues, son équipement baisse d'un niveau, ses armes restent au sol.
- Onglet **Équipe** : confier un poste vacant à une recrue (250 lumens, gratuit si l'équipe est vide). Quatre recrues au départ, une de plus par victoire, douze en tout (`RECRUITS` dans `scripts/campaign.gd`). Plus personne : fin de la campagne.
- Dans les textes, `{fanal}`, `{mascaret}`, `{vingtdeux}`, `{cormoran}` deviennent le nom de qui tient le poste.

## Butin, niveaux et ennemis variés
- **Raretés** : réglementaire, modifiée (1 propriété), rare (2), légendaire (pièce unique : un pouvoir fixe et 2 propriétés). Une colonne de lumière signale les bonnes pièces au sol. Tables `PROPS`, `UNIQ`, `rare()` dans `scripts/arms.gd`.
- **Format** : une arme est une chaîne, `crecelle` ou `crecelle|2|dmg:18,fire:7`. Sac, râtelier, paquetages et sauvegarde gardent cette chaîne ; `Arms.of()` donne les valeurs finales.
- **Où en trouver** : chute des ennemis (toujours une pièce modifiée au moins sur une élite), coffres, colporteur de l'Armurerie (3 pièces, renouvelées après chaque victoire). L'atelier du râtelier refond ou démonte contre des fragments.
- **Ennemis** : table `FOE` (arme, poids, première mission). **Élites** : table `ELITE`, absentes de la première mission.
- **Personnages** : Adresse, Vigueur, Réflexes, Volonté (5 = neutre), tirés au sort à chaque campagne et pour chaque recrue. Un point par niveau, dix niveaux au plus, un talent sur trois au hasard aux niveaux 3, 6 et 9. Expérience versée à la victoire. `ATTR`, `TALENTS`, `bonus()` dans `scripts/campaign.gd`.
- **Anciennes sauvegardes** : chaque sortie déjà faite vaut un niveau à répartir.
- `tools/test_rpg.gd` vérifie tout cela (avec `APPDATA` vers un dossier temporaire). Pilote automatique : `--lv=N` fixe le niveau de l'équipe.

## Immeubles

- `tools/gen_facades.py DOSSIER_TEMPORAIRE` : images sources par Codex CLI (8 façades, 4 rez-de-chaussée, 4 toits, 8 pièces, machinerie, panorama) dans `tools/facades_src/`. Pour refaire une image : la supprimer et relancer. Les vitres y sont peintes en vert pur.
- `tools/bake_facades.py` : en tire couleur + masque de vitre, relief, rugosité et occlusion dans `assets/img/arch/`.
- `shaders/facade.gdshader` : vitres en retrait, pièces en perspective, pluie. Trame : 8 m x 3 étages de 2,9 m, rez-de-chaussée de 3,6 m.
- `tools/look.gd` : captures fixes et temps GPU (`-s tools/look.gd -- --size=3440x1440 --out=DOSSIER --tag=nom --mission=4`).

## Ajouter du contenu

- **Mission** : une entrée dans `MISSIONS` (`scripts/game.gd`). Étapes possibles (`steps`) : `relays`, `terminals`, `rescue`, `center`, `hold`, `rally`, `turn`, `vaults`, `sabotage`, `purge`, `raze` (antennes), `convoy` (fourgons), `boss`, `extract`.
- **Cartes** : `scripts/maps.gd`, 32 x 32 lettres (256 m de côté), à retoucher à la main. `tools/gen_maps.py` les redessine toutes et écrase les retouches.
- **Lettres** (8 m chacune) : `~` eau, `=` pont, `#` bâtiment, `.` rue, `o` place, `c` conteneurs, `S` départ, `X` sortie, `R` relais, `T` console, `P` captive, `V` coffre, `K` four, `N` navette, `I` ingénieur, `G` Veilleurs, `H` Cuirassé, `D` drones, `B` Sentinelle, `L` phare, `A` antenne à abattre, `C` berline, `U` fourgon, `F` glisseur, `Y` Rhino ennemi, `W` fourgon de convoi. `issue` : arme prêtée à toute l'équipe pour la mission.
- **Armes** : `scripts/arms.gd`. **Véhicules** : `KINDS` dans `scripts/ride.gd`, modèle dans `tools/people/mach.py`.
- **Dilemmes, projets, greffes, fins** : `scripts/campaign.gd`. Les clés de `EVENTS` sont les indices de mission : à décaler si une mission est insérée.

## Fichiers

- `scripts/powers.gd` : foule, Emprise, gadgets, navettes. `scripts/campaign.gd` : réseau, laboratoire, histoire.
- `scripts/` : code. `game.gd` contient toutes les données (missions, cartes, équilibrage).
- `tools/gen_images.py <dossier temporaire>` : images par Codex CLI (saute celles déjà présentes).
- `tools/gen_sprites.py` et `tools/slice_sprites.py` : anciennes planches plates, plus utilisées par le jeu. Elles sont dans `archive_v6/spr/`, leur code dans `archive_v7/`.
- `tools/gen_audio.py` : synthèse des sons et de la musique.
- `tools/test_controls.gd` : tests, `godot --headless --path . -s tools/test_controls.gd`.
- Pilote automatique : `godot --path . -- --bot=3 --ups=1 --speed=5`.
- `tools/people/icons.sh BRUT planche.png` : icônes d'armes, tirées des modèles 3D. `tools/gen_audio2.py` : sons ajoutés.
- `tools/test_arsenal.gd` : armes, immeubles, véhicules. `tools/stage.gd` : captures. `tools/check.gd` : compilation.
- `tools/test_crew.gd` : mort définitive et relève (même `APPDATA` temporaire).
- Sans fenêtre ni son : ajouter `--headless --audio-driver Dummy` avant `--path`.
- `tools/test_systems.gd` : systèmes. `tools/test_campaign.gd` : campagne entière (avec `APPDATA` vers un dossier temporaire).

## Rues et circulation

- Une case de rue est une **chaussée** si elle fait partie d'une ligne droite d'au moins quatre cases (`_network` dans `scripts/city.gd`). Les cours, places et impasses n'en font pas partie : elles sont dallées, sans marquage.
- Les véhicules au sol, civils, ennemis ou conduits par l'équipe, roulent à droite et seulement sur les chaussées et les ponts routiers. Si la destination est ailleurs, ils s'arrêtent au bord le plus proche.
- La circulation civile (`_traffic` dans `scripts/ride.gd`) laisse passer les piétons, entre une par une dans les carrefours et fait demi-tour devant un véhicule arrêté.
- `tools/test_roads.gd` vérifie tout cela sur les 12 cartes : `-- --only=1,2` pour choisir, `--foule=1` pour ajouter les habitants, `--fourgons=1` pour faire patrouiller les engins ennemis, `--graine=N` pour un autre tirage. Une voiture bloquée quatre secondes derrière un engin change de rue et évite cette case pendant vingt secondes.
- Mobilier en 3D : `scripts/prop.gd` et `assets/prop/` (caisse, pile, baril, lampadaire, relais, console, barque), même chaîne de fabrication que les machines.

## Effets

`scripts/fx.gd` et `shaders/fx_*.gdshader` : départs de coup, traceurs, éclairs, rayons, flammes, impacts, obus, explosions, brûlures au sol. Aucune image animée : tout est calculé, à partir d'un seul bruit (`tools/gen_fx.py`).

- Feu et fumée : volutes rongées par le bruit, colorées par une rampe de chaleur, fondues contre le décor.
- Régler un effet : `godot --path . -s tools/parade.gd -- --out=DOSSIER --part=vfx` fige le temps à plusieurs instants de chaque tir.
- Techniques étudiées, code réécrit pour le jeu : PYROLUX Lite et godot-4-free-vfx de gennai (MIT), 3D Lightning de Loop_Box (CC0), 3D Explosion de memo1918 (MIT), Stylized Fire de GDQuest (MIT).

## Personnages et machines en 3D

Tout ce qui bouge est un modèle 3D animé en temps réel, avec des textures peintes par Codex CLI et un ombrage à plans nets.

- `scripts/puppet.gd` : personnages. Foulée calée sur la vitesse au sol, bassin tourné vers la marche pendant que le buste vise, 12 à 13 animations par personnage.
- `scripts/machine.gd` : drone, Sentinelle, véhicules. Mouvements calculés (roues, suspension, tourelles, rotors, ailes, pattes posées une à une).
- `scripts/guns.gd` : les douze armes (`assets/arm/`), leur posture de tir (épaulé, à la hanche, au poing, sur l'épaule) et l'aspect de leur tir. Les dégâts et portées sont dans `scripts/arms.gd`.
- **Rendu des armes** : `tools/people/guns.py` modélise les douze armes dans Blender (4 000 à 8 000 triangles, une matière par pièce) puis cuit couleur, lueur, relief, occlusion, rugosité et métal. Les onze matières (`tools/people/src/mat/`) sont peintes par Codex avec `stuff.py`. En jeu, `shaders/arm.gdshader` ajoute reflets de néons, énergie qui coule et canon qui rougit ; `Guns.M` règle `red` (chauffe) et `rotor` (canons tournants).
- Refaire une arme : `bash guns.sh src/mat BRUT nom`, `python guns_pack.py BRUT ../../assets/arm nom`, puis `icons.sh` et l'import Godot. Anciennes armes : `archive_v8/`.
- `tools/people/coat.py` : ancienne peinture par programme de quatre armes, plus utilisée.
- `shaders/puppet.gdshader` (lumière), `shaders/ink.gdshader` (contour), `shaders/crush.gdshaderinc` (épaves).

Refaire un personnage, `D` étant une copie de `tools/people/src/` et `BLENDER_USER_RESOURCES` un profil Blender avec l'extension MPFB et ses ressources CC0 :

1. `tools/people/shape.py` : la forme (corps, manteau, accessoires, squelette).
2. `bash tools/people/guides.sh D nom` : vues grises et UV.
3. `python tools/people/paint.py D nom` : peinture par Codex (supprimer `nom_*_p.png` pour repeindre).
4. `python tools/people/project.py D nom assets/ppl/nom.png` : peinture reportée sur le modèle.
5. `blender -b D/nom.blend -P tools/people/move.py -- D nom assets/ppl/nom.glb` : animations et export.

Pour une machine : `tools/people/mach.py` (forme), `bash tools/people/machs.sh D assets/mach nom`, puis étapes 3 et 4 vers `assets/mach/`.
Captures : `-s tools/parade.gd -- --out=DOSSIER --part=revue|course|tir|rues|machines|epaves|boss` (`boss` avec `--mission=12`).

## Nuit blanche, braises et cartes

Éléments repris du genre « survivors-like », adaptés à l'univers. Code propre au jeu.

- **Nuit blanche** (écran titre ou onglet de la cachette) : dix minutes à tenir contre des centaines de Phalènes, insectes mécaniques attirés par les lanternes. ZQSD ou flèches déplacent toute l'équipe, les armes tirent seules. Trois lieux, dont deux s'ouvrent avec la campagne. Un blessé se relève si un autre reste près de lui ; personne n'y meurt pour de bon. Lumens, fragments, expérience et armes trouvées reviennent en campagne.
- **Braises** : chaque ennemi abattu en laisse. Elles remplissent la jauge du haut ; à chaque niveau, une carte à choisir parmi trois (1, 2, 3 ou souris ; R pour relancer). Les cartes valent pour la mission ou la nuit en cours.
- **Huit armes automatiques et huit atouts**, cinq de chaque au plus, cinq niveaux. Une arme au maximum et son atout : elle évolue (carte dorée ou coffre).
- **Coffres** portés par les Sphinx (nuit) et par certains Veilleurs d'élite (campagne) : 1, 3 ou 5 améliorations.
- **Série** : les braises valent jusqu'à +50 % tant qu'on enchaîne ; chaque morsure l'entame.
- **Relais** pendant la nuit : rester à côté le ranime, il frappe l'essaim 55 s puis s'épuise.
- **En campagne** : dose légère. Ranimer un relais attire un vol dès la deuxième mission. En discrétion, les armes automatiques dorment. Se coupe dans Options.
- **Records et défis** : onglet Nuit blanche, sauvegardés avec la campagne.

Fichiers : `scripts/swarm.gd` (essaim en tableaux et MultiMesh, champ de marche partagé), `scripts/surge.gd` (braises, cartes, armes, vagues), `scripts/deal.gd` (écran de cartes et de coffre), `shaders/moth*.gdshader`, `ember`, `lamp_beam`. Modèles : `tools/people/moth.py` et `moth_tex.py` (Blender, matières peintes par Codex CLI via `images.py`), vignettes `cartes.py`, sons `tools/gen_audio3.py`.
Essais : `tools/test_horde.gd`, captures `tools/veillee.gd`, pilote automatique `-- --bot=1 --night=1..3 --ups=0..3 --lv=1..10 --speed=10`. Réglage des vagues : `_night` et `_event` dans `surge.gd`.

## La campagne complète (version 1.0)

- **Récit** : prologue, dialogue avant chaque départ, scène à chaque retour, cinq dilemmes, une révélation au troisième acte, un dernier choix au sommet du Phare, trois fins avec épilogue selon l'espoir des îles et les absents, générique. Les scènes vues se rejouent dans « Souvenirs ». Clic ou Espace : suite ; Échap : passer.
- **En mission** : survol d'ouverture (une touche l'écourte), répliques des personnages et rebondissements, ambiance propre à chaque mission (brume, orage, neige, cendres), lever du jour après la Sentinelle.
- **Première mission guidée** : six consignes, validées en les faisant.
- **Lanternes** : trois défis par mission, 36 en tout, avec des paliers à 9, 18, 27 et 36.
- **Nouvelle boucle** : après la fin, la campagne repart avec la même équipe et des ennemis plus durs.
- **Options** : volumes séparés (général, musique, effets), tremblements de caméra.

Fichiers : `scripts/saga.gd` (tous les textes, rebondissements, défis, ambiances), `scripts/cine.gd` (lecteur de scènes), `scripts/pilot.gd` (pilote de campagne), `tools/gen_audio4.py` (thèmes boss, nuit, récit, aube), `tools/people/scenes_img.py` (illustrations).
Essais : `tools/test_saga.gd` ; campagne entière du titre au générique : `Halogene.exe -- --saga=libre --speed=9` (ou `emprise`, `braise` pour les autres fins ; `--dur` pour la difficulté Nuit noire), à lancer avec un dossier APPDATA vide, car elle écrit une vraie sauvegarde.
Son : `tools/ecoute.gd` enregistre le mélange réel dans un fichier, sans rien jouer.

## L'identité des quartiers
Chaque île a son architecture (toits, façades, sols, chaussée, enseignes, ce qui remplit les cours et ce qui pend au-dessus des rues) et chaque carte a en plus **son ouvrage**, dressé près des relais et des objectifs, qui sert de point de repère.

| Île | Architecture | Cartes et ouvrages |
|---|---|---|
| Les Brumes | pignons d'ardoise, brique et bois, pavés, lampions | 1 halle vitrée · 3 clocher aux voix · 7 silo à voitures |
| Les Pontons | conteneurs empilés sur pontons de bois, bâches, fanions | 2 portique de grue · 5 réservoir de lumière |
| Les Archives | pierre et cuivre vert-de-gris, stèles, bannières | 4 rotonde · 8 mirador · 10 pylône de silence |
| La Marémotrice | toits en dents de scie, cheminées, tuyaux | 6 turbine · 9 four-bouteille · 11 vanne d'écluse |
| Le Phare | porcelaine et or, haies, mosaïque en éventail | 12 pavillon à la couronne |

- `scripts/zones.gd` : les réglages. `ISLES` pour l'île, `MAPS` pour ce que la carte change (façades, teintes, néons, hauteur, ouvrage). Tout se règle là, sans toucher au plan.
- `scripts/bati.gd` : le dessin des toits, des douze ouvrages, des cours et des liens de rue. Aucun ne modifie la grille : chemins, abris et portées sont ceux des plans.
- `shaders/matiere.gdshader` (toits et ouvrages) et `shaders/lien.gdshader` (guirlandes, bannières).
- Images : mêmes outils que plus haut (`fac8`–`fac17`, `shop4`–`8`, `roof4`–`8`, `zsol*`, `zvoie*`, `zsgn*`, matières `z…`).
- Marche et boucles d'animation : `tools/test_marche.gd`.
- Essais : `tools/test_quartiers.gd` ; captures : `-s tools/quartiers.gd -- --out=DOSSIER --missions=1,2`.
- `project.godot` : `buffer_size=262144` est nécessaire. En dessous, le moteur n'a plus de place pour les réglages par objet et des immeubles perdent leur éclairage.
