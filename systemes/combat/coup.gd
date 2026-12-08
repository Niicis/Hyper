# coup.gd
# Un « coup » : le message envoyé à une cible quand une attaque la touche.
# Il dit qui frappe, avec quelle attaque, combien de dégâts et dans quel sens.
# Il transporte aussi les éléments (feu, foudre...) : c'est par lui que
# passent les synergies.
# RefCounted : un petit objet de données, effacé tout seul quand plus personne
# ne s'en sert (contrairement aux nœuds, il n'est pas dans la scène).
class_name Coup
extends RefCounted

## Le personnage qui frappe.
var source: Node3D
## L'attaque utilisée.
var attaque: Attaque
var degats: float = 0.0
## Force du recul.
var recul: float = 0.0
## Sens du coup (de l'attaquant vers la cible), pour le recul.
var direction: Vector3 = Vector3.ZERO
## Pour un coup du joueur : la partie du set (Arme.Partie : combo, chargée, spéciale) ;
## -1 sinon (sort, orbe, coup d'un ennemi...).
var partie: int = -1
## Pour un coup du combo : sa place (1, 2, 3...) ; 0 sinon.
var numero: int = 0
## Si vrai, le coup interrompt l'attaque de l'ennemi touché (et l'étourdit un instant).
## Pour le joueur, seuls les gros coups le font (voir Joueur.preparer_coup).
var interrompt: bool = true
## Vrai si le coup vient d'un projectile (boule de feu, shuriken, goutte d'eau...).
var par_projectile: bool = false
## Vrai si le coup vient d'un sort du joueur (boule de feu, bourrasque, torrent...).
var par_sort: bool = false
## Vrai si un AUTRE projectile du même lancer de l'arme (Trois kunai, Grues de papier...) a déjà
## touché cette cible : ce coup ne fait que ses dégâts (ni statut, ni cumul, ni effet d'objet).
## Rempli par Projectile._noter_la_cible_du_lancer() (étape 247, demande du 08/12/2026).
var effets_deja_poses: bool = false
## Les statuts (leur « tag ») que la cible avait juste AVANT ce coup (ex. &"mouille").
## Rempli par la cible quand elle reçoit le coup.
var statuts_avant: Array[StringName] = []
## Les éléments transportés : chacun pose son statut sur la cible.
var elements: Array[Element] = []
## Cumuls posés en plus, par élément (objets élémentaires) : { Element -> nombre }.
var cumuls_bonus: Dictionary = {}
## Durée ajoutée au statut, par élément (objets élémentaires) : { Element -> secondes }.
var duree_bonus: Dictionary = {}
