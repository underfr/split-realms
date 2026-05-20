extends CanvasLayer

signal event_closed

const EVENTS: Array = [
	{
		"title": "Fontaine mysterieuse",
		"desc": "Une fontaine brille d'une lueur etrange.",
		"choices": [
			{"text": "Boire (+30 HP)", "effect": "heal_30"},
			{"text": "Ignorer", "effect": "nothing"},
		]
	},
	{
		"title": "Marchand itinerant",
		"desc": "Un vieux marchand propose un echange risque.",
		"choices": [
			{"text": "Echanger 15 or → +20 HP max", "effect": "trade_gold_maxhp"},
			{"text": "Voler (+25 or, -20 HP)", "effect": "steal"},
			{"text": "Ignorer", "effect": "nothing"},
		]
	},
	{
		"title": "Autel ancien",
		"desc": "Un autel grave de runes. Une energie puissante s'en degage.",
		"choices": [
			{"text": "Offrir 20 or (benediction aleatoire)", "effect": "altar_offer"},
			{"text": "Detruire (-15 HP, +30 or)", "effect": "altar_destroy"},
			{"text": "Ignorer", "effect": "nothing"},
		]
	},
	{
		"title": "Soldat blesse",
		"desc": "Un soldat git au sol, il demande votre aide.",
		"choices": [
			{"text": "Soigner (-20 HP, +40 or)", "effect": "help_soldier"},
			{"text": "Prendre ses affaires (+15 or)", "effect": "rob_soldier"},
			{"text": "Passer", "effect": "nothing"},
		]
	},
	{
		"title": "Coffre piege",
		"desc": "Un coffre abandonne. Quelque chose cloche.",
		"choices": [
			{"text": "Ouvrir prudemment (+20 or)", "effect": "chest_safe"},
			{"text": "Ouvrir vite (+40 or, risque piege)", "effect": "chest_risky"},
			{"text": "Laisser", "effect": "nothing"},
		]
	},
	{
		"title": "Pacte de sang",
		"desc": "Un demon propose : votre force contre la vie.",
		"choices": [
			{"text": "Accepter (+35 HP max, -15 degats 3 salles)", "effect": "blood_pact"},
			{"text": "Refuser", "effect": "nothing"},
		]
	},
	{
		"title": "Malediction du roi",
		"desc": "Une rune ancienne s'active sous vos pieds.",
		"choices": [
			{"text": "Briser la rune (25 or)", "effect": "break_curse"},
			{"text": "Subir (-50 vitesse 2 salles)", "effect": "curse_speed"},
		]
	},
	{
		"title": "Armure brisee",
		"desc": "Un piege a endommage votre armure.",
		"choices": [
			{"text": "Reparer (20 or)", "effect": "repair_armor"},
			{"text": "Continuer sans (-25 HP max 3 salles)", "effect": "broken_armor"},
		]
	},
	# ── Nouveaux evenements ────────────────────────────────────────────────
	{
		"title": "Bibliotheque oubliee",
		"desc": "Des grimoires couverts de poussiere remplissent la salle.",
		"choices": [
			{"text": "Etudier un tome (+15 degats 2 salles)", "effect": "study_tome"},
			{"text": "Prendre un livre rare (+20 or)", "effect": "sell_tome"},
			{"text": "Ignorer", "effect": "nothing"},
		]
	},
	{
		"title": "Fontaine de sang",
		"desc": "Une fontaine ecarlate. Dangereux mais tentant.",
		"choices": [
			{"text": "Boire (-30 HP, +50 or)", "effect": "blood_fountain"},
			{"text": "Passer", "effect": "nothing"},
		]
	},
	{
		"title": "Arene secrete",
		"desc": "Des gladiateurs vous defient. La foule reclame un spectacle.",
		"choices": [
			{"text": "Accepter le defi (+60 or, -25 HP)", "effect": "arena_fight"},
			{"text": "Decliner", "effect": "nothing"},
		]
	},
	{
		"title": "Oracle aveugle",
		"desc": "Une vieille femme predit votre avenir... pour un prix.",
		"choices": [
			{"text": "Consulter (15 or) → revele l'avenir", "effect": "oracle"},
			{"text": "Ignorer", "effect": "nothing"},
		]
	},
	{
		"title": "Forge mystique",
		"desc": "Un forgeron peut ameliorer vos capacites.",
		"choices": [
			{"text": "Ameliorer les degats (30 or, +20 attaque)", "effect": "forge_attack"},
			{"text": "Ameliorer la defense (25 or, +25 HP max)", "effect": "forge_defense"},
			{"text": "Repartir", "effect": "nothing"},
		]
	},
	{
		"title": "Mausolee ancien",
		"desc": "Un tombeau silencieux. Quelque chose repose ici.",
		"choices": [
			{"text": "Profaner la tombe (relique ou malediction)", "effect": "mausoleum"},
			{"text": "Respecter et prier (+10 HP)", "effect": "pray_tomb"},
			{"text": "Partir", "effect": "nothing"},
		]
	},
	{
		"title": "Benediction divine",
		"desc": "Un rayon de lumiere descend du plafond.",
		"choices": [
			{"text": "S'y exposer (+20 HP max permanent)", "effect": "divine_blessing"},
			{"text": "Ignorer", "effect": "nothing"},
		]
	},
	{
		"title": "Bain de lave",
		"desc": "Une source de lave tiede. Douloureux mais revitalisant.",
		"choices": [
			{"text": "Se baigner (-20 HP, +20 degats 3 salles)", "effect": "lava_bath"},
			{"text": "Refuser", "effect": "nothing"},
		]
	},
	{
		"title": "Marchande d'ames",
		"desc": "Une silhouette encapuchonnee propose d'echanger des ames contre du pouvoir.",
		"choices": [
			{"text": "Echanger (perd 5 ames, +50 vitesse 3 salles)", "effect": "soul_trade_speed"},
			{"text": "Echanger (perd 8 ames, +30 degats 3 salles)", "effect": "soul_trade_attack"},
			{"text": "Refuser", "effect": "nothing"},
		]
	},
	{
		"title": "Potion mysterieuse",
		"desc": "Une fiole sans etiquette. Ca pourrait etre n'importe quoi.",
		"choices": [
			{"text": "Boire (effet aleatoire)", "effect": "mystery_potion"},
			{"text": "Jeter", "effect": "nothing"},
		]
	},
	{
		"title": "Esprit du donjon",
		"desc": "Un esprit vous offre un choix : vie ou puissance.",
		"choices": [
			{"text": "Vie (+40 HP)", "effect": "spirit_life"},
			{"text": "Puissance (+20 degats)", "effect": "spirit_power"},
			{"text": "Sagesse (+30 or)", "effect": "spirit_gold"},
		]
	},
	{
		"title": "Ruines d'un heros",
		"desc": "Les restes d'un aventurier tombe. Son equipement est eparpille.",
		"choices": [
			{"text": "Recuperer (+20 or, +10 HP max)", "effect": "hero_ruins"},
			{"text": "Laisser reposer en paix", "effect": "nothing"},
		]
	},
	# ── Evenements supplementaires (salles 21-35) ──────────────────────────────
	{
		"title": "Statue brisee",
		"desc": "Une statue ancienne git au sol. Des fragments brillent encore.",
		"choices": [
			{"text": "Toucher un fragment (relique ou malediction)", "effect": "broken_statue"},
			{"text": "Passer votre chemin", "effect": "nothing"},
		]
	},
	{
		"title": "Salle des miroirs",
		"desc": "Des reflets distordus vous entourent. L'un d'eux vous sourit.",
		"choices": [
			{"text": "Briser votre reflet (+30% degats, 2 salles)", "effect": "mirror_break"},
			{"text": "Regarder (-10 HP, +1 choix prochain)", "effect": "mirror_look"},
			{"text": "Partir", "effect": "nothing"},
		]
	},
	{
		"title": "Champignons toxiques",
		"desc": "Un tapis de champignons lumineux couvre le sol.",
		"choices": [
			{"text": "Manger (+50 HP max, 20% chance de -30 HP)", "effect": "eat_mushroom"},
			{"text": "Recolter (+15 or)", "effect": "harvest_mushroom"},
			{"text": "Contourner", "effect": "nothing"},
		]
	},
	{
		"title": "Prisonnier oublie",
		"desc": "Un homme est enchaine dans une cage rouillee.",
		"choices": [
			{"text": "Liberer (-15 HP, +35 or, karma +)", "effect": "free_prisoner"},
			{"text": "Ignorer", "effect": "nothing"},
		]
	},
	{
		"title": "Grimoire interdit",
		"desc": "Un livre scelle par des chaines de lumiere. Tres dangereux.",
		"choices": [
			{"text": "Lire (+40 degats definitifs, -40 HP max)", "effect": "forbidden_tome"},
			{"text": "Bruler (+20 or)", "effect": "burn_tome"},
			{"text": "Refermer", "effect": "nothing"},
		]
	},
	{
		"title": "Fontaine enchantee",
		"desc": "L'eau scintille de mille couleurs. Elle semble benefique.",
		"choices": [
			{"text": "Se baigner (soin complet)", "effect": "full_heal"},
			{"text": "Recueillir l'eau (+20 or)", "effect": "collect_water"},
		]
	},
	{
		"title": "Portail instable",
		"desc": "Un portail clignote dans un coin. Il mene quelque part... ou nulle part.",
		"choices": [
			{"text": "Traverser (effet aleatoire majeur)", "effect": "portal_jump"},
			{"text": "Fermer le portail (+10 or)", "effect": "close_portal"},
		]
	},
	{
		"title": "Gardien endormi",
		"desc": "Un enorme gardien de pierre ronfle au milieu de la salle.",
		"choices": [
			{"text": "Fouiller sa bourse (+50 or, 40% de reveil)", "effect": "steal_guardian"},
			{"text": "Passer sans bruit", "effect": "nothing"},
		]
	},
	{
		"title": "Puits sans fond",
		"desc": "Un puits obscur. On dit que les souhaits y sont exauces... parfois.",
		"choices": [
			{"text": "Jeter 20 or (voeu aleatoire)", "effect": "well_wish"},
			{"text": "Ignorer", "effect": "nothing"},
		]
	},
	{
		"title": "Festin abandonne",
		"desc": "Une table pleine de nourriture. Ca a l'air frais.",
		"choices": [
			{"text": "Manger (+35 HP)", "effect": "feast"},
			{"text": "Emporter pour vendre (+15 or)", "effect": "sell_food"},
			{"text": "Ne pas toucher", "effect": "nothing"},
		]
	},
	{
		"title": "Alchimiste errant",
		"desc": "Un vieil homme aux doigts taches vous propose ses concoctions.",
		"choices": [
			{"text": "Potion de puissance (25 or, +25 degats definitifs)", "effect": "buy_power_potion"},
			{"text": "Potion de vie (20 or, +30 HP max)", "effect": "buy_life_potion"},
			{"text": "Refuser", "effect": "nothing"},
		]
	},
	{
		"title": "Guerrier fantome",
		"desc": "L'esprit d'un guerrier tombe vous propose un duel.",
		"choices": [
			{"text": "Accepter (-25 HP, +40 or si victoire partielle)", "effect": "ghost_duel"},
			{"text": "Refuser", "effect": "nothing"},
		]
	},
	{
		"title": "Amulette maudite",
		"desc": "Une belle amulette suspendue dans les airs. Elle attire et repousse a la fois.",
		"choices": [
			{"text": "Porter l'amulette (+30 degats, -30 HP max)", "effect": "cursed_amulet"},
			{"text": "Vendre au marche noir (+30 or)", "effect": "sell_amulet"},
			{"text": "Laisser", "effect": "nothing"},
		]
	},
	{
		"title": "Trone vide",
		"desc": "La salle du trone, desertee. La couronne est encore la.",
		"choices": [
			{"text": "Porter la couronne (relique aleatoire)", "effect": "take_crown"},
			{"text": "Piller le tresor (+30 or)", "effect": "loot_throne"},
			{"text": "Ignorer", "effect": "nothing"},
		]
	},
	{
		"title": "Rituel interrompu",
		"desc": "Des runes brulent encore sur le sol. Le rituel n'est pas termine.",
		"choices": [
			{"text": "Completer le rituel (+50 HP max, -25 or)", "effect": "complete_ritual"},
			{"text": "Briser les runes (+25 or)", "effect": "break_ritual"},
			{"text": "Fuir", "effect": "nothing"},
		]
	},
]

