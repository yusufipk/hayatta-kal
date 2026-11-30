class_name Story
extends RefCounted
## Dialogue shown around each campaign stage. A page is [speaker, text]; an
## empty speaker is the narrator. INTRO[i] plays before stage i (first time
## only), OUTRO[i] after its first clear; the last OUTRO is the ending.
## Player-facing text is Turkish.

const INTRO := [
	[
		["Yaşlı Kâhin", "Avcı, Kara Kale'nin laneti sınırı aştı. Köyün taş meydanı düşerse arkasında savunacak hiçbir şey kalmaz."],
		["Avcı", "O halde meydanı tutacağım. Arbaletim hazır."],
	],
	[
		["Avcı", "Sis yüzünden kimin dost, kimin düşman olduğunu seçemiyorum."],
		["Yaşlı Kâhin", "Ormanın ruhu lanetle zehirlendi. Onu özgür bırakmanın tek yolu onu yenmek."],
	],
	[
		["Yaşlı Kâhin", "Burası lanetin ilk düştüğü yer. Toprak bile bu yüzden kızıl."],
		["Avcı", "Düşmanlar daha kalabalık. Yine de geri adım atmayacağım."],
	],
	[
		["Yaşlı Kâhin", "Buzul Geçidi'nden sağ çıkan az. Soğuk, silahından önce seni durdurur."],
		["Avcı", "Arbaletim soğukta da ateş eder."],
	],
	[
		["Yaşlı Kâhin", "Işık bataklıkta zayıf. Gölge Efendisi karanlıktan güç alıyor."],
		["Avcı", "O zaman ona ışığı ben getiririm."],
	],
	[
		["Lanet", "Buraya kadar geldin, küçük avcı. Kale avlusundan sağ çıkamayacaksın."],
		["Avcı", "Köylerin umudu yanımda. Hazırım."],
	],
]

const OUTRO := [
	[
		["Yaşlı Kâhin", "Taş Muhafız bile seni durduramadı. Ama akıncılar ormana çekildi; sis orada kalınlaşıyor."],
	],
	[
		["Avcı", "Orman Ruhu sustu. Ağaçlar yeniden nefes alıyor."],
		["Yaşlı Kâhin", "Lanetin izi doğuya, kızıl topraklara uzanıyor. Yola devam et."],
	],
	[
		["Avcı", "Kızıl Dev yere serildi."],
		["Yaşlı Kâhin", "Kale'ye giden yol dağlardan geçiyor. Sıcak giysilerini hazırla."],
	],
	[
		["Avcı", "Buzul Devi parçalandı. Geçit açık."],
		["Yaşlı Kâhin", "Önümüzde Gölge Bataklığı var. Lanet en çok orada beslenir."],
	],
	[
		["Avcı", "Gölge Efendisi dağıldı. Kale'nin kapıları artık görünüyor."],
		["Yaşlı Kâhin", "Kara Kale Lordu seni bekliyor. Bu son savaş, Avcı."],
	],
	[
		["Lanet", "Hayır... Kale'nin gücü... tükeniyor..."],
		["Yaşlı Kâhin", "Başardın! Lanet kırıldı, Kara Kale'nin duvarları çöküyor."],
		["Avcı", "Köyler güvende. Arbaletimi artık asabilirim."],
		["", "Avcı lanetli toprakları geride bıraktı. Köylerde yeniden ateşler yandı ve onun hikâyesi nesiller boyu anlatıldı."],
	],
]

## Tests and the autopilot set/imply this to play stages without dialogue.
static var skip := false

static var _seen := {}


## Intro pages for stage `i`, or [] when they should not play: already
## cleared, already shown this session (so retrying does not replay it), or
## skipped. Marks the intro as shown.
static func take_intro(i: int) -> Array:
	if skip or Autopilot.enabled() or Campaign.is_completed(i) or _seen.has(i):
		return []
	_seen[i] = true
	return INTRO[i]


static func outro(i: int) -> Array:
	return [] if skip or Autopilot.enabled() else OUTRO[i]
