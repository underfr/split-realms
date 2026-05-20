extends Node

const TILE_SIZE: int = 32

enum Status { POISON, SLOW, STUN }

const STATUS_COLORS: Dictionary = {
	Status.POISON: Color(0.5, 1.0, 0.4),
	Status.SLOW:   Color(0.4, 0.6, 1.0),
	Status.STUN:   Color(1.0, 1.0, 0.3),
}

enum RoomType { COMBAT, SHOP, EVENT, ELITE, BOSS, TREASURE }

const ROOM_WEIGHTS_EARLY: Dictionary = { RoomType.COMBAT:65, RoomType.SHOP:28, RoomType.EVENT:7,  RoomType.ELITE:0, RoomType.TREASURE:0 }
const ROOM_WEIGHTS_MID:   Dictionary = { RoomType.COMBAT:50, RoomType.SHOP:25, RoomType.EVENT:18, RoomType.ELITE:7, RoomType.TREASURE:0 }
const ROOM_WEIGHTS_LATE:  Dictionary = { RoomType.COMBAT:35, RoomType.SHOP:20, RoomType.EVENT:20, RoomType.ELITE:15, RoomType.TREASURE:10 }

const ROOM_NAMES: Dictionary = {
	RoomType.COMBAT:"Combat", RoomType.SHOP:"Boutique",
	RoomType.EVENT:"Evenement", RoomType.ELITE:"Elite", RoomType.BOSS:"Boss Final",
	RoomType.TREASURE:"Tresor",
}
const ROOM_ICONS: Dictionary = {
	RoomType.COMBAT:"⚔", RoomType.SHOP:"💰",
	RoomType.EVENT:"❓", RoomType.ELITE:"👑", RoomType.BOSS:"💀",
	RoomType.TREASURE:"💎",
}

const CHALLENGES: Array = [
	{"id":"no_shop",   "name":"Ascete",       "desc":"Gagner sans utiliser de boutique",         "reward":20, "icon":"🚫"},
	{"id":"full_hp",   "name":"Intouchable",  "desc":"Terminer avec plus de 75% de HP max",      "reward":25, "icon":"💪"},
	{"id":"no_relic",  "name":"Naturel",      "desc":"Gagner sans aucune relique",               "reward":35, "icon":"🌿"},
	{"id":"max_hp",    "name":"Colosse",      "desc":"Atteindre 250+ HP max en victoire",        "reward":20, "icon":"🗿"},
	{"id":"boss_fast", "name":"Chasseur",     "desc":"Vaincre le boss sans subir aucun degat",  "reward":30, "icon":"⚡"},
]

const STARTERS: Array = [
	{"id":"none",      "name":"Standard",   "desc":"Depart normal sans bonus",                        "icon":"⚔", "unlock":0},
	{"id":"assassin",  "name":"Assassin",   "desc":"+glass_cannon : +35 degats, -25 HP max",          "icon":"🗡", "unlock":0},
	{"id":"fortress",  "name":"Forteresse", "desc":"+turtle_shell +150 HP max, -40 vitesse",           "icon":"🏰", "unlock":3},
	{"id":"alchemist", "name":"Alchimiste", "desc":"+ancient_tome +poison_fangs +30% chance poison",   "icon":"⚗", "unlock":5},
]

