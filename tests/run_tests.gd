extends Node
## Headless unit tests, run as a scene so autoloads exist. From the repo root:
##   godot --headless --path . res://tests/run_tests.tscn
## Exits with code 1 if any check fails.

const TEST_SAVE := "user://test_save.cfg"

var _failed := 0
var _checks := 0


func _ready() -> void:
	for t in [
		"test_campaign_defaults", "test_campaign_complete", "test_campaign_corrupt_save",
		"test_roll_never_empty", "test_cap_bonus", "test_wave_size",
		"test_kind_unlocks", "test_pick_kind_order", "test_stage_mix", "test_late_scaling",
		"test_boss_rules", "test_endless_ease", "test_stats_panel", "test_floating_text_cap", "test_settings", "test_fx_cap", "test_start_levels", "test_shop", "test_story_data", "test_dialogue", "test_every_card_applies", "test_every_card_has_icon", "test_every_card_is_dealt", "test_crit_roll",
	]:
		Campaign.save_path = TEST_SAVE
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
		call(t)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	print("%d checks, %d failed" % [_checks, _failed])
	get_tree().quit(1 if _failed else 0)


func check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failed += 1
		printerr("FAIL: " + what)


func test_campaign_defaults() -> void:
	check(Campaign.unlocked() == 1, "fresh save unlocks stage 1 only")


func test_campaign_complete() -> void:
	Campaign.complete(0)
	check(Campaign.unlocked() == 2, "clearing stage 1 unlocks stage 2")
	check(Campaign.is_completed(0), "stage 1 marked completed")
	Campaign.complete(Campaign.count() - 1)
	check(Campaign.unlocked() == Campaign.count(), "clearing the last stage caps unlocks")
	Campaign.complete(0)
	check(Campaign.unlocked() == Campaign.count(), "replaying stage 1 does not lower unlocks")
	Campaign.reset()
	check(Campaign.unlocked() == 1, "reset locks everything again")


func test_campaign_corrupt_save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("campaign", "unlocked", "abc")
	cfg.save(TEST_SAVE)
	check(Campaign.unlocked() == 1, "bad unlocked value falls back to 1")


func test_roll_never_empty() -> void:
	var taken := {}
	for u in Upgrades.POOL:
		taken[u.id] = u.max
	var hand := Upgrades.roll(3, taken, 0)
	check(hand.size() == 3, "maxed pool still deals 3 cards")
	var fallback_ids := Upgrades.FALLBACK.map(func(f): return f.id)
	check(hand.all(func(c): return c.id in fallback_ids), "maxed pool deals only fallback cards")


func test_cap_bonus() -> void:
	var taken := {}
	for u in Upgrades.POOL:
		taken[u.id] = u.max
	var ids := func(hand: Array) -> Array: return hand.map(func(c): return c.id)
	var seen_at_0 := false
	var seen_at_1 := false
	for i in 50:
		seen_at_0 = seen_at_0 or "damage" in ids.call(Upgrades.roll(3, taken, 0))
		seen_at_1 = seen_at_1 or "damage" in ids.call(Upgrades.roll(3, taken, 1))
	check(not seen_at_0, "capped card is not dealt without bonus")
	check(seen_at_1, "cap bonus lets a capped card be dealt again")


func test_wave_size() -> void:
	check(WaveDirector.wave_size(1) == 8, "first wave has 8 enemies")
	check(WaveDirector.wave_size(3) > WaveDirector.wave_size(2), "waves grow")


func test_kind_unlocks() -> void:
	var K := Enemy.Kind
	for eff in range(1, 80):
		var c := WaveDirector.kind_chances(eff)
		var total := 0.0
		for k in c:
			total += c[k]
		check(total <= 0.9, "kind chances at wave %d leave room for fast enemies" % eff)
	check(WaveDirector.kind_chances(1).values().all(func(v): return v == 0.0), "wave 1 has fast enemies only")
	check(WaveDirector.kind_chances(4)[K.SPITTER] == 0.0, "no spitters before wave 5")
	check(WaveDirector.kind_chances(5)[K.SPITTER] > 0.0, "spitters from wave 5")
	check(WaveDirector.kind_chances(8)[K.CHARGER] == 0.0, "no chargers before wave 9")
	check(WaveDirector.kind_chances(9)[K.CHARGER] > 0.0, "chargers from wave 9")
	check(WaveDirector.kind_chances(5)[K.SPLITTER] == 0.0, "no splitters before wave 6")
	check(WaveDirector.kind_chances(6)[K.SPLITTER] > 0.0, "splitters from wave 6")
	check(WaveDirector.kind_chances(11)[K.ELITE] == 0.0, "no elites before wave 12")
	check(WaveDirector.kind_chances(12)[K.ELITE] > 0.0, "elites from wave 12")


