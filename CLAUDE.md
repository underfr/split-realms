# Split Realms — Contexte projet pour Claude

## Concept
Roguelike 2D Godot 4 (GDScript). Le joueur traverse des salles générées procéduralement.
À la fin de chaque salle il choisit parmi 3 chemins. Inspiré Slay the Spire / Hades / Dead Cells.
Run de 10 salles. Objectif : boucle rejouable avec choix significatifs.

## Architecture

### Autoloads (singletons)
- `RunManager` (`scripts/RunManager.gd`) — état global du run : HP, or, historique, génération des choix, seed
- `GameData` (`scripts/GameData.gd`) — constantes partagées : enums, poids de salles, noms/icônes

### Scènes principales
- `scenes/Main.tscn` + `scripts/Main.gd` — scène de jeu principale, orchestre tout
- `scenes/TitleScreen.tscn` + `scripts/TitleScreen.gd` — écran titre
- `scenes/rooms/Room.tscn` + `scripts/Room.gd` — salle procédurale (génération tilemap, spawn ennemis)

### UI (tous des CanvasLayer)
- `scenes/ui/HUD.tscn` / `scripts/HUD.gd` — barre de vie, or, nom de salle (layer=10)
- `scenes/ui/ChoiceUI.tscn` / `scripts/ChoiceUI.gd` — choix de salle en fin de room
- `scenes/ui/ShopUI.tscn` / `scripts/ShopUI.gd` — boutique (layer=15)
- `scenes/ui/EventUI.tscn` / `scripts/EventUI.gd` — événement narratif (layer=15)
- `scenes/ui/EliteRewardUI.tscn` / `scripts/EliteRewardUI.gd` — récompense élite
- `scenes/ui/GameOver.tscn` / `scripts/GameOver.gd` — écran game over (layer=20)
- `scenes/ui/VictoryScreen.tscn` / `scripts/VictoryScreen.gd` — écran victoire

### Joueur
- `scenes/player/` + `scripts/Player.gd`

### Ennemis
- `scenes/enemies/` — Enemy (mêlée basique), Archer (distance), Tank (lent/résistant), EliteEnemy
- `scripts/BaseEnemy.gd` — classe de base héritée par tous les ennemis
- `scripts/Projectile.gd` — projectile de l'Archer

## Types de salles (`GameData.RoomType`)
| Enum    | Nom       | Icône |
|---------|-----------|-------|
| COMBAT  | Combat    | ⚔     |
| SHOP    | Boutique  | 💰    |
| EVENT   | Evenement | ❓    |
| ELITE   | Elite     | 👑    |

## Système de génération procédurale (Phase 3 — implémenté)

### Poids dynamiques par phase (`GameData.gd`)
- `ROOM_WEIGHTS_EARLY` (salles 0-2) : 65/28/7/0 (combat/shop/event/elite)
- `ROOM_WEIGHTS_MID`   (salles 3-6) : 50/25/18/7
- `ROOM_WEIGHTS_LATE`  (salles 7+)  : 38/20/22/20

### Anti-répétition
`_generate_choices()` dans `RunManager.gd` évite les 2 derniers types joués.

### Garantie shop
`SHOP_GUARANTEE_INTERVAL = 4` : si aucun shop depuis 4 salles, force une option shop.

### Seed
`RunManager.current_seed` (int). `start_run(seed)` pour run reproductible (seed=0 = aléatoire).
`RunManager.pending_seed` — seed transmise depuis TitleScreen avant changement de scène.
TitleScreen : LineEdit (chiffres uniquement) + bouton "?" pour générer une seed aléatoire.
La seed est affichée en GameOver et VictoryScreen pour permettre la reproduction.

## Boucle de jeu
```
TitleScreen → Main._ready() → RunManager.start_run() → _load_room()
  Room.setup(type) → [combat/shop/event/elite]
  room_finished signal → RunManager.complete_room() → choices_ready signal
  ChoiceUI.show_choices() → joueur choisit → RunManager.select_room()
  room_completed signal → _load_room() → ...
  Si room_number >= 10 → VictoryScreen
  Si player_hp <= 0 → GameOver
```