# ── Reliques (80 total) ──────────────────────────────────────────────────────
const RELICS: Array = [
	# --- Offensives ---
	{"id":"vampire",       "name":"Soif de sang",     "icon":"🩸","desc":"+3 HP a chaque kill"},
	{"id":"double_strike", "name":"Double frappe",    "icon":"⚡","desc":"25% chance de frapper 2×"},
	{"id":"glass_cannon",  "name":"Canon de verre",   "icon":"💎","desc":"+35 degats, -25 HP max"},
	{"id":"fury",          "name":"Furie",             "icon":"😤","desc":"+3 degats par kill, max +30"},
	{"id":"executioner",   "name":"Bourreau",          "icon":"🪓","desc":"Degats ×3 sur ennemis < 20% HP"},
	{"id":"haste_relic",   "name":"Hate",              "icon":"⏩","desc":"Cooldown d'attaque -20%"},
	{"id":"berserker_relic","name":"Berserk",          "icon":"🔥","desc":"+5% degats par 10% HP manquants"},
	{"id":"headhunter",    "name":"Chasseur de tetes", "icon":"🎯","desc":"+20 degats contre elites et boss"},
	{"id":"poison_fangs",  "name":"Crocs venimeux",   "icon":"🐍","desc":"25% chance d'empoisonner a chaque coup"},
	{"id":"frost_blade",   "name":"Lame de givre",    "icon":"❄","desc":"20% chance de ralentir a chaque coup"},
	{"id":"chain_strike",  "name":"Frappe enchainee", "icon":"⛓","desc":"20% chance de toucher un ennemi proche (50% degats)"},
	{"id":"vorpal_edge",   "name":"Tranchant vorpal", "icon":"✂","desc":"3% chance de tuer instantanement (non-boss)"},
	{"id":"battle_fury",   "name":"Fureur de combat", "icon":"💢","desc":"Apres 5 hits sans etre touche, +40% degats jusqu'au prochain coup recu"},
	{"id":"knife_fan",     "name":"Eventail de lames","icon":"🗡","desc":"A chaque kill, inflige 5 degats a tous les ennemis proches"},
	{"id":"last_stand",    "name":"Dernier souffle",  "icon":"🫀","desc":"Degats ×2 quand HP < 25%"},
	{"id":"rampage_relic", "name":"Dechainement",     "icon":"🐉","desc":"+5 degats definitifs par boss tue ce run"},
	{"id":"bleeding_edge", "name":"Lame saignante",   "icon":"🩹","desc":"Les coups infligent un saignement (2 degats/s, 3s)"},
	{"id":"sniper_relic",  "name":"Precision",        "icon":"🏹","desc":"+40% degats quand HP = max"},
	{"id":"colossus_fist", "name":"Poing colosse",    "icon":"🦴","desc":"Inflige 25% des HP max de l'ennemi en bonus (max 40)"},
	{"id":"soul_reaper",   "name":"Faucheur d'ames",  "icon":"💀","desc":"+2 degats definitifs par elite/boss tue"},
	{"id":"fire_spirit",   "name":"Esprit du feu",    "icon":"🔥","desc":"15% chance de bruler l'ennemi (comme poison, 2s)"},
	{"id":"cleave_relic",  "name":"Couperet",         "icon":"🗡","desc":"L'attaque touche egalement les ennemis adjacents"},
	# --- Defensives ---
	{"id":"regen",         "name":"Regeneration",     "icon":"💚","desc":"+8 HP debut de salle si HP < 80%"},
	{"id":"iron_will",     "name":"Volonte de fer",   "icon":"🔱","desc":"Soigne 20 HP si HP ≤ 25 en debut de salle"},
	{"id":"gold_shield",   "name":"Bouclier d'or",    "icon":"🛡","desc":"Reduit tous les degats recus de 3"},
	{"id":"phantom",       "name":"Fantome",           "icon":"👻","desc":"15% d'esquive (annule les degats)"},
	{"id":"martyr",        "name":"Martyr",            "icon":"☩", "desc":"+5 HP a chaque degat recu"},
	{"id":"mirror",        "name":"Miroir",            "icon":"🔮","desc":"20% de chance de reflechir les degats"},
	{"id":"thorns_relic",  "name":"Epines",            "icon":"🌵","desc":"Renvoie 8 degats quand vous etes touche"},
	{"id":"resilience_relic","name":"Resilience",     "icon":"🏔","desc":"+5 HP max par salle completee"},
	{"id":"aegis",         "name":"Egide",             "icon":"🔰","desc":"Bloque le premier coup recu chaque salle"},
	{"id":"lifesteal",     "name":"Vol de vie",        "icon":"❤","desc":"8% des degats infliges restaures en HP"},
	{"id":"stoneskin",     "name":"Peau de pierre",   "icon":"🪨","desc":"Reduit tous les degats de 15%"},
	{"id":"endurance_relic","name":"Endurance",       "icon":"💪","desc":"+1 HP max par kill (max +30)"},
	{"id":"second_wind",   "name":"Second souffle",   "icon":"🌬","desc":"Quand HP ≤ 15 la 1ere fois, soigne 30 HP"},
	{"id":"holy_barrier",  "name":"Barriere sacree",  "icon":"✨","desc":"Commence chaque salle avec un bouclier de 15 HP"},
	{"id":"turtle_shell",  "name":"Carapace",         "icon":"🐢","desc":"-40 vitesse mais -40% degats recus"},
	{"id":"blessed_armor", "name":"Armure benie",     "icon":"🛡","desc":"-40% degats des elites et boss"},
	{"id":"guardian_relic","name":"Gardien",          "icon":"⚜","desc":"10% de chance de bloquer completement un coup"},
	{"id":"immortal_spirit","name":"Esprit immortel", "icon":"👼","desc":"Une fois par salle, survit un coup fatal avec 1 HP"},
	{"id":"soul_link",     "name":"Lien d'ame",       "icon":"🔗","desc":"+3 HP par kill"},
	{"id":"regeneration_relic","name":"Regen. active","icon":"💉","desc":"+3 HP au debut de chaque salle (en plus des autres effets)"},
	{"id":"lifedrain",     "name":"Drain de vie",     "icon":"🕸","desc":"5% de chance de voler 10 HP a l'ennemi au contact"},
	# --- Utilitaires ---
	{"id":"lucky_coin",    "name":"Piece chanceuse",  "icon":"🪙","desc":"+2 or a chaque kill"},
	{"id":"fortune",       "name":"Fortune",           "icon":"🍀","desc":"+4 or a chaque kill"},
	{"id":"adrenaline",    "name":"Adrenaline",        "icon":"💉","desc":"Vitesse +50% si HP < 50%"},
	{"id":"soul_harvest",  "name":"Moisson d'ames",   "icon":"💫","desc":"+1 ame bonus par kill en fin de run"},
	{"id":"merchant_guild","name":"Guilde du marchand","icon":"🏪","desc":"Items de boutique -25%"},
	{"id":"treasure_map",  "name":"Carte au tresor",  "icon":"🗺","desc":"+25% or des salles"},
	{"id":"sage_wisdom",   "name":"Sagesse du sage",  "icon":"📚","desc":"+3 ames par salle completee"},
	{"id":"swift_boots",   "name":"Bottes vives",     "icon":"👟","desc":"+60 vitesse permanent"},
	{"id":"time_keeper",   "name":"Maitre du temps",  "icon":"⏱","desc":"Cooldown de competence -30%"},
	{"id":"relic_collector","name":"Reliquaire",      "icon":"🎁","desc":"+5 HP max par relique possedee"},
	{"id":"gambler_spirit","name":"Esprit du joueur", "icon":"🎲","desc":"40% chance ×2 or, 20% chance ÷2 or a chaque kill"},
	{"id":"alchemist_relic","name":"Alchimiste",      "icon":"⚗","desc":"Or excedentaire (>40) converti en HP en fin de salle"},
	{"id":"hoarder_spirit","name":"Thesauriseur",     "icon":"💰","desc":"+1 or par relique possedee en debut de salle"},
	{"id":"enchanter_relic","name":"Enchanteur",      "icon":"🌟","desc":"Duree des effets de statut +100%"},
	{"id":"multiplier_relic","name":"Multiplicateur", "icon":"✖","desc":"+3 or a chaque prise d'or"},
	{"id":"diplomat_relic","name":"Diplomate",        "icon":"🤝","desc":"La boutique presente 4 articles au lieu de 3"},
	{"id":"lucky_star",    "name":"Etoile chanceuse", "icon":"⭐","desc":"+15% chance de trouver une relique dans les evenements"},
	{"id":"pathfinder",    "name":"Eclaireur",        "icon":"🧭","desc":"+30 vitesse et +1 choix de salle bonus"},
	# --- Synergies/Speciales ---
	{"id":"relic_resonance","name":"Resonance",       "icon":"🔔","desc":"+3 degats par relique possedee"},
	{"id":"demon_pact",    "name":"Pacte demoniaque", "icon":"😈","desc":"Degats ×2 mais +50% degats recus"},
	{"id":"ancient_tome",  "name":"Tome ancien",      "icon":"📖","desc":"Buff aleatoire au debut de chaque salle"},
	{"id":"chaos_gem",     "name":"Gemme du chaos",   "icon":"💠","desc":"Effet aleatoire a chaque kill"},
	{"id":"blood_price",   "name":"Prix du sang",     "icon":"🔪","desc":"Attaquer coute 2 HP mais degats +100%"},
	{"id":"echo_relic",    "name":"Echo",             "icon":"〰","desc":"25% chance que la competence se declenche 2 fois"},
	{"id":"temporal_crystal","name":"Cristal temporel","icon":"🕐","desc":"Les buffs durent 1 salle de plus"},
	{"id":"sacrifice_relic","name":"Sacrifice",       "icon":"🗿","desc":"Au debut de chaque salle, perd 20 HP, gagne 18 or"},
	{"id":"omega_stone",   "name":"Pierre Omega",     "icon":"♾","desc":"A chaque kill, copie aleatoirement l'effet d'une relique possedee"},
	{"id":"cursed_crown",  "name":"Couronne maudite", "icon":"👑","desc":"Ennemis +60% HP, vous +60% degats"},
	{"id":"battle_bond",   "name":"Lien de combat",   "icon":"🤜","desc":"+5 HP a chaque utilisation de competence"},
	{"id":"eclipse",       "name":"Eclipse",          "icon":"🌑","desc":"+30% degats dans les salles avec 5+ ennemis"},
	{"id":"phoenix_ash",   "name":"Cendres du Phenix","icon":"🦅","desc":"Apres une resurrection, +50% degats 1 salle"},
	{"id":"volatile_relic","name":"Instable",         "icon":"💥","desc":"5% chance que l'attaque explose (AoE 80px, ×1.5 degats)"},
	{"id":"omega_heart",   "name":"Coeur Omega",       "icon":"❤","desc":"HP max = 200% mais vitesse de soin ÷2"},
	{"id":"blessing_relic","name":"Benediction",      "icon":"🌈","desc":"Toutes les stats +10% (HP max, vitesse, degats)"},
]

