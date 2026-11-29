# coup.gd
# Un « coup » : le message envoyé à une cible quand une attaque la touche.
# Il dit qui frappe, avec quelle attaque, combien de dégâts et dans quel sens.
# À l'étape 5, il transportera aussi les éléments (feu, glace...) : c'est par
# lui que passeront les synergies.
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
