# Kampanya İskeleti (Aşama 1) Implementation Plan

> **Güncelleme (2026-11-30):** Bu plan uygulandı, sonra geri bildirimle iki karar değişti: bölüm renk temaları ve bölümler arası kahraman taşıma kaldırıldı (kahraman her bölümde sıfırdan başlar). Aşağıdaki `fog/sky/sun/floor` anahtarları, `hero_build`, `save_hero_build`, `get_build`/`load_build` ve `cap_bonus` bölümleri artık kodda yok. Güncel kararlar için `docs/ROADMAP.md`.

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Oyunu 6 bölümlük, haritadan seçilen, dalga sayısına bağlı bölümlere ayırmak; kahraman gelişimini bölümler arasında taşımak; yükseltme tıkanmasını çözmek.

**Architecture:** Bölüm verisi ve ilerleme kaydı `Campaign` (RefCounted, static) içinde. Seçili bölüm sahne değişimi boyunca `Campaign.selected` static değişkeninde taşınır. `WaveDirector` bir dalga sınırı ve zorluk kayması alır, son dalga temizlenince `stage_cleared` yayar. `main.gd` bölüm temasını uygular, zafer/ölüm akışını yönetir. Harita `scenes/map.tscn`, tamamen kodla çizilen bir Control.

**Tech Stack:** Godot 4.7, GDScript. Testler: `tests/run_tests.tscn` ve `tests/stage_flow_test.tscn` (sahne olarak `--headless` koşar; `--script` modunda autoload yok).

**Spec:** `docs/ROADMAP.md` (Aşama 1 ve Kararlar)

## Global Constraints

- Oyuncuya görünen tüm metinler Türkçe; kod ve yorumlar İngilizce.
- Yeni asset yok: mevcut modeller, ikonlar ve sesler kullanılır.
- Kayıt dosyası `user://save.cfg`; mevcut `score/best_time` anahtarı korunur (Sonsuz mod rekoru).
- Autopilot (debug) kampanyayı insan müdahalesi olmadan oynayabilmeli.

## Review Focus

- Tüm kartlar maksimumdayken seviye atlamak: her zaman 3 kart sunulmalı (yedek kartlar), oyun asla duraklamış kalmamalı.
- Bölümde ölüp tekrar denemek: kahraman bölüme girdiği hâline dönmeli, bölüm içinde aldığı kartlar silinmeli.
- Son bölümü bitirmek: harita "tamamlandı" göstermeli, çökmemeli; açık bölüm sayısı bölüm sayısını aşmamalı.
- Bozuk/eski kayıt dosyası (anahtar yok, ters tipli değer): 1. bölüm açık, boş kahramanla başlanmalı.
- Seviye atlama ekranı açıkken son dalga temizlenmesi: zafer, kart seçimi bitince gelmeli.

---

### Task 1: Campaign verisi ve kayıt

**Files:**
- Create: `scripts/campaign.gd`
- Create: `tests/run_tests.gd`

**Interfaces:**
- Produces: `Campaign.STAGES: Array[Dictionary]` (anahtarlar: `name, story, waves, wave_offset, cap_bonus, fog, sky_top, sky_horizon, sun, floor`), `Campaign.count() -> int`, `Campaign.stage(i: int) -> Dictionary`, `static var selected := 0` (-1 = Sonsuz), `static var save_path := "user://save.cfg"`, `Campaign.unlocked() -> int`, `Campaign.complete(i: int) -> void`, `Campaign.hero_build() -> Dictionary`, `Campaign.save_hero_build(b: Dictionary) -> void`, `Campaign.reset() -> void`.

- [ ] Test: `test_campaign_defaults` – yeni kayıtta `unlocked() == 1`, `hero_build() == {}`.
- [ ] Test: `test_campaign_complete` – `complete(0)` sonrası `unlocked() == 2`; `complete(count()-1)` sonrası `unlocked() == count()`; `complete(0)` tekrar `unlocked()`'ı düşürmez.
- [ ] Test: `test_campaign_corrupt_save` – kayda `unlocked="abc"` yazılınca `unlocked() == 1`.
- [ ] Uygula. Testler geçici `save_path` kullanır (`user://test_save.cfg`).