@onready var title_label: Label         = $BG/Margin/VBox/TitleLabel
@onready var desc_label: Label          = $BG/Margin/VBox/DescLabel
@onready var choices_container: VBoxContainer = $BG/Margin/VBox/ChoicesContainer
@onready var result_label: Label        = $BG/Margin/VBox/ResultLabel
@onready var continue_btn: Button       = $BG/Margin/VBox/ContinueButton

var current_event: Dictionary = {}

func _ready() -> void:
	continue_btn.pressed.connect(_on_continue)
	continue_btn.hide()
	result_label.hide()

func open() -> void:
	current_event = EVENTS[RunManager.rng.randi() % EVENTS.size()]
	title_label.text = current_event["title"]
	desc_label.text  = current_event["desc"]
	result_label.hide()
	continue_btn.hide()
	_build_choices()
	show()

func _build_choices() -> void:
	for child: Node in choices_container.get_children():
		child.queue_free()
	for choice: Dictionary in current_event["choices"]:
		var btn: Button = Button.new()
		btn.text = choice["text"]
		btn.custom_minimum_size = Vector2(400, 45)
		btn.add_theme_font_size_override("font_size", 20)
		btn.pressed.connect(_on_choice.bind(choice["effect"]))
		choices_container.add_child(btn)

func _give_gold(amount: int) -> void:
	RunManager.player_gold += amount
	RunManager.gold_earned_this_run += amount