func test_stage_mix() -> void:
	var K := Enemy.Kind
	var plain := WaveDirector.kind_chances(10)
	var forest := WaveDirector.kind_chances(10, {K.SPITTER: 2.2})
	check(forest[K.SPITTER] > plain[K.SPITTER] and is_equal_approx(forest[K.BRUTE], plain[K.BRUTE]), "a stage mix boosts only its kinds")
	var wild := WaveDirector.kind_chances(30, {K.ELITE: 50.0, K.SPITTER: 50.0})
	check(wild.values().reduce(func(a, b): return a + b) <= WaveDirector.MAX_SPECIAL + 0.0001, "mixes never crowd out fast enemies")
	check(WaveDirector.kind_chances(1, {K.SPITTER: 5.0})[K.SPITTER] == 0.0, "a mix cannot unlock a kind early")
	for i in Campaign.count():
		for name in Campaign.stage(i).mix:
			check(Enemy.Kind.has(name), "stage %d mix names a real kind (%s)" % [i + 1, name])
	check(Campaign.stage(0).mix.is_empty(), "stage 1 keeps the plain mix")


func test_pick_kind_order() -> void:
	var K := Enemy.Kind
	check(WaveDirector.pick_kind(1, 0.0) == K.FAST, "wave 1 always fast")
	check(WaveDirector.pick_kind(1, 0.999) == K.FAST, "wave 1 always fast (high roll)")
	check(WaveDirector.pick_kind(30, 0.0) == K.ELITE, "lowest roll picks the rarest kind")
	check(WaveDirector.pick_kind(30, 0.999) == K.FAST, "highest roll falls through to fast")


func test_late_scaling() -> void:
	check(is_equal_approx(WaveDirector.hp_mult(1), 1.0), "first wave has base hp")
	for eff in range(2, 80):
		check(WaveDirector.hp_mult(eff) > WaveDirector.hp_mult(eff - 1), "hp grows each wave (%d)" % eff)
		check(WaveDirector.dmg_mult(eff) >= WaveDirector.dmg_mult(eff - 1), "damage never shrinks (%d)" % eff)
	check(WaveDirector.hp_mult(40) > 20.0 * WaveDirector.hp_mult(10), "late enemies far tougher than wave 10")
	check(WaveDirector.hp_mult(10) < 3.0, "wave 10 stays fair")
	check(WaveDirector.hp_mult(14) < 5.0, "wave 14 stays fair")
	check(WaveDirector.dmg_mult(10) < 1.5, "wave 10 damage stays fair")


func test_every_card_applies() -> void:
	for u in Upgrades.POOL:
		var p := Player.new()
		p.apply_upgrade(u.id)
		check(p.taken.get(u.id, 0) == 1, "card %s counted" % u.id)
		p.free()
	var p := Player.new()
	for i in 8:
		p.apply_upgrade("crit")
	check(is_equal_approx(p.crit_chance, 0.8), "crit chance is capped at 80%")
	p.apply_upgrade("pierce")
	p.apply_upgrade("regen")
	p.apply_upgrade("explosive")
	p.apply_upgrade("explosive")
	var radius := p.pickup_radius
	p.apply_upgrade("magnet")
	check(p.pierce == 1 and is_equal_approx(p.regen, 1.0), "pierce and regen applied")
	check(is_equal_approx(p.blast, 2.0), "second explosive card widens the blast")
	check(p.pickup_radius > radius, "magnet widens the pickup radius")
	p.free()


func test_every_card_has_icon() -> void:
	for u in Upgrades.POOL + Upgrades.FALLBACK:
		check(ResourceLoader.exists(u.icon), "icon exists for card %s" % u.id)


func test_every_card_is_dealt() -> void:
	var seen := {}
	for i in 400:
		for c in Upgrades.roll(3, {}):
			seen[c.id] = true
	for u in Upgrades.POOL:
		check(seen.has(u.id), "card %s can be dealt" % u.id)