# ── Personnages jouables ──────────────────────────────────────────────────────
const CHARACTERS: Array = [
	{
		"id": "warrior", "name": "Guerrier", "icon": "⚔",
		"desc": "Equilibre. Attaque en melee.",
		"base_hp": 100, "base_speed": 200, "base_attack": 25,
		"attack_range": 60.0, "attack_cooldown": 0.5,
		"sprite_folder": "res://assets/sprites/Units/Blue Units/Warrior/",
		"sprite_prefix": "Warrior", "sprite_frames": {"idle":8,"run":6,"attack":4},
		"sprite_width": 192, "sprite_scale": 0.5,
		"unlock_condition": "",
		"skills": [
			{"id":"warrior_charge",    "name":"Charge",        "icon":"💨","desc":"Dash rapide, invincible 0.3s",                 "cooldown":8.0},
			{"id":"warrior_warcry",    "name":"Cri de guerre", "icon":"📣","desc":"+30 degats pendant 2 salles",                  "cooldown":10.0},
			{"id":"warrior_whirlwind", "name":"Tourbillon",    "icon":"🌀","desc":"Frappe tous les ennemis dans un rayon de 90px", "cooldown":12.0},
		],
	},
	{
		"id": "archer", "name": "Archer", "icon": "🏹",
		"desc": "Mobile et a distance.",
		"base_hp": 70, "base_speed": 230, "base_attack": 16,
		"attack_range": 260.0, "attack_cooldown": 0.4,
		"sprite_folder": "res://assets/sprites/Units/Red Units/Archer/",
		"sprite_prefix": "Archer", "sprite_frames": {"idle":6,"run":4,"attack":8},
		"sprite_attack_suffix": "_Shoot.png",
		"sprite_width": 192, "sprite_scale": 0.5,
		"unlock_condition": "total_enemies_killed >= 50",
		"skills": [
			{"id":"archer_volley",  "name":"Volee",          "icon":"🏹","desc":"Tire 3 fleches en eventail",                 "cooldown":6.0},
			{"id":"archer_pierce",  "name":"Tir perforant",  "icon":"➡","desc":"Fleche qui traverse tous les ennemis",       "cooldown":5.0},
			{"id":"archer_rain",    "name":"Pluie de fleches","icon":"🌧","desc":"8 fleches projetees en cercle autour de vous","cooldown":10.0},
		],
	},
	{
		"id": "mage", "name": "Mage", "icon": "🔮",
		"desc": "Puissant AoE.",
		"base_hp": 80, "base_speed": 160, "base_attack": 35,
		"attack_range": 90.0, "attack_cooldown": 1.0,
		"sprite_folder": "res://assets/sprites/Units/Blue Units/Monk/",
		"sprite_prefix": "", "sprite_frames": {"idle":6,"run":4,"attack":11},
		"sprite_anim_files": {"idle":"Idle.png","run":"Run.png","attack":"Heal.png"},
		"sprite_attack_fps": 20.0,
		"sprite_width": 192, "sprite_scale": 0.5,
		"unlock_condition": "total_wins >= 3",
		"skills": [
			{"id":"mage_nova",    "name":"Nova",              "icon":"💥","desc":"Grande explosion magique autour de vous",       "cooldown":10.0},
			{"id":"mage_bolt",    "name":"Eclair arcanique",  "icon":"⚡","desc":"Projectile unique infligeant 3× les degats",    "cooldown":7.0},
			{"id":"mage_freeze",  "name":"Gel",               "icon":"🧊","desc":"Etourdit tous les ennemis proches pendant 2s",  "cooldown":12.0},
		],
	},
	{
		"id": "tank", "name": "Paladin", "icon": "🛡",
		"desc": "Tres resistant, lent.",
		"base_hp": 160, "base_speed": 140, "base_attack": 30,
		"attack_range": 55.0, "attack_cooldown": 1.1,
		"sprite_folder": "res://assets/sprites/Units/Black Units/Warrior/",
		"sprite_prefix": "Warrior", "sprite_frames": {"idle":8,"run":6,"attack":4},
		"sprite_width": 192, "sprite_scale": 0.5,
		"unlock_condition": "total_runs >= 5",
		"skills": [
			{"id":"tank_bash",    "name":"Frappe de bouclier","icon":"🛡","desc":"Etourdit les ennemis proches (1.5s) + degats",  "cooldown":12.0},
			{"id":"tank_divine",  "name":"Bouclier divin",    "icon":"✨","desc":"Invincible 2s et regenere 20 HP",                "cooldown":15.0},
			{"id":"tank_provoke", "name":"Provocation",       "icon":"😡","desc":"Attire tous les ennemis + gagne 3 HP par ennemi proche","cooldown":10.0},
		],
	},
]

