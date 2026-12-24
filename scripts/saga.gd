class_name Saga
## Récit de la campagne : scènes, dialogues, rebondissements, défis et générique.
## Une réplique : [image ("" : on garde la précédente), qui ("" : narration), texte].

const CAST := {"marraine": ["Marraine", "npc_dispatch"], "sauvange": ["Aurèle Sauvange", "npc_director"], "ilse": ["Ilse Varga", "npc_ilse"], "anselme": ["Anselme", "npc_anselme"]}

const PROLOGUE := [
	["p1", "", "Port-Sélène, 2091. La mer a pris les rues basses. Il reste cinq îles, et un seul phare."],
	["", "", "Le Phare appartient au Ténor. Les rues aussi, et les prises, et les ampoules. Ici, la lumière se loue à la minute."],
	["p2", "", "Quand le compteur tombe à zéro, on se serre sous les couvertures et on attend le jour. L'hiver, il vient tard."],
	["", "", "Ceux qui ne paient plus reçoivent une puce derrière l'oreille. Ils travaillent, et ne se rappellent pas de quoi."],
	["p3", "marraine", "Vous quatre, écoutez-moi bien. Sous la ville dort l'ancien réseau, celui d'avant le Ténor. Il n'appartient à personne."],
	["", "marraine", "On m'appelle Marraine. J'ai une radio, une vieille carte et pas mal de choses à me faire pardonner."],
	["p4", "", "On les appelle les passeurs. Un manteau noir, une lanterne, et une ville entière à rallumer."],
]

## Avant le départ, une fois par mission.
const BEFORE := {
	0: [["m1", "marraine", "Trois relais sur le Quai des Brumes. Trois. Si vous les ranimez, les gens sauront que c'est possible."],
		["", "vingtdeux", "Et s'ils nous dénoncent ?"],
		["", "marraine", "Alors ils auront froid et honte. D'ordinaire, on finit par choisir l'un des deux."]],
	1: [["m2", "marraine", "Ilse Varga. L'ingénieure qui a dessiné le Phare, puis refusé d'appuyer sur le bouton."],
		["", "cormoran", "Le Ténor ne garde en vie que ce qui peut encore servir."],
		["", "marraine", "Justement. Allez la chercher avant qu'elle ne serve."]],
	2: [["s3", "ilse", "Vous rallumez des lampes. C'est bien. Mais une lampe n'a jamais ouvert une porte."],
		["", "fanal", "Alors on va parler à ceux qui sont derrière."],
		["", "ilse", "Doucement. Beaucoup n'ont pas décidé une phrase par eux-mêmes depuis des années."]],
	3: [["m3", "vingtdeux", "Le Grand Livre. Toutes les dettes de la ville, gravées dans du verre. Même celle de ma mère."],
		["", "mascaret", "Le verre, ça se casse."],
		["", "vingtdeux", "Non. On le copie. Je veux que tout le monde puisse lire."]],
	4: [["m2", "ilse", "Le Ténor met du soleil en bouteille. De vrais jours, captés en mer et rangés dans des coffres."],
		["", "mascaret", "Il y a des gamins sur le Bassin qui n'ont jamais vu midi."],
		["", "marraine", "Deux coffres. Vous savez quoi faire."]],
	5: [["m4", "ilse", "La marémotrice peut porter les cinq îles. Il lui faut deux minutes pour s'élancer. Personne ne les lui a jamais laissées."],
		["", "fanal", "Deux minutes, contre tout ce qu'ils ont."],
		["", "marraine", "Prenez de quoi vous abriter. Et gardez-vous un peu de souffle pour la fin."]],
	6: [["s7", "marraine", "Trois fourgons tournent sur la rocade depuis minuit. Escorte blindée, itinéraire changé deux fois."],
		["", "vingtdeux", "Ils transportent quoi, pour avoir si peur ?"],
		["", "marraine", "Des lentilles. Pour le Phare. Rapportez-m'en un morceau."]],
	7: [["s8", "cormoran", "J'ai porté ce casque. Six ans. On n'entend plus que la voix du Ténor, et on trouve ça reposant.", "cormoran"],
		["", "fanal", "Comment en es-tu sorti ?", "cormoran"],
		["", "cormoran", "Quelqu'un m'a appelé par mon nom. Il faudra faire pareil.", "cormoran"],
		["", "marraine", "Des gens endettés, avec un casque dessus. Quatre suffiront pour faire douter les autres."]],
	8: [["s9", "ilse", "Du verre noir. Voilà ce qu'ils coulent ici, et mes plans ne disaient rien de tel."],
		["", "vingtdeux", "Il fait quoi, ton verre noir ?"],
		["", "ilse", "Il boit la lumière. Le Phare n'éclairera pas la ville : il va l'avaler."]],
	9: [["s10", "anselme", "Trois antennes, sur les crêtes. C'est par là qu'elle nous parle. Coupez-les, et tous les casques deviendront sourds."],
		["", "fanal", "Et les gens en dessous ?"],
		["", "anselme", "Dans les tours, personne. Dans les immeubles autour, des familles. Visez bien."]],
	10: [["s11", "marraine", "Elle envoie ses Cuirassés sur la centrale. L'ordre est d'éteindre, pas d'arrêter."],
		["", "mascaret", "Alors on ne recule pas."],
		["", "marraine", "J'ai déjà vu cette nuit-là une fois. Cette fois, je reste à la radio jusqu'au bout."]],
	11: [["m5", "", "La nuit la plus longue de l'année. Au large, le Phare tourne à vide, et les îles pâlissent l'une après l'autre."],
		["", "mascaret", "Quand ce sera fini, je dors une semaine. Fenêtre ouverte, toutes lampes allumées."],
		["", "vingtdeux", "Moi, je démonte le compteur de l'immeuble. À la masse."],
		["", "cormoran", "Je regarderai le soleil se lever. Ce serait déjà beaucoup."],
		["", "fanal", "On rentre à quatre. Le reste, on verra au matin."],
		["", "marraine", "Allez, mes enfants. Toute la ville vous écoute."]],
}