## Conventions
- GDScript strict typing partout (`var x: int`, `-> void`, etc.)
- Signals pour découpler les scènes (pas d'appels directs entre scènes enfants)
- `RunManager` et `GameData` sont des autoloads, accessibles globalement sans `$` ni `get_node`
- Les ennemis ont `player` et `astar` injectés après instantiation par `Room.gd`
- TileSet source ID 9 = `Dungeon_Tileset.png` (tuiles 16px, affichées à 32px)

## Système de debuffs temporaires (Phase 4)
`RunManager.active_debuffs` — tableau de `{type, value, rooms_left, label}`.
- `add_debuff(type, value, rooms, label)` — applique immédiatement les debuffs "maxhp"
- `get_attack_modifier()` / `get_speed_modifier()` — somme des debuffs actifs (valeurs négatives)
- `_tick_debuffs()` — appelé dans `complete_room()`, décrémente et expire les debuffs
- Player.gd : `maxi(1, BASE_ATTACK_DAMAGE + attack_bonus + get_attack_modifier())` et `maxf(60, speed)`
- HUD affiche les debuffs actifs en rouge avec salles restantes (DebuffsLabel)
- Types : `"attack"` | `"speed"` | `"maxhp"`

## Meta progression (Phase 5)
`SaveData` (autoload) — persistance dans `user://save.json`.
- `record_run(won)` → calcule âmes gagnées, sauvegarde stats, retourne le montant
- `buy_upgrade(id)` → déduit âmes, incrémente niveau, sauvegarde
- `get_upgrade_level(id)` → niveau actuel d'un upgrade
- Appliqué dans `RunManager.start_run()` : HP max, dégâts, vitesse, or, soin de départ
- `scenes/MetaScreen.tscn` + `scripts/MetaScreen.gd` — shop d'upgrades, accessible depuis GameOver/VictoryScreen
- Flow : fin de run → GameOver/Victory (affiche âmes) → "Progression" → MetaScreen → "Retour au menu" → TitleScreen

## Difficulté progressive (Phase 4)
`BaseEnemy.apply_difficulty(room_num)` — appelé par Room.gd après `add_child()`.
Scale HP et dégâts : `+12% par salle` (aussi appliqué à EliteEnemy).

## Système de reliques (Phase 7)
`RunManager.active_relics` — tableau de String IDs.
- `add_relic(id)` — ajoute et applique les effets immédiats (glass_cannon)
- `has_relic(id) -> bool` — vérifie si une relique est active
- `relic_on_kill()` — appelé dans Room.gd à chaque mort d'ennemi
- `relic_on_room_start()` — appelé dans Main.gd après fade-in
- `get_random_relic() -> Dictionary` — relique aléatoire non possédée
- 8 reliques dans `GameData.RELICS` : vampire, lucky_coin, regen, iron_will, glass_cannon, double_strike, gold_shield, phantom
- Obtenues : EliteRewardUI (3e carte relique), ShopUI ("Relique mystérieuse" 50or)
- Affichées dans HUD (icônes sous les stats)

## Boss Final (Phase 7)
- `GameData.RoomType.BOSS` — déclenché automatiquement salle 10 dans `RunManager.complete_room()`
- `scripts/BossEnemy.gd` / `scenes/enemies/BossEnemy.tscn` — 300 HP base, scaling réduit
- Phase 2 à 50% HP : vitesse +50%, dégâts +30%, flash enrage, label "PHASE 2 !"

## Audio (Phase 7)
`AudioManager` (autoload script) — charge depuis `assets/sounds/` par convention de nommage.
- `play_music(key)` / `stop_music(fade)` / `play_sfx(key)` / `set_music_volume(v)` / `set_sfx_volume(v)`
- Volumes sauvegardés dans SaveData. Voir `config.md` section "Audio".

## Menus & UX (Phase 7)
- `PauseMenu` (layer=25) — Échap : reprendre / options / quitter
- `OptionsMenu` (layer=30) — sliders volume, accessible depuis TitleScreen et PauseMenu
- `CreditsScreen` — scène accessible depuis TitleScreen
- `TutorialOverlay` (layer=35) — 1er lancement uniquement, contrôles ZQSD/Espace/Échap

## Phase 8 — Contenu étendu

### Compétences actives (sélectionnables dans CharacterSelect)
`RunManager.selected_skill` — ID de la compétence active choisie. 3 compétences par personnage dans `GameData.CHARACTERS[n]["skills"]`.
- Player.gd dispatch via `_dispatch_skill()` → `RunManager.selected_skill`
- Fallback sur la première compétence du personnage si vide
- `skill_cd` upgrade : -15% CD par niveau (max 2)
- `time_keeper` relique : -30% CD
- `echo_relic` : 25% double activation

### Reliques (80 total)
`GameData.RELICS` — 80 reliques catégorisées : Offensives / Défensives / Utilitaires / Synergies.
Effets actifs : swift_boots, turtle_shell, aegis, thorns_relic, stoneskin, second_wind, immortal_spirit, resilience_relic, relic_collector, sacrifice_relic, ancient_tome, holy_barrier, hoarder_spirit, alchemist_relic, merchant_guild, diplomat_relic, time_keeper, echo_relic, battle_bond, chaos_gem, lifesteal, headhunter, eclipse, last_stand, sniper_relic, relic_resonance, rampage_relic, berserker_relic, cursed_crown, demon_pact, blood_price, etc.

### Succès (100 total)
`GameData.ACHIEVEMENTS` — 100 succès en 13 catégories.
`AchievementManager.check_end_of_run(won)` — vérifie tous les succès en fin de run.
Nouvelles vérifications : kills_run, boss_5/10/25, damage_1000/5000/10000, no_hit_room, comeback, all_status, poison_run, speed_demon, tank_win, relics_5/8/10, gold_200, win_streak, skills_25/50/200, wins_by_char, endless_3/5/10, shop_3/5, souls_500/1000/5000, upgrades_5/10, achievements_10/25/50/75/90, etc.

### Upgrades méta (20 total)
`SaveData.UPGRADES` — 20 upgrades. Nouveaux : slow_start, skill_cd, boss_slayer_up, shop_discount, regen_passive, dodge, crit_power, deep_pockets.
Nouveau suivi dans SaveData : wins_by_char, wins_by_difficulty, consecutive_wins, total_gold_earned, total_events_completed, total_boss_kills, total_elite_kills, total_relics_collected, total_skills_used.

### Événements (35 total)
`EventUI.EVENTS` — 35 événements. 15 nouveaux : broken_statue, mirror_room, mushrooms, prisoner, forbidden_tome, enchanted_fountain, portal, guardian, wishing_well, feast, wandering_alchemist, ghost_duel, cursed_amulet, empty_throne, interrupted_ritual.

### Boutique améliorée
- `shop_discount` upgrade : -10% par niveau
- `merchant_guild` relique : -25% supplémentaire
- `diplomat_relic` : 4 articles au lieu de 3

## État actuel
- **Phase 1 ✅** — boucle de jeu MVP
- **Phase 2 ✅** — combat, ennemis (3 types), shop, events, élites
- **Phase 3 ✅** — génération procédurale améliorée (poids dynamiques, anti-repeat, garantie shop, seed)
- **Phase 4 ✅** — difficulté progressive, malus temporaires, 3 nouveaux events, HUD debuffs
- **Phase 5 ✅** — meta progression : SaveData, âmes, 5 upgrades permanents, MetaScreen
- **Phase 6 ✅** — polish : dégâts flottants, screen shake, vignette, flash joueur, pulse ennemis, HP bar fluide, ChoiceUI animé
- **Phase 7 ✅** — audio (AudioManager), boss final (salle 10, phase 2), reliques (8 types), PauseMenu, OptionsMenu, CreditsScreen, TutorialOverlay
- **Phase 8 ✅** — 100 succès, 20 upgrades méta, 80 reliques, 3 compétences/personnage sélectionnables, 35 événements, boutique améliorée

## Fichiers de référence
- `phase.txt` — roadmap détaillée avec statut de chaque tâche
- `config.md` — guide manuel pour configurer les tuiles et les UI dans l'éditeur Godot
- `README.md` — vision générale du projet