# ── Succes (100 total) ────────────────────────────────────────────────────────
const ACHIEVEMENTS: Array = [
	# Deblocage personnages
	{"id":"first_win",      "name":"Premiere victoire",  "icon":"🏆","desc":"Terminer un run victorieusement",              "reward_souls":5,  "unlock":""},
	{"id":"archer_unlock",  "name":"L'Archer",           "icon":"🏹","desc":"Tuer 50 ennemis au total",                     "reward_souls":0,  "unlock":"archer"},
	{"id":"mage_unlock",    "name":"L'Arcane",           "icon":"🔮","desc":"Completer 3 runs gagnants",                    "reward_souls":0,  "unlock":"mage"},
	{"id":"tank_unlock",    "name":"Le Paladin",         "icon":"🛡","desc":"Completer 5 runs",                             "reward_souls":0,  "unlock":"tank"},
	{"id":"all_chars_win",  "name":"Maitre des classes", "icon":"🌟","desc":"Gagner avec les 4 personnages",                "reward_souls":30, "unlock":""},
	# Runs / Victoires
	{"id":"veteran",        "name":"Veteran",            "icon":"🗡","desc":"Completer 10 runs",                            "reward_souls":15, "unlock":""},
	{"id":"experienced",    "name":"Experimente",        "icon":"📜","desc":"Completer 25 runs",                            "reward_souls":20, "unlock":""},
	{"id":"seasoned",       "name":"Aguerri",            "icon":"🗺","desc":"Completer 50 runs",                            "reward_souls":30, "unlock":""},
	{"id":"legend_runner",  "name":"Legende",            "icon":"👑","desc":"Completer 100 runs",                           "reward_souls":50, "unlock":""},
	{"id":"wins_5",         "name":"Conquerant",         "icon":"🥇","desc":"Gagner 5 runs",                                "reward_souls":10, "unlock":""},
	{"id":"wins_10",        "name":"Champion",           "icon":"🏅","desc":"Gagner 10 runs",                               "reward_souls":20, "unlock":""},
	{"id":"wins_25",        "name":"Heros",              "icon":"⚔","desc":"Gagner 25 runs",                                "reward_souls":35, "unlock":""},
	{"id":"wins_50",        "name":"Demi-dieu",          "icon":"🌠","desc":"Gagner 50 runs",                               "reward_souls":60, "unlock":""},
	{"id":"win_streak_3",   "name":"En serie",           "icon":"🔥","desc":"Gagner 3 runs consecutifs",                    "reward_souls":20, "unlock":""},
	{"id":"win_streak_5",   "name":"Inarretable",        "icon":"⚡","desc":"Gagner 5 runs consecutifs",                    "reward_souls":40, "unlock":""},
	# Kills
	{"id":"kills_100",      "name":"Guerrier",           "icon":"⚔","desc":"Tuer 100 ennemis au total",                    "reward_souls":5,  "unlock":""},
	{"id":"kills_500",      "name":"Exterminateur",      "icon":"💀","desc":"Tuer 500 ennemis au total",                   "reward_souls":10, "unlock":""},
	{"id":"kills_1000",     "name":"Fleau",              "icon":"☠","desc":"Tuer 1 000 ennemis au total",                  "reward_souls":20, "unlock":""},
	{"id":"kills_5000",     "name":"Devastateur",        "icon":"🌋","desc":"Tuer 5 000 ennemis au total",                  "reward_souls":40, "unlock":""},
	{"id":"kills_10000",    "name":"Apocalypse",         "icon":"🔱","desc":"Tuer 10 000 ennemis au total",                 "reward_souls":80, "unlock":""},
	{"id":"kills_run_50",   "name":"Efficace",           "icon":"🎯","desc":"Tuer 50 ennemis en un run",                   "reward_souls":5,  "unlock":""},
	{"id":"kills_run_100",  "name":"Carnage",            "icon":"💥","desc":"Tuer 100 ennemis en un run",                  "reward_souls":15, "unlock":""},
	{"id":"kills_run_200",  "name":"Massacre",           "icon":"🔥","desc":"Tuer 200 ennemis en un run",                  "reward_souls":30, "unlock":""},
	# Boss / Elites
	{"id":"boss_slayer",    "name":"Tueur de Boss",      "icon":"💀","desc":"Vaincre le Boss Final",                        "reward_souls":20, "unlock":""},
	{"id":"boss_5",         "name":"Chasseur de titans", "icon":"🐉","desc":"Vaincre 5 boss au total",                      "reward_souls":15, "unlock":""},
	{"id":"boss_10",        "name":"Briseur de titans",  "icon":"⚡","desc":"Vaincre 10 boss au total",                     "reward_souls":25, "unlock":""},
	{"id":"boss_25",        "name":"Tueur legendaire",   "icon":"🌟","desc":"Vaincre 25 boss au total",                     "reward_souls":50, "unlock":""},
	{"id":"boss_no_damage", "name":"Intouchable",        "icon":"🌀","desc":"Vaincre le boss sans prendre de degats",       "reward_souls":30, "unlock":""},
	{"id":"boss_low_hp",    "name":"Par les crocs",      "icon":"🩸","desc":"Vaincre le boss avec ≤ 10 HP restants",        "reward_souls":25, "unlock":""},
	{"id":"elite_kills_10", "name":"Chasseur d'elites",  "icon":"👑","desc":"Vaincre 10 elites au total",                   "reward_souls":10, "unlock":""},
	{"id":"elite_kills_50", "name":"Dompteur d'elites",  "icon":"💎","desc":"Vaincre 50 elites au total",                   "reward_souls":25, "unlock":""},
	# Combat / Degats
	{"id":"berserker",      "name":"Berserker",          "icon":"🔥","desc":"Infliger 500 degats en un run",                "reward_souls":10, "unlock":""},
	{"id":"damage_1000",    "name":"Destructeur",        "icon":"💥","desc":"Infliger 1 000 degats en un run",              "reward_souls":15, "unlock":""},
	{"id":"damage_5000",    "name":"Devastateur",        "icon":"🌋","desc":"Infliger 5 000 degats en un run",              "reward_souls":25, "unlock":""},
	{"id":"damage_10000",   "name":"Dieu de la guerre",  "icon":"⚡","desc":"Infliger 10 000 degats en un run",             "reward_souls":50, "unlock":""},
	{"id":"total_dmg_100k", "name":"Centurion",          "icon":"🗡","desc":"Infliger 100 000 degats au total",             "reward_souls":40, "unlock":""},
	{"id":"total_dmg_500k", "name":"Titan",              "icon":"🔱","desc":"Infliger 500 000 degats au total",             "reward_souls":100,"unlock":""},
	{"id":"no_hit_room",    "name":"Ombre",              "icon":"👤","desc":"Terminer une salle combat sans prendre de degats","reward_souls":10,"unlock":""},
	{"id":"no_hit_boss",    "name":"Fantome",            "icon":"👻","desc":"Vaincre le boss sans prendre de degats",       "reward_souls":30, "unlock":""},
	{"id":"comeback",       "name":"Retour aux affaires","icon":"💪","desc":"Gagner un run apres etre tombe a ≤ 5 HP",       "reward_souls":20, "unlock":""},
	{"id":"all_status",     "name":"Maitre des statuts", "icon":"☠","desc":"Appliquer poison, lenteur et etourdissement en un run","reward_souls":15,"unlock":""},
	{"id":"full_hp_win",    "name":"Sans une egratignure","icon":"❤","desc":"Gagner un run avec HP max",                    "reward_souls":25, "unlock":""},
	# Collection
	{"id":"collector",      "name":"Collectionneur",     "icon":"✨","desc":"Posseder 3 reliques dans un run",              "reward_souls":10, "unlock":""},
	{"id":"relics_5",       "name":"Reliquaire",         "icon":"🎁","desc":"Posseder 5 reliques dans un run",              "reward_souls":15, "unlock":""},
	{"id":"relics_8",       "name":"Archiviste",         "icon":"📦","desc":"Posseder 8 reliques dans un run",              "reward_souls":25, "unlock":""},
	{"id":"relics_10",      "name":"Maitre des reliques","icon":"🔮","desc":"Posseder 10+ reliques dans un run",            "reward_souls":40, "unlock":""},
	{"id":"total_relics_20","name":"Chasseur de tresors","icon":"💫","desc":"Collecter 20 reliques au total",               "reward_souls":15, "unlock":""},
	{"id":"total_relics_100","name":"Antiquaire",        "icon":"🏛","desc":"Collecter 100 reliques au total",              "reward_souls":50, "unlock":""},
	{"id":"miser",          "name":"Thesauriseur",       "icon":"💰","desc":"Finir un run avec ≥ 100 or",                   "reward_souls":5,  "unlock":""},
	{"id":"gold_200",       "name":"Riche",              "icon":"💎","desc":"Finir un run avec ≥ 200 or",                   "reward_souls":15, "unlock":""},
	{"id":"gold_earned_1k", "name":"Financier",          "icon":"🪙","desc":"Gagner 1 000 or au total",                    "reward_souls":10, "unlock":""},
	{"id":"gold_earned_10k","name":"Magnat",             "icon":"🏦","desc":"Gagner 10 000 or au total",                   "reward_souls":30, "unlock":""},
	# Difficulte
	{"id":"no_shop",        "name":"Diplomate",          "icon":"🕊","desc":"Gagner sans acheter en boutique",              "reward_souls":15, "unlock":""},
	{"id":"win_hard",       "name":"Difficile par nature","icon":"⚡","desc":"Gagner en difficulte Difficile",              "reward_souls":25, "unlock":""},
	{"id":"win_nightmare",  "name":"Cauchemar vivant",   "icon":"😱","desc":"Gagner en difficulte Cauchemar",              "reward_souls":50, "unlock":""},
	{"id":"win_easy",       "name":"Apprenti",           "icon":"🌱","desc":"Gagner en difficulte Facile",                  "reward_souls":5,  "unlock":""},
	{"id":"no_relics",      "name":"Pur acier",          "icon":"⚔","desc":"Gagner sans aucune relique",                   "reward_souls":30, "unlock":""},
	{"id":"win_no_upgrades","name":"Partant de zero",    "icon":"0️⃣","desc":"Gagner sans aucun upgrade meta",             "reward_souls":35, "unlock":""},
	# Competences
	{"id":"skills_50",      "name":"Adepte",             "icon":"✨","desc":"Utiliser 50 competences actives au total",     "reward_souls":10, "unlock":""},
	{"id":"skills_200",     "name":"Expert",             "icon":"⚡","desc":"Utiliser 200 competences actives au total",    "reward_souls":20, "unlock":""},
	{"id":"skill_master",   "name":"Maitre des arts",    "icon":"🌟","desc":"Utiliser 500 competences actives au total",    "reward_souls":40, "unlock":""},
	{"id":"skill_10_run",   "name":"Actif",              "icon":"💫","desc":"Utiliser 10 competences en un run",            "reward_souls":5,  "unlock":""},
	{"id":"skill_25_run",   "name":"Hyperactif",         "icon":"🔥","desc":"Utiliser 25 competences en un run",            "reward_souls":15, "unlock":""},
	# Victoires par personnage
	{"id":"warrior_10",     "name":"Guerrier de sang",   "icon":"⚔","desc":"Gagner 10 fois avec le Guerrier",              "reward_souls":20, "unlock":""},
	{"id":"archer_10",      "name":"Maitre archer",      "icon":"🏹","desc":"Gagner 10 fois avec l'Archer",                 "reward_souls":20, "unlock":""},
	{"id":"mage_10",        "name":"Archimage",          "icon":"🔮","desc":"Gagner 10 fois avec le Mage",                  "reward_souls":20, "unlock":""},
	{"id":"tank_10",        "name":"Grand Paladin",      "icon":"🛡","desc":"Gagner 10 fois avec le Paladin",               "reward_souls":20, "unlock":""},
	# Mode sans fin
	{"id":"endless_3",      "name":"Interminable",       "icon":"♾","desc":"Vaincre 3 boss en mode sans fin",              "reward_souls":25, "unlock":""},
	{"id":"endless_5",      "name":"Eternel",            "icon":"🌌","desc":"Vaincre 5 boss en mode sans fin",              "reward_souls":50, "unlock":""},
	{"id":"endless_10",     "name":"Immortel",           "icon":"✨","desc":"Vaincre 10 boss en mode sans fin",             "reward_souls":100,"unlock":""},
	# Exploration
	{"id":"all_rooms",      "name":"Explorateur",        "icon":"🗺","desc":"Visiter les 4 types de salles en un run",      "reward_souls":5,  "unlock":""},
	{"id":"event_10",       "name":"Curieux",            "icon":"❓","desc":"Completer 10 evenements au total",             "reward_souls":5,  "unlock":""},
	{"id":"event_50",       "name":"Aventurier",         "icon":"🗺","desc":"Completer 50 evenements au total",             "reward_souls":15, "unlock":""},
	{"id":"event_100",      "name":"Voyageur",           "icon":"🌍","desc":"Completer 100 evenements au total",            "reward_souls":30, "unlock":""},
	{"id":"shop_3",         "name":"Client fidele",      "icon":"🏪","desc":"Acheter 3 items en boutique en un run",        "reward_souls":5,  "unlock":""},
	{"id":"shop_run_5",     "name":"Depensier",          "icon":"💸","desc":"Acheter 5 items en boutique en un run",        "reward_souls":15, "unlock":""},
	# Meta
	{"id":"souls_100",      "name":"Faucheuse",          "icon":"💫","desc":"Accumuler 100 ames au total",                  "reward_souls":5,  "unlock":""},
	{"id":"souls_500",      "name":"Moissonneure",       "icon":"🌾","desc":"Accumuler 500 ames au total",                  "reward_souls":10, "unlock":""},
	{"id":"souls_1000",     "name":"Dame des ames",      "icon":"⭐","desc":"Accumuler 1 000 ames au total",               "reward_souls":20, "unlock":""},
	{"id":"souls_5000",     "name":"Reine des ames",     "icon":"👸","desc":"Accumuler 5 000 ames au total",               "reward_souls":50, "unlock":""},
	{"id":"upgrades_5",     "name":"Ameliore",           "icon":"🔧","desc":"Debloquer 5 upgrades meta",                   "reward_souls":10, "unlock":""},
	{"id":"upgrades_10",    "name":"Optimise",           "icon":"⚙","desc":"Debloquer 10 upgrades meta",                  "reward_souls":20, "unlock":""},
	{"id":"achievements_10","name":"Chasseur",           "icon":"🏅","desc":"Debloquer 10 succes",                         "reward_souls":5,  "unlock":""},
	{"id":"achievements_25","name":"Collectionneur++",   "icon":"🎖","desc":"Debloquer 25 succes",                         "reward_souls":15, "unlock":""},
	{"id":"achievements_50","name":"Acheveur",           "icon":"🏆","desc":"Debloquer 50 succes",                         "reward_souls":30, "unlock":""},
	{"id":"achievements_75","name":"Perfectionniste",    "icon":"💯","desc":"Debloquer 75 succes",                         "reward_souls":60, "unlock":""},
	# Speciaux / Fun
	{"id":"survivor",       "name":"Survivant",          "icon":"💪","desc":"Entrer dans la salle du boss avec ≤ 25 HP",   "reward_souls":10, "unlock":""},
	{"id":"glass_cannon_win","name":"Verre trempe",      "icon":"💎","desc":"Gagner avec la relique Canon de verre",        "reward_souls":20, "unlock":""},
	{"id":"blood_price_win","name":"Prix du sang paye",  "icon":"🔪","desc":"Gagner avec la relique Prix du sang",          "reward_souls":25, "unlock":""},
	{"id":"demon_pact_win", "name":"Deal avec le diable","icon":"😈","desc":"Gagner avec la relique Pacte demoniaque",      "reward_souls":30, "unlock":""},
	{"id":"poison_run",     "name":"Empoisonneur",       "icon":"🐍","desc":"Empoisonner 10 ennemis en un run",            "reward_souls":10, "unlock":""},
	{"id":"speed_demon",    "name":"Demon de vitesse",   "icon":"💨","desc":"Terminer un run avec ≥ 300 de vitesse",        "reward_souls":15, "unlock":""},
	{"id":"tank_win",       "name":"Forteresse",         "icon":"🏰","desc":"Gagner avec ≥ 200 HP max",                    "reward_souls":15, "unlock":""},
	{"id":"relics_combo",   "name":"Synergie",           "icon":"🔗","desc":"Posseder Resonance + Furie + Vampire en meme temps","reward_souls":35,"unlock":""},
	{"id":"never_debuffed", "name":"Sans entrave",       "icon":"🕊","desc":"Gagner un run sans jamais avoir de debuffs",   "reward_souls":25, "unlock":""},
	{"id":"completionist",  "name":"Completionniste",    "icon":"🌈","desc":"Debloquer 90 succes",                         "reward_souls":200,"unlock":""},
]
