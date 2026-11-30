class_name Upgrades
extends RefCounted
## Upgrade card pool. Titles and descriptions are player-facing Turkish text.
## `max` is the cap in the first stage; each later stage adds `step` more.

const POOL := [
	{"id": "fire_rate", "title": "Seri Atış", "desc": "Ateş hızı %20 artar", "icon": "res://assets/icons/fire_rate.png", "max": 8, "step": 2},
	{"id": "damage", "title": "Keskin Uç", "desc": "Hasar %25 artar", "icon": "res://assets/icons/damage.png", "max": 10, "step": 2},
	{"id": "move_speed", "title": "Kanatlı Çizme", "desc": "Hareket hızı %12 artar", "icon": "res://assets/icons/move_speed.png", "max": 5, "step": 1},
	{"id": "max_hp", "title": "Demir Yürek", "desc": "Azami can +25, 40 can yeniler", "icon": "res://assets/icons/max_hp.png", "max": 8, "step": 2},
	{"id": "multishot", "title": "Yelpaze Atış", "desc": "+1 ok, yelpaze şeklinde", "icon": "res://assets/icons/multishot.png", "max": 4, "step": 1},
	{"id": "pierce", "title": "Delen Ok", "desc": "Oklar bir düşman daha deler", "icon": "res://assets/icons/pierce.png", "max": 3, "step": 1},
	{"id": "crit", "title": "Keskin Göz", "desc": "%10 kritik şansı, kritik vuruş 2 kat hasar", "icon": "res://assets/icons/crit.png", "max": 5, "step": 1},
	{"id": "regen", "title": "Şifalı Ruh", "desc": "Saniyede 1 can yeniler", "icon": "res://assets/icons/regen.png", "max": 5, "step": 1},
	{"id": "magnet", "title": "Mıknatıs", "desc": "Toplama alanı %30 artar", "icon": "res://assets/icons/magnet.png", "max": 4, "step": 1},
	{"id": "orbit", "title": "Dönen Bıçaklar", "desc": "Etrafında dönen bir bıçak daha", "icon": "res://assets/icons/orbit.png", "max": 5, "step": 1},
	{"id": "explosive", "title": "Patlayan Ok", "desc": "Oklar çarpınca çevreye alan hasarı verir", "icon": "res://assets/icons/explosive.png", "max": 4, "step": 1},
]

## Uncapped cards that fill the hand once the pool runs dry, so a level-up
## always has something to offer.
const FALLBACK := [
	{"id": "heal", "title": "Şifa İksiri", "desc": "Canının yarısını yeniler", "icon": "res://assets/icons/max_hp.png"},
	{"id": "might", "title": "Kahramanlık", "desc": "Hasar %8 artar", "icon": "res://assets/icons/damage.png"},
	{"id": "vigor", "title": "Dayanıklılık", "desc": "Azami can +10", "icon": "res://assets/icons/max_hp.png"},
]


static func cap(u: Dictionary, cap_bonus: int) -> int:
	return u.max + cap_bonus * u.step


static func roll(count: int, taken: Dictionary, cap_bonus := 0) -> Array:
	var avail := []
	for u in POOL:
		if taken.get(u.id, 0) < cap(u, cap_bonus):
			avail.append(u)
	avail.shuffle()
	var hand := avail.slice(0, count)
	for f in FALLBACK:
		if hand.size() >= count:
			break
		hand.append(f)
	return hand
