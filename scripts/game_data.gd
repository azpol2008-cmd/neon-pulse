class_name GameData
extends RefCounted

const MAX_LEVEL := 6
const VICTORY_TIME := 600.0 # 10 minutes to victory, then Endless mode!

const UPGRADES := {
	# --- ARMES (6) ---
	"pulse_blaster": {
		"id": "pulse_blaster",
		"name": "Canon Pulse",
		"type": "weapon",
		"color": Color(0.16, 0.92, 1.0),
		"tag": "ARME",
		"max_level": MAX_LEVEL,
		"descriptions": [
			"Tire des rafales laser vers l'ennemi le plus proche.",
			"+1 projectile et cadence de tir +12%.",
			"Dégâts +35% et projectiles perforants (+1).",
			"+1 projectile (eventail) et cadence +15%.",
			"Dégâts +40% et perforation +1.",
			"SURCHARGE : 5 tirs rapides perforants !"
		]
	},
	"orbit_blades": {
		"id": "orbit_blades",
		"name": "Lames Orbitales",
		"type": "weapon",
		"color": Color(0.96, 0.28, 0.88),
		"tag": "ARME",
		"max_level": MAX_LEVEL,
		"descriptions": [
			"2 lames néon tournent autour de toi.",
			"+1 lame orbitale et vitesse de rotation +20%.",
			"Dégâts +40% et rayon élargi.",
			"+1 lame orbitale (4 total).",
			"Dégâts +45% et rotation ultra-rapide.",
			"SURCHARGE : 6 lames géantes dévastatrices !"
		]
	},
	"nova_ring": {
		"id": "nova_ring",
		"name": "Onde Nova",
		"type": "weapon",
		"color": Color(1.0, 0.56, 0.14),
		"tag": "ARME",
		"max_level": MAX_LEVEL,
		"descriptions": [
			"Libère une onde de choc qui repousse les ennemis.",
			"Rayon +25% et dégâts +30%.",
			"Temps de recharge -18%.",
			"Rayon +25% et recul massif.",
			"Dégâts +45% et recharge -15%.",
			"SURCHARGE : Double Onde Nova apocalyptique !"
		]
	},
	"arc_lightning": {
		"id": "arc_lightning",
		"name": "Arc Foudroyant",
		"type": "weapon",
		"color": Color(0.55, 0.65, 1.0),
		"tag": "ARME",
		"max_level": MAX_LEVEL,
		"descriptions": [
			"Foudroie un ennemi et rebondit sur 3 cibles.",
			"+2 rebonds et dégâts +25%.",
			"Temps de recharge -20%.",
			"+2 rebonds et portée étendue.",
			"Dégâts +45% et recharge -15%.",
			"SURCHARGE : Orage en chaîne sur 10 cibles !"
		]
	},
	"homing_missiles": {
		"id": "homing_missiles",
		"name": "Micro-Missiles",
		"type": "weapon",
		"color": Color(0.28, 1.0, 0.54),
		"tag": "ARME",
		"max_level": MAX_LEVEL,
		"descriptions": [
			"Lance 2 missiles guidés vers les menaces.",
			"+1 missile et dégâts +25%.",
			"Cadence +20% et explosion plus large.",
			"+2 missiles (5 total).",
			"Dégâts +45% et vitesse accrue.",
			"SURCHARGE : Salve de 7 missiles explosifs !"
		]
	},
	"prism_beam": {
		"id": "prism_beam",
		"name": "Rayon Prisme",
		"type": "weapon",
		"color": Color(1.0, 0.92, 0.25),
		"tag": "ARME",
		"max_level": MAX_LEVEL,
		"descriptions": [
			"Laser perforant vers le groupe le plus dense.",
			"Largeur +35% et dégâts +30%.",
			"Recharge -20% et portée accrue.",
			"Tire un 2e rayon en sens opposé !",
			"Dégâts +50% et recharge -15%.",
			"SURCHARGE : Croix laser prismatique (4 rayons) !"
		]
	},
	# --- PASSIFS (6) ---
	"damage": {
		"id": "damage",
		"name": "Surcharge",
		"type": "passive",
		"color": Color(1.0, 0.28, 0.38),
		"tag": "PASSIF",
		"max_level": MAX_LEVEL,
		"descriptions": [
			"+20% de dégâts sur toutes les armes.",
			"+20% de dégâts supplémentaires.",
			"+22% de dégâts supplémentaires.",
			"+25% de dégâts supplémentaires.",
			"+25% de dégâts supplémentaires.",
			"+35% de dégâts supplémentaires !"
		]
	},
	"move_speed": {
		"id": "move_speed",
		"name": "Propulseurs",
		"type": "passive",
		"color": Color(0.2, 0.95, 0.85),
		"tag": "PASSIF",
		"max_level": MAX_LEVEL,
		"descriptions": [
			"+12% vitesse et recharge Dash -12%.",
			"+12% vitesse et recharge Dash -12%.",
			"+12% vitesse et recharge Dash -12%.",
			"+12% vitesse et recharge Dash -12%.",
			"+12% vitesse et recharge Dash -12%.",
			"+15% vitesse et recharge Dash -15% !"
		]
	},
	"max_hp": {
		"id": "max_hp",
		"name": "Blindage",
		"type": "passive",
		"color": Color(0.35, 1.0, 0.48),
		"tag": "PASSIF",
		"max_level": MAX_LEVEL,
		"descriptions": [
			"+25 PV max et soigne immédiatement +30 PV.",
			"+25 PV max et soigne immédiatement +30 PV.",
			"+30 PV max et soigne immédiatement +35 PV.",
			"+30 PV max et soigne immédiatement +35 PV.",
			"+35 PV max et soigne immédiatement +40 PV.",
			"+50 PV max et soin complet !"
		]
	},
	"magnet": {
		"id": "magnet",
		"name": "Aimant Quantique",
		"type": "passive",
		"color": Color(0.68, 0.48, 1.0),
		"tag": "PASSIF",
		"max_level": MAX_LEVEL,
		"descriptions": [
			"+40% rayon de collecte des gemmes XP.",
			"+40% rayon de collecte et vitesse d'attraction.",
			"+45% rayon de collecte des gemmes XP.",
			"+45% rayon de collecte des gemmes XP.",
			"+50% rayon de collecte des gemmes XP.",
			"+60% rayon de collecte maximal !"
		]
	},
	"crit_chance": {
		"id": "crit_chance",
		"name": "Précision",
		"type": "passive",
		"color": Color(1.0, 0.85, 0.25),
		"tag": "PASSIF",
		"max_level": MAX_LEVEL,
		"descriptions": [
			"+10% chance de coup critique (×2.0).",
			"+10% chance de coup critique.",
			"+10% chance de coup critique.",
			"+10% chance de coup critique et ×2.25.",
			"+10% chance de coup critique.",
			"+15% chance de coup critique et ×2.5 !"
		]
	},
	"regen": {
		"id": "regen",
		"name": "Nanorégénération",
		"type": "passive",
		"color": Color(0.32, 0.92, 0.66),
		"tag": "PASSIF",
		"max_level": MAX_LEVEL,
		"descriptions": [
			"Régénère +1.5 PV par seconde.",
			"Régénère +3.0 PV par seconde.",
			"Régénère +4.5 PV par seconde.",
			"Régénère +6.0 PV par seconde.",
			"Régénère +8.0 PV par seconde.",
			"Régénère +11.0 PV par seconde !"
		]
	}
}

static func get_choices(current_levels: Dictionary, count: int = 3) -> Array[Dictionary]:
	var pool: Array[Dictionary] = []
	for id in UPGRADES.keys():
		var info: Dictionary = UPGRADES[id]
		var lvl := int(current_levels.get(id, 0))
		if lvl < int(info["max_level"]):
			pool.append(info)
	pool.shuffle()
	# Slight bias to offer at least one weapon early on
	var result: Array[Dictionary] = []
	for item in pool:
		if result.size() >= count:
			break
		result.append(item)
	return result

static func format_time(seconds: float) -> String:
	var total := maxi(0, int(seconds))
	var m := total / 60
	var s := total % 60
	return "%02d:%02d" % [m, s]