func test_crit_roll() -> void:
	var p := Player.new()
	check(is_equal_approx(p.shot_damage(0.0), p.damage), "no crit chance means normal damage")
	p.apply_upgrade("crit")
	check(is_equal_approx(p.shot_damage(0.05), p.damage * 2.0), "low roll crits for double damage")
	check(is_equal_approx(p.shot_damage(0.5), p.damage), "high roll does not crit")
	check(is_equal_approx(p.blast_share(), 0.5), "no explosive card: base share")
	p.apply_upgrade("explosive")
	p.apply_upgrade("explosive")
	p.apply_upgrade("explosive")
	check(is_equal_approx(p.blast_share(), 0.8), "three explosive cards deal 80%% of the hero's damage (%f)" % p.blast_share())
	p.free()


func test_boss_rules() -> void:
	for i in Campaign.count():
		var b: Dictionary = Campaign.stage(i).boss
		check(b.name is String and b.name != "", "stage %d has a boss name" % (i + 1))
		check(b.tint is Color, "stage %d has a boss tint" % (i + 1))
		var last: int = Campaign.stage(i).waves
		check(WaveDirector.boss_due(last, 0, last), "boss comes in the last wave of stage %d" % (i + 1))
		check(not WaveDirector.boss_due(last - 1, 0, last), "no boss before the last wave of stage %d" % (i + 1))
	check(not WaveDirector.boss_due(9, 0, 0), "endless: no boss on wave 9")
	check(WaveDirector.boss_due(10, 0, 0), "endless: boss on wave 10")
	check(not WaveDirector.boss_due(11, 0, 0), "endless: no boss on wave 11")
	check(WaveDirector.boss_due(20, 0, 0), "endless: boss on wave 20")


func test_shop() -> void:
	Campaign.reset()
	check(Shop.level("hp") == 0 and Shop.level("magnet") == 0, "fresh save has no boss bonuses")
	check(Shop.reward_for(0).id == "hp" and Shop.reward_for(1).id == "damage" and Shop.reward_for(3).id == "magnet", "boss rewards come in a fixed order")
	check(Shop.reward_for(4).id == "hp", "the order wraps around after four bosses")
	Campaign.complete(0)
	check(Shop.level("hp") == 1 and Shop.level("damage") == 0, "beating the first boss grants armour")
	Campaign.complete(1)
	Campaign.complete(2)
	Campaign.complete(3)
	Campaign.complete(4)
	Campaign.complete(5)
	check(Shop.level("hp") == 2 and Shop.level("damage") == 2 and Shop.level("speed") == 1 and Shop.level("magnet") == 1, "six bosses grant 2/2/1/1")
	var p := Player.new()
	Shop.apply(p)
	check(is_equal_approx(p.max_hp, 120.0) and p.hp == p.max_hp, "two armour levels add 20 health")
	check(is_equal_approx(p.damage, 11.0), "two bow levels add 10% damage")
	check(is_equal_approx(p.move_speed, 6.0 * 1.03), "one legs level adds 3% speed")
	check(is_equal_approx(p.pickup_radius, 4.5 * 1.15), "one pocket level adds 15% pickup radius")
	p.free()
	Campaign.reset()
	check(Shop.level("hp") == 0, "reset clears the bonuses")
	var cfg := ConfigFile.new()
	cfg.set_value("shop", "levels", 7)
	cfg.save(TEST_SAVE)
	check(Shop.level("hp") == 0, "old shop data is ignored")

func test_story_data() -> void:
	check(Story.INTRO.size() == Campaign.count(), "one intro per stage")
	check(Story.OUTRO.size() == Campaign.count(), "one outro per stage")
	for pages in Story.INTRO + Story.OUTRO:
		check(not pages.is_empty(), "every story block has pages")
		for page in pages:
			check(page.size() == 2 and page[0] is String and page[1] is String and page[1] != "", "page is [speaker, text]")
	if Autopilot.enabled():
		return
	check(Story.take_intro(4) == Story.INTRO[4], "first visit plays the intro")
	check(Story.take_intro(4).is_empty(), "a retry does not replay the intro")
	Campaign.complete(5)
	check(Story.take_intro(5).is_empty(), "a cleared stage has no intro")
	Story.skip = true
	check(Story.take_intro(3).is_empty() and Story.outro(0).is_empty(), "skip silences all story")
	Story.skip = false
	check(not Story.outro(0).is_empty(), "outro available when not skipping")


