# Difficulty.gd — Autoload. Niveau choisi avant chaque session (défaut : TRÈS FACILE).
extends Node

const NAMES := ["TRÈS FACILE", "FACILE", "NORMAL", "DIFFICILE", "ORIGINAL"]
const DAMAGE := [0.2, 0.35, 0.6, 0.85, 1.0]      # dégâts subis par le joueur
const ERROR := [2.5, 1.7, 1.25, 1.0, 1.0]        # multiplicateur d'imprécision des bots
const REACTION := [0.5, 0.3, 0.15, 0.05, 0.0]    # secondes ajoutées au temps de réaction
const ATTACKERS := [2, 3, 4, 5, 5]               # bots attaquants

var level := 0


func damage_mult() -> float:
	return DAMAGE[level]


func error_mult() -> float:
	return ERROR[level]


func reaction_delay() -> float:
	return REACTION[level]


func attackers() -> int:
	return ATTACKERS[level]


func summary() -> String:
	return "Attaquants : %d   |   Dégâts subis : ×%.2f   |   Précision des bots : ×%.2f" % [ATTACKERS[level], DAMAGE[level], 1.0 / ERROR[level]]