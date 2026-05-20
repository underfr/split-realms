# 🎮 Roguelike Procedural Path Game

## 🧠 Concept

Ce projet est un jeu roguelike 2D développé avec Godot.

Le joueur progresse à travers une série de salles générées procéduralement.
À la fin de chaque salle, il doit choisir entre plusieurs chemins qui influencent directement la suite de la partie.

Chaque run est unique.

---

## 🔁 Boucle de jeu

1. Le joueur entre dans une salle
2. Il complète l'objectif (combat, événement, etc.)
3. Un menu de choix apparaît avec plusieurs chemins
4. Le joueur sélectionne une option
5. Une nouvelle salle est générée
6. Répéter jusqu'à la fin de la run

---

## 🧭 Système de progression procédural

À chaque fin de salle, le joueur se voit proposer 3 choix aléatoires parmi :

* ⚔️ Combat
* 💰 Boutique
* ❓ Événement
* 👑 Elite (rare)

Le système prend en compte :

* Les probabilités de chaque type de salle
* L'historique des choix pour éviter la répétition
* La progression du joueur

---

## 🏗️ Architecture du projet

### Scènes principales

* `Player` : gestion du joueur (mouvement, combat, stats)
* `Room` : salle actuelle
* `RunManager` : gère la progression globale
* `ChoiceUI` : interface de sélection des chemins

---

## ⚙️ Génération procédurale

Le système génère dynamiquement les choix de progression :

* Sélection aléatoire pondérée
* Adaptation en fonction du run
* Possibilité d'ajouter une seed pour reproductibilité

---

## ⚔️ Gameplay

### Combat

* Système de vie
* Ennemis avec comportements simples
* Attaques du joueur

### Événements

* Choix narratifs
* Effets positifs ou négatifs

### Boutique

* Achat d'améliorations
* Gestion de ressources

---

## 🧬 Système d'amélioration

Pendant une run :

* Buffs temporaires
* Modificateurs de gameplay

Entre les runs :

* Déblocage de contenu
* Progression permanente

---

## 🎯 Objectifs du projet

* Créer un roguelike rejouable
* Offrir des choix significatifs au joueur
* Générer une progression dynamique
* Garder une structure simple mais extensible

---

## 🚀 Roadmap

### MVP

* Boucle de jeu fonctionnelle
* Choix procéduraux simples

### Version intermédiaire

* Plusieurs types de salles
* Système de combat

### Version avancée

* Meta progression
* Variété d'événements
* Équilibrage

---

## 🛠️ Technologies

* Godot Engine
* GDScript

---

## 📌 Notes

Le projet est conçu pour évoluer progressivement :
commencer simple, puis ajouter de la complexité étape par étape.

---

## 💡 Inspirations

* Slay the Spire
* Hades
* Dead Cells

---

## 📄 Licence

Projet open-source

---