func test_dialogue() -> void:
	var d := DialogueScreen.new()
	add_child(d)
	var done := [0]
	d.finished.connect(func() -> void: done[0] += 1)
	var pages := [["A", "bir"], ["", "iki"]]
	d.play(pages)
	check(d.is_open(), "dialogue opens")
	d.advance()
	check(d.is_open() and done[0] == 0, "still open on the second page")
	d.advance()
	check(not d.is_open() and done[0] == 1, "closes and finishes after the last page")
	d.play([])
	check(not d.is_open() and done[0] == 2, "empty dialogue finishes at once")
	d.play(pages)
	d.skip()
	check(not d.is_open() and done[0] == 3, "skip closes and finishes")
	d.free()


func test_start_levels() -> void:
	check(Campaign.stage(0).start_level == 1, "stage 1 starts at level 1")
	for i in range(1, Campaign.count()):
		check(Campaign.stage(i).start_level > Campaign.stage(i - 1).start_level, "stage %d starts higher than stage %d" % [i + 1, i])
	for n in [0, 1, 5, 17, 40, 60]:
		var picks := Upgrades.starter_picks(n)
		check(picks.size() == n, "starter build has %d cards (%d)" % [n, picks.size()])
		var counts := {}
		for id in picks:
			counts[id] = counts.get(id, 0) + 1
		for u in Upgrades.POOL:
			check(counts.get(u.id, 0) <= Upgrades.cap(u, 0), "starter build respects the cap of %s" % u.id)
	check(Upgrades.starter_picks(12) == Upgrades.starter_picks(12), "starter build is the same every time")
	check(Upgrades.starter_picks(5) == Upgrades.starter_picks(12).slice(0, 5), "a longer starter build extends a shorter one")

	var fresh := Player.new()
	var hero := Player.new()
	hero.start_at_level(10)
	var total := 0
	for id in hero.taken:
		total += hero.taken[id]
	check(hero.level == 10 and total == 9, "level 10 hero has 9 free cards (%d)" % total)
	check(hero.xp == 0 and hero.xp_need == Player.xp_for(10), "level 10 hero starts its bar from zero")
	check(hero.hp == hero.max_hp and hero.max_hp > fresh.max_hp, "level 10 hero is healthy and tougher")
	check(hero.damage > fresh.damage, "level 10 hero hits harder")
	var slow := Player.new()
	slow.xp_mult = 2.0
	slow.start_at_level(10)
	check(slow.xp_need == 2 * Player.xp_for(10), "xp_mult doubles the XP a level costs")
	slow.add_xp(slow.xp_need - slow.xp)
	check(slow.level == 11 and slow.xp_floor == 2 * Player.xp_for(10) and slow.xp_need == slow.xp_floor + 2 * Player.xp_for(11), "XP adds up across levels and keeps the multiplier")
	slow.free()
	for i in Campaign.count():
		check(Campaign.stage(i).xp_mult >= (1.0 if i == 0 else Campaign.stage(i - 1).xp_mult), "stage %d xp_mult does not drop" % (i + 1))
	var one := Player.new()
	one.start_at_level(1)
	check(one.level == 1 and one.taken.is_empty(), "level 1 start changes nothing")
	fresh.free()
	hero.free()
	one.free()