### Task 2: Yükseltme sınırları ve yedek kartlar

**Files:** Modify `scripts/upgrades.gd`, `scripts/player.gd`; Test `tests/run_tests.gd`

**Interfaces:**
- Produces: `Upgrades.roll(count: int, taken: Dictionary, cap_bonus := 0) -> Array` (her zaman `count` kart döner), `Upgrades.cap(u: Dictionary, cap_bonus: int) -> int` (`u.max + cap_bonus * u.step`), `Upgrades.FALLBACK` (`heal` "Şifa İksiri", `might` "Kahramanlık"), `Player.get_build() -> Dictionary` (`level, xp, xp_need, taken`), `Player.load_build(b: Dictionary) -> void` (kartları baştan uygular, canı doldurur).
- [ ] Test: `test_roll_never_empty` – tüm kartlar maksimumda, `roll(3, taken, 0).size() == 3` ve hepsi FALLBACK'ten.
- [ ] Test: `test_cap_bonus` – `fire_rate` `max` kez alınmışken `cap_bonus=0`'da çıkmaz, `cap_bonus=1`'de çıkabilir.
- [ ] Test: `test_build_roundtrip` – Player'a kart uygula, `get_build()`, yeni Player'a `load_build()`, istatistikler eşit.
- [ ] Uygula; `heal`: canın %50'si, `might`: hasar ×1.08.

### Task 3: WaveDirector bölüm sınırı

**Files:** Modify `scripts/wave_director.gd`

**Interfaces:**
- Produces: `var max_waves := 0` (0 = sonsuz), `var wave_offset := 0`, `signal stage_cleared`. Zorluk ve dalga boyu `wave + wave_offset` ile hesaplanır. `max_waves` dalgasına ulaşınca yeni dalga başlamaz; tüm düşmanlar ölünce `stage_cleared` bir kez yayılır.
- [ ] Test: `test_wave_size_offset` – saf fonksiyon `WaveDirector.wave_size(n: int) -> int` için `wave_size(1) == 8`.
- [ ] Uygula.

### Task 4: Harita ekranı ve sahne akışı

**Files:** Create `scripts/map_screen.gd`, `scenes/map.tscn`; Modify `scripts/intro.gd`, `scripts/intro_video.gd` (GAME → map)

- Düğümler bir yol çizgisi üzerinde; kilitli gri, açık altın, tamamlanmış yeşil tik. Seçili düğümün adı ve hikayesi sağ panelde. Ok tuşları/fare ile seçim, Enter/"Yola Çık" ile başlat. Alttaki "Sonsuz Mod" düğmesi `selected = -1`. "İlerlemeyi sıfırla" düğmesi onay ister.
- Autopilot: en yüksek açık bölümü seçip hemen başlatır.
- [ ] Headless açılışta hata yok.

### Task 5: main.gd entegrasyonu

**Files:** Modify `scripts/main.gd`, `scripts/hud.gd`, `scripts/arena.gd`

- Bölüm teması: environment kopyası (sis rengi, gökyüzü), Sun rengi, `Arena.floor_tint`.
- Başlangıçta `player.load_build(Campaign.hero_build())` (Sonsuz modda boş).
- HUD: "Dalga 2 / 5" ve bölüm adı afişi. Zafer ekranı ("Bölüm tamamlandı", Enter: harita). Ölüm ekranı: "R: tekrar dene, M: harita".
- Zafer: `Campaign.complete(i)` + `save_hero_build(player.get_build())`. Kart seçimi açıksa zafer seçimden sonra.
- Seviye atlama `Upgrades.roll(3, player.taken, stage.cap_bonus)`; Sonsuz modda `cap_bonus = 4` (`Main.ENDLESS_CAP_BONUS`).
- [ ] `tests/stage_flow_test.tscn`: ölümsüz kahramanla 1. bölüm biter, 2. bölüm açılır, kahraman kaydedilir. (Autopilot botu 1. bölümü bitiremeyecek kadar zayıf.)
