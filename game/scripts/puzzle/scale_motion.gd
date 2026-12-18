class_name ScaleMotion
extends RefCounted

## Lauf N12, Strang B5: Die Bewegung der Waage. Beide Schalen, die Fracht (Echo, Block, Brocken) und Inky
## fahren zusammen `TIME` (0,35 s), weich abgebremst mit einem kleinen Nachschwingen (Tween.TRANS_BACK,
## ca. 10 % über das Ziel und zurück). Die Waage beginnt erst, wenn das Echo gelandet ist (Reihenfolge:
## LevelAnimator, Lauf T7); hier steht nur, wie sie sich bewegt. Bei „Bewegung reduzieren“ gleiche Dauer,
## aber ohne Nachschwingen (weiches Abbremsen).

const TIME := 0.35

static func reduced() -> bool:
	return bool(GameState.setting("reduce_motion"))

static func trans() -> Tween.TransitionType:
	return Tween.TRANS_SINE if reduced() else Tween.TRANS_BACK

static func ease_type() -> Tween.EaseType:
	return Tween.EASE_OUT