## Au retour d'une victoire, une fois par mission.
const AFTER := {
	0: [["m1", "", "Au Quai des Brumes, les réverbères tiennent toute la nuit. Personne ne sait plus dormir avec autant de clarté."],
		["", "", "Un garçon s'approche de la lanterne et demande combien ça coûte."],
		["", "fanal", "Rien. Garde ta pièce."],
		["", "marraine", "Vous entendez ? C'est le bruit que font les gens quand ils ouvrent leurs volets."]],
	1: [["ilse", "ilse", "Je pensais dessiner un phare. On m'a demandé une voix : une lumière que toutes les puces entendraient en même temps."],
		["", "ilse", "J'ai dit non. Ils ont gardé les plans, et ils m'ont gardée, moi."],
		["", "vingtdeux", "Et ces bestioles qui rôdent autour des relais ?"],
		["", "ilse", "Des Phalènes. Le Ténor les a construites pour manger la lumière volée. Elles ont appris à se reproduire. Personne n'avait prévu ça."]],
	2: [["s3", "", "Ils étaient huit à suivre la lanterne. Au passage sûr, ils sont quarante."],
		["", "mascaret", "Une dame m'a demandé mon nom. Ça faisait longtemps que quelqu'un le voulait pour autre chose qu'une facture."],
		["", "marraine", "Continuez. Une ville, c'est d'abord des gens qui se parlent."]],
	3: [["m3", "vingtdeux", "Trois cylindres, onze millions de dettes. Et une première ligne, tout en haut, vieille de vingt-deux ans."],
		["", "", "« Quartier des Brumes. Coupure ordonnée. Signé : H. Marrane. »"],
		["", "vingtdeux", "Marraine ? C'est qui, Marrane ?"],
		["", "marraine", "Une autre fois. Rentrez, il est tard."]],
	4: [["s5", "", "Sur les pontons, on casse les scellés. Une heure de midi se répand entre les barques, et le Bassin tout entier se tait."],
		["", "mascaret", "Ça sent le chaud. Je ne savais pas que ça avait une odeur."],
		["lustre", "sauvange", "Ici Aurèle Sauvange. Vous avez dépensé en une heure ce qui devait passer l'hiver. Demain, ils auront froid, et ce sera votre faute."],
		["", "sauvange", "Je ne vous en veux pas. Il faut bien que quelqu'un sache compter."]],
	5: [["m4", "", "À la cent vingtième seconde, la grande roue ne ralentit plus. Quatre îles s'allument d'un coup."],
		["", "ilse", "Elle tourne. Bon sang, elle tourne, et elle ne demande rien à personne."],
		["", "sauvange", "Vous avez rallumé la ville. Regardez-la bien. Tout ce qui brille s'éteint, il suffit d'avoir l'interrupteur."]],
	6: [["s7", "", "Dans le dernier fourgon, une lentille haute comme deux hommes. Vingt-deux lanternes l'entourent, et la caisse reste noire."],
		["", "ilse", "Ce n'est pas du verre ordinaire. Approchez la lanterne. Vous voyez ? Elle baisse."],
		["", "cormoran", "Un phare qui mange la lumière. Voilà ce qu'on nous faisait garder."]],
	7: [["s8", "anselme", "Je m'appelle Anselme. J'avais oublié. Je le répète pour être sûr."],
		["", "cormoran", "Répète-le autant que tu veux, petit."],
		["", "anselme", "Elle allume le Phare au solstice. Toutes les puces, d'un coup. On nous l'a annoncé comme une fête."]],
	8: [["s9", "", "Les fours refroidissent en craquant. À la cachette, Ilse pose une vieille photographie sur la table."],
		["", "ilse", "Honorine Marrane, première ingénieure du réseau. Et sa meilleure élève, à côté : Aurèle Sauvange."],
		["p3", "marraine", "Il y a vingt-deux ans, il n'y avait du courant que pour quatre îles. Il fallait en choisir une à couper. J'ai choisi les Brumes."],
		["", "marraine", "Aurèle a appris de moi. Que l'on pouvait compter les gens. Moi, je suis partie. Elle est restée."],
		["", "fanal", "Je suis née aux Brumes.", "fanal"],
		["", "marraine", "Je sais. C'est pour ça que je vous ai appelée la première.", "fanal"]],
	9: [["s10", "", "La troisième antenne tombe, et le bourdonnement cesse. On ne l'entendait plus depuis des années. On entend maintenant son absence."],
		["", "", "Partout, des gens s'arrêtent au milieu d'un geste et se rappellent un prénom."],
		["", "anselme", "La moitié des casernes a posé le casque. L'autre moitié attend de voir qui gagne."]],
	10: [["s11", "", "Au matin, il reste quatre carcasses blanches sur la digue, et des lanternes accrochées aux canons."],
		["", "marraine", "Il y a vingt-deux ans, personne n'était venu. Regardez-les. Ils sont tous là."],
		["", "marraine", "Il ne reste plus que le Phare. Et mon élève."]],
	11: [["m5", "", "La Sentinelle s'effondre sur les marches. Dans la cabine du sommet, une femme attend, les mains à plat sur la console."],
		["lustre", "sauvange", "La lentille est prête. Un mot, et plus personne n'aura peur, ni froid, ni tort. Votre Marraine le voulait aussi, autrefois."],
		["", "marraine", "J'ai voulu beaucoup de choses. Aurèle, lâche ça. Viens t'asseoir."],
		["ilse", "ilse", "Ma clé ouvre la console. Elle peut éteindre le Phare, ou le garder. À vous."]],
}

