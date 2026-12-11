# tenue_buddy.gd
# Le modèle de Buddy selon la tenue du héros (étape 265, demande du 11/12/2026) : avec la tenue
# « Ninja de l'ombre », Buddy devient une GRENOUILLE, une par niveau de Buddy :
# - niveau 1 : une grenouille verte toute simple ;
# - niveau 2 (niveau neutre 14) : une grenouille orange, un shuriken sur le dos ;
# - niveau 3 (niveau neutre 28) : une grenouille rouge, écharpe bleue et 2 katanas dans le dos.
# La grenouille remplace aussi le modèle de son évolution (ses pouvoirs, eux, restent).
# Les modèles sont dans la liste « modeles_buddy » de la tenue (Tenue) ; ils sont faits par
# outils/modeles/construire_grenouilles.py.
# (buddy.gd approche 1000 lignes : ce qui concerne la tenue vit ici, tout en static.)
class_name TenueBuddy
extends RefCounted


# La fiche du modèle que la tenue du héros donne à Buddy à son niveau, ou null (pas de tenue,
# ou une tenue qui ne change pas Buddy).
static func fiche(le_buddy: Buddy) -> DescriptionModele:
	var tenue := Tenue.choisie()
	if tenue == null or tenue.modeles_buddy.is_empty():
		return null
	var index := clampi(le_buddy.niveau - 1, 0, tenue.modeles_buddy.size() - 1)
	return tenue.modeles_buddy[index]


# Buddy vient de changer de niveau : si la tenue lui donne un autre modèle à ce niveau (la
# grenouille suivante), on remplace son modèle. Rend vrai si le modèle a changé (Buddy le fait
# alors grandir depuis sa taille d'avant).
static func remplacer_modele(le_buddy: Buddy) -> bool:
	var nouvelle := fiche(le_buddy)
	# K.O. : il reviendra avec la bonne grenouille (Buddy._revenir refait son modèle).
	if nouvelle == null or le_buddy.modele_anime == null or le_buddy.etat == Buddy.Etat.KO:
		return false
	if le_buddy.modele_anime.description == nouvelle:
		return false
	le_buddy.modele_anime.queue_free()
	le_buddy.modele_anime = ModeleAnime.creer(le_buddy.pivot, nouvelle)
	if le_buddy.modele_anime != null:
		le_buddy.modele_anime.montrer_objets("epee")
	return true
