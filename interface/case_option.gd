# case_option.gd
# Une case à cocher du menu Pause (onglet Options) branchée toute seule sur un réglage de
# l'autoload Options, d'après son nom (étape 258) : pas besoin de l'ajouter dans hud.gd.
class_name CaseOption
extends CheckButton

## Le nom du réglage dans Options (ex. « controle_une_main »).
@export var reglage: StringName = &""


func _ready() -> void:
	_relire()
	toggled.connect(_quand_cochee)
	# Le menu Pause s'ouvre : la case montre le réglage du moment.
	visibility_changed.connect(_relire)


func _relire() -> void:
	# set_pressed_no_signal : on coche la case sans déclencher « toggled ».
	set_pressed_no_signal(bool(Options.get(reglage)))


func _quand_cochee(active: bool) -> void:
	Options.definir_option(reglage, active)