## Le dernier choix, puis trois fins.
const CHOICE := {"img": "lustre", "title": "La clé d'Ilse", "text": "La console attend. Dehors, cinq îles retiennent leur souffle.",
	"libre": ["Éteindre le Phare", "La ville se débrouillera seule, avec ses disputes."],
	"emprise": ["Garder le Phare", "Une seule voix pour tous. La vôtre."]}

const ENDS := {
	"voix": [["m5", "", "Le Phare s'éteint. Une seconde de nuit complète."],
		["f_voix", "", "Puis une fenêtre. Puis dix. Puis chaque fenêtre, île après île, jusqu'au bout des digues."],
		["", "", "Le réseau n'a plus de propriétaire. Il a des tours de garde, des disputes et des repas partagés."],
		["", "marraine", "Je vais éteindre cette radio. Je crois que vous n'en avez plus besoin."]],
	"emprise": [["m5", "", "Le Phare change de main, pas de fréquence."],
		["f_emprise", "", "La clé parle à toute la ville, d'une voix douce : la vôtre. Plus personne n'a froid. Plus personne n'élève la voix."],
		["", "", "Le marché ouvre à huit heures. Tout le monde sourit au même moment."],
		["p3", "", "Marraine a laissé son casque sur la table, et la porte ouverte."]],
	"braise": [["m5", "", "Le Phare tombe. Pendant longtemps, rien ne vient le remplacer."],
		["f_braise", "", "Quelques fenêtres s'allument. D'autres gardent leurs volets clos : on leur a trop promis."],
		["", "", "Il faudra des années. {fanal} raccroche la lanterne au quai et la laisse allumée, au cas où."],
		["", "marraine", "On a commencé avec trois relais, vous vous souvenez ? C'est déjà beaucoup plus que trois."]],
}