func test_settings() -> void:
	check(AudioServer.get_bus_index("Music") >= 0 and AudioServer.get_bus_index("SFX") >= 0, "Audio creates the Music and SFX buses")
	Settings.set_music(0.5)
	Settings.music = 1.0
	Settings.load_all()
	check(is_equal_approx(Settings.music, 0.5), "music volume is saved and reloaded")
	check(is_equal_approx(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music")), Settings.db_for(0.5)), "bus follows the slider")
	Settings.set_sfx(2.0)
	check(Settings.sfx == 1.0, "volume above 1 is clamped")
	Settings.set_sfx(-1.0)
	check(Settings.sfx == 0.0 and Settings.db_for(0.0) == -80.0, "volume 0 is silence")
	Campaign.reset()
	Settings.load_all()
	check(is_equal_approx(Settings.music, 0.5) and Settings.sfx == 0.0, "resetting progress keeps the settings")
	var cfg := ConfigFile.new()
	cfg.set_value("settings", "music", "loud")
	cfg.set_value("settings", "sfx", -5)
	cfg.save(TEST_SAVE)
	Settings.load_all()
	check(Settings.music == 1.0 and Settings.sfx == 0.0, "corrupt settings fall back (music %s, sfx %s)" % [Settings.music, Settings.sfx])
	Settings.set_music(1.0)
	Settings.set_sfx(1.0)


func test_fx_cap() -> void:
	var parent := Node3D.new()
	add_child(parent)
	Fx.reset()
	for i in 100:
		Fx.burst(parent, Vector3.ZERO, Color.WHITE)
	check(Fx.active == Fx.MAX_ACTIVE and parent.get_child_count() == Fx.MAX_ACTIVE, "bursts are capped at %d (%d)" % [Fx.MAX_ACTIVE, Fx.active])
	Fx.reset()
	parent.free()
	Fx.burst(null, Vector3.ZERO, Color.WHITE)
	check(Fx.active == 0, "a burst without a parent is ignored")


func test_stats_panel() -> void:
	var panel := StatsPanel.new()
	add_child(panel)
	var p := Player.new()
	panel.bind(p)
	for id in ["damage", "fire_rate", "move_speed", "multishot"]:
		check(panel.is_row_visible(id), "core stat %s is always shown" % id)
	for id in ["pierce", "crit", "regen", "magnet", "explosive", "orbit"]:
		check(not panel.is_row_visible(id), "stat %s is hidden until its card is taken" % id)
	check(panel.value_text("damage") == "10", "base damage reads 10 (%s)" % panel.value_text("damage"))
	check(panel.value_text("multishot") == "1", "one arrow at the start")
	p.apply_upgrade("damage")
	check(panel.value_text("damage") == "12.5", "a damage card updates the panel (%s)" % panel.value_text("damage"))
	p.apply_upgrade("fire_rate")
	check(panel.value_text("fire_rate") == "2.2/sn", "fire rate shown per second (%s)" % panel.value_text("fire_rate"))
	p.apply_upgrade("crit")
	check(panel.is_row_visible("crit") and panel.value_text("crit") == "10%", "crit row appears with its chance")
	p.apply_upgrade("orbit")
	p.apply_upgrade("orbit")
	check(panel.is_row_visible("orbit") and panel.value_text("orbit") == "2", "blade row counts blades")
	p.apply_upgrade("explosive")
	p.apply_upgrade("explosive")
	check(panel.value_text("explosive") == "2", "explosive row shows the blast radius (%s)" % panel.value_text("explosive"))
	var fresh := Player.new()
	fresh.start_at_level(10)
	var panel2 := StatsPanel.new()
	add_child(panel2)
	panel2.bind(fresh)
	check(panel2.value_text("damage") != "10", "a start-level hero shows boosted stats")
	check(not panel2.value_text("fire_rate").is_empty(), "fire rate has text")
	panel.free()
	panel2.free()
	p.free()
	fresh.free()


func test_floating_text_cap() -> void:
	var parent := Node3D.new()
	add_child(parent)
	Fx.reset()
	for i in 60:
		Fx.floating_text(parent, Vector3.ZERO, "+1", Color.WHITE)
	check(Fx.texts == Fx.MAX_TEXTS and parent.get_child_count() == Fx.MAX_TEXTS, "floating texts are capped at %d (%d)" % [Fx.MAX_TEXTS, Fx.texts])
	Fx.reset()
	parent.free()


func test_endless_ease() -> void:
	var K := Enemy.Kind
	check(WaveDirector.late_tier(49, true) == 0 and WaveDirector.late_tier(50, true) == 1 and WaveDirector.late_tier(60, true) == 2, "late tiers start at wave 50, one more every 10")
	check(WaveDirector.late_tier(80, false) == 0, "campaign stages have no late tiers")
	var early := WaveDirector.kind_mix(28, {}, 0)
	check(early[K.FAST] > 0.0 and not early.has(K.TITAN), "before wave 50 fast enemies spawn and there are no titans")
	var t1 := WaveDirector.kind_mix(28, {}, 1)
	check(t1[K.FAST] == 0.0 and t1[K.TITAN] > 0.0 and t1[K.SPITTER] > 0.0, "tier 1 drops fast enemies and adds titans")
	var t2 := WaveDirector.kind_mix(30, {}, 2)
	check(t2[K.FAST] == 0.0 and t2[K.SPITTER] == 0.0 and t2[K.SPLITTER] > 0.0, "tier 2 also drops spitters")
	for tier in range(1, 8):
		var m := WaveDirector.kind_mix(35, {}, tier)
		var total := 0.0
		for k in m:
			total += m[k]
		check(is_equal_approx(total, 1.0), "tier %d mix sums to 1" % tier)
		check(m[K.ELITE] > 0.0 and m[K.TITAN] > 0.0, "tier %d keeps elites and titans" % tier)
	check(WaveDirector.pick_kind(28, 0.0, {}, 1) == K.TITAN and WaveDirector.pick_kind(28, 0.9999, {}, 1) != K.FAST, "late picks never return a fast enemy")
	var hero := Player.new()
	add_child(hero)
	var hp0 := hero.max_hp
	var first := hero.add_armor()
	check(first == "Miğfer" and hero.armor_pieces() == 1 and is_equal_approx(hero.max_hp, hp0 + 15.0), "first armour piece is a helmet and adds health")
	hero.hp = 100.0
	hero.max_hp = 1000.0
	hero.take_damage(100.0)
	check(is_equal_approx(hero.hp, 6.0), "one armour piece cuts damage by 6%% (%f)" % hero.hp)
	for i in 20:
		hero.add_armor()
	check(hero.armor_pieces() == Player.MAX_ARMOR, "armour pieces are capped")
	hero.free()
	check(WaveDirector.arena_widen(29) == 0.0 and WaveDirector.arena_widen(30) == 4.0, "the arena first widens at wave 30")
	check(WaveDirector.arena_widen(39) == 4.0 and WaveDirector.arena_widen(40) == 8.0, "and again every 10 waves")
	check(WaveDirector.arena_widen(60) == 12.0 and WaveDirector.arena_widen(200) == 12.0, "up to a limit")
	check(Upgrades.card("damage").max == 18 and Upgrades.card("fire_rate").max == 11 and Upgrades.card("move_speed").max == 3 and Upgrades.card("multishot").max == 9 and Upgrades.card("pierce").max == 9, "tuned card caps")
	var saved := Settings.difficulty
	Settings.difficulty = 0
	check(Main.best_key(0) != Main.best_key(1), "each difficulty has its own best-time key")
	Settings.difficulty = saved
	var dir := WaveDirector.new()
	dir.wave = 1
	dir.difficulty = 1.0
	check(is_equal_approx(dir.enemy_power(), 1.0), "wave 1 enemies are worth 1 XP at full difficulty")
	var weak := dir.enemy_power()
	dir.wave = 14
	check(dir.enemy_power() > weak, "enemy power grows with the wave")
	dir.difficulty = 0.5
	var easier := dir.enemy_power()
	dir.difficulty = 1.0
	check(easier < dir.enemy_power(), "a lower difficulty lowers enemy power")
	check(Settings.DIFFICULTIES.size() == 4 and Settings.DIFFICULTIES[Settings.DEFAULT_DIFFICULTY].name == "Zor", "four levels, Zor by default")
	var last := -1.0
	for d in Settings.DIFFICULTIES:
		check(d.mult > last, "difficulty multipliers rise")
		last = d.mult
	dir.free()
	check(WaveDirector.endless_xp_mult(8) == 1.0, "endless XP cost is flat up to wave 8")
	check(is_equal_approx(WaveDirector.endless_xp_mult(14), 1.84), "wave 14 levels cost 1.84x")
	check(WaveDirector.endless_xp_mult(30) > WaveDirector.endless_xp_mult(20), "endless XP cost keeps growing")
	for eff in range(1, 11):
		check(WaveDirector.eased(eff, true) == eff, "endless waves up to 10 are not eased (%d)" % eff)
	check(WaveDirector.eased(11, true) == 10, "wave 11 of endless feels like wave 10")
	check(WaveDirector.eased(14, true) == 11, "wave 14 of endless feels like wave 11")
	check(WaveDirector.eased(30, true) == 19, "wave 30 of endless feels like wave 19")
	var prev := 0
	for eff in range(1, 120):
		var e := WaveDirector.eased(eff, true)
		check(e >= prev and e <= eff, "eased difficulty never drops or exceeds the wave (%d)" % eff)
		prev = e
	for eff in [1, 12, 30]:
		check(WaveDirector.eased(eff, false) == eff, "campaign stages are never eased (%d)" % eff)
