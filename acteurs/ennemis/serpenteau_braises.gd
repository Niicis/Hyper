# serpenteau_braises.gd
# Le SERPENTEAU (Volcan, étape 254) : la moitié arrière du Serpent des braises, qui s'en
# détache quand il s'énerve (SerpentBraises._se_diviser). Un petit serpent avec sa tête et
# quelques anneaux (CorpsSerpent), qui chasse le héros :
# - MORSURE de près (l'attaque de base de l'ennemi) ;
# - un CRACHAT de magma de loin (une mare de lave, MareSerpent).
# Comme le grand : la tête prend plus de dégâts que le corps, le corps brûle au contact, et la
# foudre court le long de ses anneaux. Il s'effondre si le grand serpent est vaincu (il est
# dans le groupe des invocations).
class_name SerpenteauBraises
extends Ennemi

const ATTENTE_FOUDRE_MS: int = 1000

@export_group("Corps")
@export var scene_anneau: PackedScene
@export var nombre_anneaux: int = 5
@export var ecart_anneaux: float = 0.8
@export var attaque_contact: Attaque
@export var facteur_degats_tete: float = 2.0
@export var facteur_degats_corps: float = 0.5

@export_group("Crachat")
@export var attaque_crachat: Attaque
## Le feu de sa mare (des Brûlures).
@export var element_feu: Element
@export var element_foudre: Element
@export var degats_foudre_par_anneau: float = 4.0
@export var rayon_crachat: float = 1.3
@export var duree_vol_crachat: float = 1.0
@export var duree_mares: float = 8.0
@export var distance_crachat: float = 3.5
@export var recharge_crachat: float = 7.0

var corps_serpent: CorpsSerpent = null
var temps_avant_crachat: float = 3.0
var coup_par_le_corps: bool = false
var derniers_coups: Dictionary = {}
var derniere_foudre_ms: int = -100000


func _ready() -> void:
	super()
	if not miroir:
		_creer_le_corps.call_deferred()


func _creer_le_corps() -> void:
	if etat == Etat.MORT or not is_inside_tree() or scene_anneau == null:
		return
	corps_serpent = CorpsSerpent.new()
	corps_serpent.creer(self, scene_anneau, nombre_anneaux, ecart_anneaux, 0.7, 0.4, true)


func est_petit() -> bool:
	return true


func _physics_process(delta: float) -> void:
	if miroir or etat == Etat.MORT:
		super(delta)
		return
	temps_avant_crachat = maxf(temps_avant_crachat - delta, 0.0)
	super(delta)
	if corps_serpent != null and etat != Etat.MORT:
		corps_serpent.suivre(global_position)
		corps_serpent.bruler_au_contact(attaque_contact, delta)


# De loin, un crachat (quand il est prêt) ; de près, la morsure.
func _choisir_attaque(distance: float) -> Attaque:
	if attaque_crachat != null and temps_avant_crachat <= 0.0 and distance >= distance_crachat:
		temps_avant_crachat = recharge_crachat
		return attaque_crachat
	return super(distance)


func _debut_attaque_active() -> void:
	if attaque_en_cours == attaque_crachat and attaque_crachat != null:
		var bouche := global_position + Vector3.UP * 0.9 + direction_regard() * 0.6
		var vise := cible.global_position if cible != null else global_position
		MareSerpent.poser(self, get_parent(), vise, attaque_crachat, rayon_crachat,
			duree_vol_crachat, duree_mares, bouche)
		return
	super()


func _toucher_les_cibles() -> void:
	if attaque_en_cours == attaque_crachat:
		return
	super()


func _mettre_a_jour_visuel() -> void:
	super()
	if attaque_en_cours == attaque_crachat and (etat == Etat.PREPARATION or etat == Etat.ACTIVE):
		visuel_arc.cacher()


func recevoir_coup(coup: Coup) -> void:
	if etat == Etat.MORT:
		return
	if not coup_par_le_corps:
		CorpsSerpent.accepter_coup(derniers_coups, coup, false)
	var foudre := element_foudre != null and coup.elements.has(element_foudre) \
		and coup.source is Joueur
	super(coup)
	if foudre and etat != Etat.MORT:
		var maintenant := Time.get_ticks_msec()
		if maintenant - derniere_foudre_ms >= ATTENTE_FOUDRE_MS:
			derniere_foudre_ms = maintenant
			var anneaux := CorpsSerpent.anneaux_de(self, corps_serpent, true)
			CorpsSerpent.faire_courir_la_foudre(self, anneaux, degats_foudre_par_anneau)


# Un coup sur un de ses anneaux : transmis à la tête, moins fort.
func recevoir_coup_du_corps(coup: Coup) -> void:
	if etat == Etat.MORT or not CorpsSerpent.accepter_coup(derniers_coups, coup, true):
		return
	coup_par_le_corps = true
	recevoir_coup(coup)
	coup_par_le_corps = false


func _multiplicateur_degats_recus(coup: Coup) -> float:
	var facteur := super(coup)
	return facteur * (facteur_degats_corps if coup_par_le_corps else facteur_degats_tete)


func _mourir() -> void:
	super()
	if corps_serpent != null:
		corps_serpent.effondrer()