## Une phrase par île selon l'espoir, dans la dernière scène.
const ISLES := [
	["Aux Brumes, on a repeint les réverbères.", "Aux Brumes, on ferme encore à clé."],
	["Sur les pontons, les enfants savent dire l'heure au soleil.", "Sur les pontons, on revend du jour au marché noir."],
	["Aux Archives, les cylindres servent de vases.", "Aux Archives, on recopie déjà un nouveau livre."],
	["À la Marémotrice, chacun prend son quart à la grande roue.", "À la Marémotrice, la roue s'arrête un soir sur deux."],
	["Au Phare, on a ouvert un belvédère. L'entrée est gratuite.", "Au Phare, personne ne veut monter."],
]
const FATES := {
	"fanal": "tient une école de lanternes au Quai des Brumes", "mascaret": "a dormi une semaine, fenêtre ouverte",
	"vingtdeux": "a démonté le compteur de l'immeuble, à la masse", "cormoran": "regarde le soleil se lever, tous les matins",
}

static func epilogue(end: String) -> Array:
	var a: Array = ENDS[end].duplicate(true)
	var img := "f_" + end
	if end != "emprise":
		var t := []
		for i in 5: t.append(ISLES[i][0 if C.hope[i] >= 45 else 1])
		a.append([img, "", " ".join(t.slice(0, 3))])
		a.append(["", "", " ".join(t.slice(3))])
		var o := []
		for k in FATES: if not C.vacant(k): o.append("%s %s." % [C.who(k).left(1).to_upper() + C.who(k).substr(1), FATES[k]])
		for i in range(0, o.size(), 2): a.append(["", "", " ".join(o.slice(i, i + 2))])
	if not C.fallen.is_empty():
		a.append(["f_braise", "", "Sur le quai, une lanterne par absent : %s." % ", ".join(C.fallen.map(func(q): return C.name_of(q.id, q.kind)))])
	a.append(["p1" if end == "emprise" else img, "", "FIN"])
	return a

const CREDITS := "HALOGÈNE\n\n\nUne histoire de Port-Sélène\n\n\nLES PASSEURS\n%s\n\nLA RADIO\nMarraine, Honorine Marrane\n\nL'INGÉNIEURE\nIlse Varga\n\nLE DÉSERTEUR\nAnselme\n\nLE TÉNOR\nAurèle Sauvange\n\n\nJeu, récit, modèles et musique\ncréés pour ce projet\n\nIllustrations peintes avec un générateur d'images\n\nMoteur Godot · Modèles Blender\n\n\nEn hommage aux jeux de tactique en temps réel\ndes années quatre-vingt-dix\n\n\nMerci d'avoir laissé la lumière allumée."