func _relic_roll_threshold() -> int:
	return 2 if RunManager.has_relic("lucky_star") else 1

func _on_choice(effect: String) -> void:
	RunManager.events_completed_this_run += 1
	var result: String = _apply_effect(effect)
	for child: Node in choices_container.get_children():
		child.queue_free()
	result_label.text = result
	result_label.show()
	continue_btn.show()

func _apply_effect(effect: String) -> String:
	match effect:
		"heal_30":
			RunManager.player_hp = min(RunManager.player_hp + 30, RunManager.player_max_hp)
			return "+30 HP restaures."
		"trade_gold_maxhp":
			if RunManager.player_gold >= 15:
				RunManager.player_gold -= 15
				RunManager.player_max_hp += 20; RunManager.player_hp += 20
				return "-15 or. HP max +20 !"
			return "Pas assez d'or."
		"steal":
			_give_gold(25)
			RunManager.player_hp = max(1, RunManager.player_hp - 20)
			return "+25 or. -20 HP."
		"altar_destroy":
			RunManager.player_hp = max(1, RunManager.player_hp - 15)
			_give_gold(30)
			return "-15 HP, +30 or."
		"help_soldier":
			RunManager.player_hp = max(1, RunManager.player_hp - 20)
			_give_gold(40)
			return "-20 HP, +40 or."
		"rob_soldier":
			_give_gold(15)
			return "+15 or."
		"chest_safe":
			_give_gold(20)
			return "+20 or."
		"chest_risky":
			_give_gold(40)
			if RunManager.rng.randi() % 2 == 0:
				return "+40 or ! Pas de piege."
			else:
				RunManager.player_hp = max(1, RunManager.player_hp - 30)
				return "-30 HP. Piege ! +40 or quand meme."
		"blood_pact":
			RunManager.player_max_hp += 35; RunManager.player_hp += 35
			RunManager.add_debuff("attack", -15, 3, "Pacte de sang (-15 degats)")
			return "+35 HP max. -15 degats 3 salles."
		"break_curse":
			if RunManager.player_gold >= 25:
				RunManager.player_gold -= 25
				return "-25 or. Rune detruite."
			RunManager.add_debuff("speed", -50, 2, "Maudit (-50 vitesse)")
			return "Pas assez d'or ! -50 vitesse 2 salles."
		"curse_speed":
			RunManager.add_debuff("speed", -50, 2, "Maudit (-50 vitesse)")
			return "-50 vitesse pendant 2 salles."
		"repair_armor":
			if RunManager.player_gold >= 20:
				RunManager.player_gold -= 20
				return "-20 or. Armure reparee."
			RunManager.add_debuff("maxhp", -25, 3, "Armure brisee (-25 HP max)")
			return "Pas assez d'or ! -25 HP max 3 salles."
		"broken_armor":
			RunManager.add_debuff("maxhp", -25, 3, "Armure brisee (-25 HP max)")
			return "-25 HP max pendant 3 salles."
		"altar_offer":
			if RunManager.player_gold >= 20:
				RunManager.player_gold -= 20
				match RunManager.rng.randi() % 3:
					0: RunManager.attack_bonus += 10; return "-20 or. +10 degats !"
					1: RunManager.player_max_hp += 25; RunManager.player_hp += 25; return "-20 or. +25 HP max !"
					_: RunManager.speed_bonus += 40; return "-20 or. +40 vitesse !"
			return "Pas assez d'or."
		"study_tome":
			RunManager.add_buff("attack", 15, 2, "Tome studieux (+15 degats)")
			return "+15 degats pendant 2 salles !"
		"sell_tome":
			_give_gold(20)
			return "+20 or. Le marchand suivant sera interesse."
		"blood_fountain":
			RunManager.player_hp = max(1, RunManager.player_hp - 30)
			_give_gold(50)
			return "-30 HP, +50 or."
		"arena_fight":
			RunManager.player_hp = max(1, RunManager.player_hp - 25)
			_give_gold(60)
			return "-25 HP. La foule applaudit ! +60 or."
		"oracle":
			if RunManager.player_gold >= 15:
				RunManager.player_gold -= 15
				# Donne un bonus de vitesse temporaire (vision du futur = reflexes ameliores)
				RunManager.add_buff("speed", 40, 3, "Vision oracle (+40 vitesse)")
				return "-15 or. Vos reflexes s'affutent ! +40 vitesse 3 salles."
			return "Pas assez d'or."
		"forge_attack":
			if RunManager.player_gold >= 30:
				RunManager.player_gold -= 30
				RunManager.attack_bonus += 20
				return "-30 or. +20 degats permanents !"
			return "Pas assez d'or (30 requis)."
		"forge_defense":
			if RunManager.player_gold >= 25:
				RunManager.player_gold -= 25
				RunManager.player_max_hp += 25; RunManager.player_hp += 25
				return "-25 or. +25 HP max !"
			return "Pas assez d'or (25 requis)."
		"mausoleum":
			var roll: int = RunManager.rng.randi() % 3
			if roll < _relic_roll_threshold():
				var relic: Dictionary = RunManager.get_random_relic()
				if not relic.is_empty():
					RunManager.add_relic(relic["id"])
					AudioManager.play_sfx("sfx_relic")
					return "Une relique ancienne ! %s %s obtenu." % [relic["icon"], relic["name"]]
				_give_gold(35)
				return "+35 or (aucune relique disponible)."
			elif roll == 1:
				RunManager.add_debuff("speed", -30, 2, "Malediction funebre (-30 vitesse)")
				return "Maudit ! -30 vitesse 2 salles."
			else:
				_give_gold(35)
				return "+35 or recupere."
		"pray_tomb":
			RunManager.player_hp = min(RunManager.player_hp + 10, RunManager.player_max_hp)
			return "+10 HP. Vous sentez une presence bienveillante."
		"divine_blessing":
			RunManager.player_max_hp += 20; RunManager.player_hp += 20
			return "+20 HP max permanent !"
		"lava_bath":
			RunManager.player_hp = max(1, RunManager.player_hp - 20)
			RunManager.add_buff("attack", 20, 3, "Rage de lave (+20 degats)")
			return "-20 HP. +20 degats pendant 3 salles !"
		"soul_trade_speed":
			if SaveData.soul_coins >= 5:
				SaveData.soul_coins -= 5
				SaveData.save_data()
				RunManager.add_buff("speed", 50, 3, "Ames sacrifiees (+50 vitesse)")
				return "-5 ames. +50 vitesse 3 salles."
			return "Pas assez d'ames (5 requises)."
		"soul_trade_attack":
			if SaveData.soul_coins >= 8:
				SaveData.soul_coins -= 8
				SaveData.save_data()
				RunManager.add_buff("attack", 30, 3, "Ames sacrifiees (+30 degats)")
				return "-8 ames. +30 degats 3 salles."
			return "Pas assez d'ames (8 requises)."
		"mystery_potion":
			match RunManager.rng.randi() % 5:
				0: RunManager.player_hp = min(RunManager.player_hp + 50, RunManager.player_max_hp); return "Soin puissant ! +50 HP."
				1: RunManager.attack_bonus += 10; return "Potion de force ! +10 degats."
				2: RunManager.player_hp = max(1, RunManager.player_hp - 25); return "Potion toxique ! -25 HP."
				3:
					var r: Dictionary = RunManager.get_random_relic()
					if not r.is_empty():
						RunManager.add_relic(r["id"])
						AudioManager.play_sfx("sfx_relic")
						return "Potion magique ! Relique obtenue : %s !" % r["name"]
					return "Potion fade. Rien ne se passe."
				_: _give_gold(30); return "Potion d'or ! +30 or."
		"spirit_life":
			RunManager.player_hp = min(RunManager.player_hp + 40, RunManager.player_max_hp)
			return "+40 HP."
		"spirit_power":
			RunManager.attack_bonus += 20
			return "+20 degats permanents !"
		"spirit_gold":
			_give_gold(30)
			return "+30 or."
		"hero_ruins":
			_give_gold(20)
			RunManager.player_max_hp += 10; RunManager.player_hp += 10
			return "+20 or, +10 HP max."
		"broken_statue":
			var roll: int = RunManager.rng.randi() % 3
			if roll < _relic_roll_threshold():
				var relic: Dictionary = RunManager.get_random_relic()
				if not relic.is_empty():
					RunManager.add_relic(relic["id"])
					AudioManager.play_sfx("sfx_relic")
					return "Un artefact ancien ! %s %s obtenu." % [relic["icon"], relic["name"]]
				_give_gold(25)
				return "+25 or (aucune relique disponible)."
			elif roll == 1:
				RunManager.add_debuff("speed", -40, 2, "Eclat maudit (-40 vitesse)")
				return "Malediction ! -40 vitesse 2 salles."
			else:
				_give_gold(25)
				return "+25 or recupere."
		"mirror_break":
			RunManager.add_buff("attack", int(RunManager.attack_bonus * 0.3) + 15, 2, "Reflet brise (+30% degats)")
			return "+30% degats pendant 2 salles !"
		"mirror_look":
			RunManager.player_hp = max(1, RunManager.player_hp - 10)
			# Active pathfinder temporairement (1 choix supplementaire a la prochaine salle)
			if not RunManager.has_relic("pathfinder"):
				RunManager.add_buff("pathfinder_temp", 1, 1, "Miroir : +1 choix")
			return "-10 HP. Vos sens s'aiguisent — un chemin de plus s'offrira a vous."
		"eat_mushroom":
			RunManager.player_max_hp += 50; RunManager.player_hp += 50
			if RunManager.rng.randi() % 5 < 1:
				RunManager.player_hp = max(1, RunManager.player_hp - 30)
				return "+50 HP max ! Mais -30 HP... champignons toxiques !"
			return "+50 HP max !"
		"harvest_mushroom":
			_give_gold(15)
			return "+15 or."
		"free_prisoner":
			RunManager.player_hp = max(1, RunManager.player_hp - 15)
			_give_gold(35)
			return "-15 HP, +35 or. Le prisonnier vous remercie."
		"forbidden_tome":
			RunManager.attack_bonus += 40
			RunManager.player_max_hp = max(1, RunManager.player_max_hp - 40)
			RunManager.player_hp = min(RunManager.player_hp, RunManager.player_max_hp)
			return "+40 degats definitifs ! -40 HP max."
		"burn_tome":
			_give_gold(20)
			return "+20 or. Les flammes s'elevent."
		"full_heal":
			RunManager.player_hp = RunManager.player_max_hp
			return "HP entierement restaures !"
		"collect_water":
			_give_gold(20)
			return "+20 or. L'eau scintille dans votre gourde."
		"portal_jump":
			var roll: int = RunManager.rng.randi() % 4
			if roll == 0 or (RunManager.has_relic("lucky_star") and roll <= 1):
				var r: Dictionary = RunManager.get_random_relic()
				if not r.is_empty():
					RunManager.add_relic(r["id"])
					AudioManager.play_sfx("sfx_relic")
					return "Portail beni ! Relique : %s %s" % [r["icon"], r["name"]]
				_give_gold(50)
				return "Portail vide... mais +50 or au sol !"
			elif roll == 1:
				RunManager.player_hp = max(1, RunManager.player_hp - 40); return "Portail piege ! -40 HP."
			elif roll == 2:
				RunManager.attack_bonus += 25; return "Portail de puissance ! +25 degats."
			else:
				_give_gold(50); return "Portail de richesse ! +50 or."
		"close_portal":
			_give_gold(10)
			return "+10 or. Le portail se ferme."
		"steal_guardian":
			_give_gold(50)
			if RunManager.rng.randi() % 5 < 2:
				RunManager.take_player_damage(35)
				return "+50 or ! Le gardien se reveille et vous frappe (-35 HP)."
			return "+50 or ! Le gardien dort toujours."
		"well_wish":
			if RunManager.player_gold >= 20:
				RunManager.player_gold -= 20
				var wroll: int = RunManager.rng.randi() % 4
				if wroll == 0:
					RunManager.player_max_hp += 40; RunManager.player_hp += 40
					return "-20 or. Voeu de vie ! +40 HP max."
				elif wroll == 1:
					RunManager.attack_bonus += 20
					return "-20 or. Voeu de puissance ! +20 degats."
				elif wroll == 2 or RunManager.has_relic("lucky_star"):
					var r: Dictionary = RunManager.get_random_relic()
					if not r.is_empty():
						RunManager.add_relic(r["id"])
						AudioManager.play_sfx("sfx_relic")
						return "-20 or. Voeu de chance ! Relique obtenue."
					_give_gold(60)
					return "-20 or. Voeu de chance (aucune relique dispo) ! +60 or."
				else:
					_give_gold(60)
					return "-20 or. Voeu de richesse ! +60 or."
			return "Pas assez d'or (20 requis)."
		"feast":
			RunManager.player_hp = min(RunManager.player_hp + 35, RunManager.player_max_hp)
			return "+35 HP. Quel festin !"
		"sell_food":
			_give_gold(15)
			return "+15 or."
		"buy_power_potion":
			if RunManager.player_gold >= 25:
				RunManager.player_gold -= 25
				RunManager.attack_bonus += 25
				return "-25 or. +25 degats definitifs !"
			return "Pas assez d'or (25 requis)."
		"buy_life_potion":
			if RunManager.player_gold >= 20:
				RunManager.player_gold -= 20
				RunManager.player_max_hp += 30; RunManager.player_hp += 30
				return "-20 or. +30 HP max !"
			return "Pas assez d'or (20 requis)."
		"ghost_duel":
			RunManager.player_hp = max(1, RunManager.player_hp - 25)
			_give_gold(40)
			return "-25 HP. Victoire partielle ! +40 or."
		"cursed_amulet":
			RunManager.attack_bonus += 30
			RunManager.player_max_hp = max(1, RunManager.player_max_hp - 30)
			RunManager.player_hp = min(RunManager.player_hp, RunManager.player_max_hp)
			return "+30 degats, -30 HP max."
		"sell_amulet":
			_give_gold(30)
			return "+30 or."
		"take_crown":
			var relic: Dictionary = RunManager.get_random_relic()
			if not relic.is_empty():
				RunManager.add_relic(relic["id"])
				AudioManager.play_sfx("sfx_relic")
				return "La couronne revele : %s %s !" % [relic["icon"], relic["name"]]
			_give_gold(30)
			return "La couronne est vide... mais +30 or."
		"loot_throne":
			_give_gold(30)
			return "+30 or pille."
		"complete_ritual":
			if RunManager.player_gold >= 25:
				RunManager.player_gold -= 25
				RunManager.player_max_hp += 50; RunManager.player_hp += 50
				return "-25 or. Le rituel vous renforce ! +50 HP max."
			RunManager.add_debuff("attack", -10, 2, "Rituel brise (-10 degats)")
			return "Pas assez d'or ! Le rituel vous affaiblit, -10 degats 2 salles."
		"break_ritual":
			_give_gold(25)
			return "+25 or. Les runes s'eteignent."
		"nothing":
			return "Vous continuez votre route."
	return ""

func _on_continue() -> void:
	event_closed.emit()
	hide()