# --- En mission ---------------------------------------------------------------------
## Rebondissements. at : [déclencheur, valeur]. wave : renforts. moths : vol de Phalènes sur l'équipe.
const BEATS := {
	0: [{"at": ["relays", 1], "say": ["fanal|Les fenêtres s'ouvrent. Ils nous regardent.", "marraine|Laissez-les regarder. Au suivant."]},
		{"at": ["relays", 2], "say": ["sauvange|À tous les postes : lumière non facturée sur le Quai des Brumes. Coupez-moi ça."], "wave": 1},
		{"at": ["step", 1], "say": ["marraine|Trois sur trois. Au bateau, vite, avant qu'ils ne comptent les leurs."]}],
	1: [{"at": ["step", 1], "say": ["ilse|Ils vont bloquer les pontons. Passez par le canal nord si les ponts sont pris.", "mascaret|Restez derrière moi, madame."], "wave": 2},
		{"at": ["relays", 1], "say": ["cormoran|La foule s'agite près du bassin. Ça nous couvre."]}],
	2: [{"at": ["crowd", 4], "say": ["fanal|Quatre. Ils marchent serrés, mais ils marchent."]},
		{"at": ["step", 1], "say": ["sauvange|Rentrez chez vous. Vos comptes seront bloqués à la prochaine minute.", "mascaret|Personne ne bouge ? Bien. On avance."], "wave": 2}],
	3: [{"at": ["done", 1], "say": ["vingtdeux|Premier cylindre. Il y a des noms de rues qui n'existent plus."]},
		{"at": ["done", 2], "say": ["sauvange|Vous volez un livre de comptes. Vous n'y trouverez que ce que les gens doivent."], "wave": 2},
		{"at": ["step", 1], "say": ["vingtdeux|C'est copié. Onze millions de lignes. On sort."], "wave": 1}],
	4: [{"at": ["done", 1], "say": ["ilse|Ne regardez pas les bouteilles de trop près. Vos yeux n'ont plus l'habitude."]},
		{"at": ["step", 1], "say": ["cormoran|Projecteurs à l'est. Ils ferment le Bassin.", "marraine|La navette, si vous en avez une. Sinon, courez."], "wave": 3}],
	5: [{"at": ["step", 1], "say": ["ilse|Première pale engagée. Ne touchez plus à rien et tenez la place."]},
		{"at": ["hold", 45], "say": ["sauvange|Toutes les unités sur la Marémotrice. Toutes."], "wave": 2},
		{"at": ["hold", 90], "say": ["marraine|Trente secondes. Je les compte avec vous."], "wave": 2, "moths": 20}],
	6: [{"at": ["convoy", 2], "say": ["vingtdeux|Un de moins. Les autres accélèrent, je crois qu'ils ont compris."], "wave": 1},
		{"at": ["convoy", 1], "say": ["sauvange|Escorte, protégez la dernière lentille. À n'importe quel prix."], "wave": 3},
		{"at": ["step", 1], "say": ["marraine|Plus rien n'arrivera au Phare ce soir. Rentrez."]}],
	7: [{"at": ["turned", 1], "say": ["anselme|Je… oui. Je vous entends. Il y en a d'autres comme moi, au fond de la cour."]},
		{"at": ["turned", 3], "say": ["cormoran|Encore un. Appelle-les par leur nom, pas par leur matricule."], "wave": 2},
		{"at": ["step", 1], "say": ["sauvange|Un casque posé, c'est une désertion. Ouvrez le feu sur les casques posés."], "wave": 3}],
	8: [{"at": ["done", 1], "say": ["ilse|Un four éteint. Gardez vos lanternes loin du verre, il tire dessus."]},
		{"at": ["done", 2], "say": ["sauvange|Vingt ans de travail. Vous n'imaginez pas ce que coûte une ville calme."], "wave": 2},
		{"at": ["done", 3], "say": ["mascaret|Plus qu'un. La lumière attire du monde, attention."], "moths": 34},
		{"at": ["step", 1], "say": ["marraine|Sortez de là. Il faut qu'on parle, après."], "wave": 2}],
	9: [{"at": ["towers", 2], "say": ["anselme|Une à terre ! Dans les casernes, des types enlèvent leur casque. Je les entends rire."]},
		{"at": ["towers", 1], "say": ["sauvange|Rhino, position de tir. S'il faut raser la crête, rasez-la."], "wave": 3},
		{"at": ["step", 1], "say": ["fanal|Vous entendez ? Plus rien. C'est donc ça, le silence."], "wave": 2}],
	10: [{"at": ["hold", 30], "say": ["mascaret|Ils avancent en ligne. Laissez-les venir jusqu'aux caisses."], "wave": 2},
		{"at": ["step", 1], "say": ["marraine|Première vague passée. Restent les Cuirassés. Un par un.", "anselme|J'en connais deux. Parlez-leur, si vous pouvez."]},
		{"at": ["marks", 1], "say": ["sauvange|Reculez. Laissez-leur la centrale. Tout se jouera au Phare."], "moths": 40}],
	11: [{"at": ["relays", 1], "say": ["ilse|Sa cuirasse faiblit ! Encore des relais, elle se nourrit d'eux."]},
		{"at": ["boss", 0.66], "say": ["sauvange|Vous vous battez pour des gens qui vendraient leur voisin contre une ampoule."], "wave": 2},
		{"at": ["relays", 3], "say": ["fanal|Regardez les îles. Elles s'allument toutes seules."], "moths": 40},
		{"at": ["boss", 0.33], "say": ["marraine|Aurèle, arrête. C'est moi qui t'ai appris à compter. Je me suis trompée."], "wave": 3},
		{"at": ["boss", 0.1], "say": ["cormoran|Elle vacille. Maintenant !"]}],
}

## Trois défis par mission : [texte, épreuve, valeur].
const GOALS := {
	0: [["Personne à terre", "whole", 0], ["Finir en moins de 5 min", "fast", 300], ["Neutraliser 15 Veilleurs", "kills", 15]],
	1: [["Personne à terre", "whole", 0], ["Ranimer tous les relais", "relays", 0], ["Finir en moins de 6 min", "fast", 360]],
	2: [["Aucune Emprise", "nogrip", 0], ["Ramener 12 ralliés", "crowd", 12], ["Ranimer tous les relais", "relays", 0]],
	3: [["Personne à terre", "whole", 0], ["Finir en moins de 5 min", "fast", 300], ["Neutraliser 25 Veilleurs", "kills", 25]],
	4: [["Aucun immeuble détruit", "clean", 0], ["Ranimer tous les relais", "relays", 0], ["Personne à terre", "whole", 0]],
	5: [["Ranimer tous les relais", "relays", 0], ["Personne à terre", "whole", 0], ["Neutraliser 40 Veilleurs", "kills", 40]],
	6: [["Détourner un fourgon", "hijack", 1], ["Finir en moins de 5 min", "fast", 300], ["Personne à terre", "whole", 0]],
	7: [["Aucune Emprise", "nogrip", 0], ["Ramener 10 ralliés", "crowd", 10], ["Personne à terre", "whole", 0]],
	8: [["Finir en moins de 7 min", "fast", 420], ["Personne à terre", "whole", 0], ["Ranimer tous les relais", "relays", 0]],
	9: [["Aucun immeuble habité détruit", "clean", 0], ["Personne à terre", "whole", 0], ["Finir en moins de 6 min", "fast", 360]],
	10: [["Personne à terre", "whole", 0], ["Ranimer tous les relais", "relays", 0], ["Aucune Emprise", "nogrip", 0]],
	11: [["Ranimer tous les relais", "relays", 0], ["Personne à terre", "whole", 0], ["Finir en moins de 8 min", "fast", 480]],
}

## s : bilan de mission. Vrai si l'épreuve est tenue à cet instant.
static func passed(g: Array, s: Dictionary) -> bool:
	match g[1]:
		"whole": return s.fell == 0
		"fast": return s.t <= g[2]
		"kills": return s.kills >= g[2]
		"relays": return s.rel >= s.rels
		"nogrip": return s.grip == 0
		"crowd": return s.kept >= g[2]
		"clean": return s.razed == 0
		"hijack": return s.hijack >= g[2]
	return false

## Paliers de lanternes : [nombre, nom, effet].
const TIERS := [[9, "Braise vive", "une relance de cartes de plus"], [18, "Mèche longue", "une carte offerte au début de chaque mission"], [27, "Plein feu", "+10 % de dégâts pour toute l'équipe"], [36, "Porteurs d'aube", "quatre armes légendaires au râtelier"]]

## Ambiance de chaque mission.
const MOODS := [
	{},
	{"amb": Color(0.34, 0.47, 0.56), "fog": Color(0.035, 0.07, 0.085), "dens": 0.003, "vol": 0.008, "moon": Color(0.72, 0.95, 0.95), "rain": 0.35},
	{"amb": Color(0.36, 0.36, 0.72), "fog": Color(0.045, 0.04, 0.11), "dens": 0.0025, "vol": 0.007, "moon": Color(0.72, 0.68, 1.0), "e": 0.95, "rain": 0.15, "yaw": 2.1},
	{"amb": Color(0.32, 0.45, 0.62), "fog": Color(0.035, 0.06, 0.1), "dens": 0.0018, "vol": 0.006, "moon": Color(0.75, 0.88, 1.0), "e": 1.15, "rain": 0.0, "yaw": -0.6},
	{"amb": Color(0.25, 0.44, 0.58), "fog": Color(0.03, 0.06, 0.08), "dens": 0.003, "vol": 0.007, "moon": Color(0.95, 0.92, 0.8), "e": 0.95, "rain": 0.6, "yaw": 1.6},
	{"amb": Color(0.28, 0.38, 0.62), "fog": Color(0.03, 0.05, 0.11), "dens": 0.004, "vol": 0.008, "moon": Color(0.55, 0.7, 1.0), "e": 0.7, "rain": 1.0, "storm": 7.0, "slant": 0.4},
	{"amb": Color(0.34, 0.34, 0.68), "fog": Color(0.055, 0.03, 0.09), "dens": 0.003, "vol": 0.006, "moon": Color(1.0, 0.6, 0.88), "e": 0.85, "rain": 0.8, "slant": 0.25},
	{"amb": Color(0.42, 0.5, 0.64), "fog": Color(0.07, 0.09, 0.13), "dens": 0.004, "vol": 0.007, "moon": Color(0.85, 0.92, 1.0), "e": 1.0, "flake": Color(0.9, 0.95, 1.0, 0.95), "glow": 1.4},
	{"amb": Color(0.3, 0.36, 0.58), "fog": Color(0.07, 0.03, 0.03), "dens": 0.003, "vol": 0.005, "moon": Color(0.6, 0.7, 1.0), "e": 0.95, "yaw": 1.9, "flake": Color(1.0, 0.45, 0.12, 0.95), "glow": 4.0},
	{"amb": Color(0.34, 0.35, 0.7), "fog": Color(0.045, 0.035, 0.1), "dens": 0.0035, "vol": 0.007, "moon": Color(0.7, 0.72, 1.0), "e": 0.85, "rain": 0.9, "storm": 9.0, "slant": 0.5},
	{"amb": Color(0.28, 0.38, 0.55), "fog": Color(0.05, 0.025, 0.045), "dens": 0.0035, "vol": 0.006, "moon": Color(0.86, 0.66, 0.9), "e": 0.85, "rain": 1.0, "storm": 12.0, "slant": 0.35},
	{"amb": Color(0.3, 0.47, 0.74), "fog": Color(0.03, 0.055, 0.12), "dens": 0.0022, "vol": 0.005, "moon": Color(0.85, 0.95, 1.0), "e": 1.2, "rain": 0.45, "storm": 14.0},
]

## Première mission guidée : [texte, épreuve].
const LESSONS := [
	["Clic droit sur le sol : l'équipe s'y rend.", "move"],
	["Molette pour zoomer, ZQSD ou les bords de l'écran pour déplacer la vue.", "look"],
	["Touches 1 à 4 : choisir un passeur. Tab : reprendre toute l'équipe.", "select"],
	["Espace : pause tactique. On donne ses ordres pendant que tout est figé.", "pause"],
	["Suivez le repère orangé, puis clic droit sur le relais pour le ranimer.", "relay"],
	["Touche R puis clic : la capacité du passeur choisi. Elle use sa lanterne, que les quartiers rallumés rechargent.", "cast"],
]
