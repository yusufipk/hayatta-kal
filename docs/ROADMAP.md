# Hayatta Kal: Yol Haritası

Hedef: Tek arenalı sonsuz moddan, fantastik bir harita üzerinde bölüm bölüm ilerlenen bir kampanyaya geçmek. Her bölüm daha zor. Yeni görsel gerekmeden, mevcut modeller renk/ölçek ile çeşitlendirilerek yapılır; gerekirse dışarıdan üretilecek görseller için prompt verilir.

## Kararlar

- Bölüm hedefi **dalga sayısı**: bölümün son dalgası temizlenince bölüm biter.
- Tema **fantastik**. Kahraman: arbaletli bir avcı. Düşman: Kara Kale'den yayılan bir lanet.
- **Her bölüm sabit bir başlangıç seviyesiyle başlar** (1, 6, 9, 12, 15, 18). Kahraman bu seviyeye karşılık gelen ücretsiz kartlarla (sabit bir sırayla verilir) doğar; bir bölümde kazanılan seviye ve kartlar bir sonrakine taşınmaz. Aynı bölümü tekrar denemek her zaman aynı başlangıcı verir. Kampanyada kalıcı olanlar: açık/tamamlanmış bölümler, altın ve dükkan seviyeleri. (İlk sürümde her bölüm 1. seviyeden başlıyordu; fazla zor çıktı.)
- **Bölümlerin görünümü aynı**: arena rengi, sis, ışık bölüme göre değişmez. Çeşitlilik düşmanlardan ve zorluktan gelir.
- Sonsuz mod haritada ayrı bir seçenek olarak kalır. Geç aşamalarında kahraman gücünü yakalayacak şekilde düşmanlar katlanarak güçlenir ve yeni düşman türleri gelir.

## Aşamalar

### Aşama 1: Kampanya iskeleti (tamamlandı)
Harita ekranı, 6 bölüm, hikaye metinleri, zafer/ölüm akışı, tükenmeyen yedek kartlar.

### Aşama 1b: Geri bildirim turu (tamamlandı)
- Bölüm renk temasını kaldır, kahraman taşımayı kaldır (yukarıdaki kararlar).
- Düşman türleri (mevcut iki modelin renk/ölçek varyasyonu): **Tükürükçü** (menzilli), **Atılan** (hazırlanıp hızla dalar), **Elit** (iri, çok canlı). Etkin dalga sayısına göre devreye girerler: Tükürükçü 5, Atılan 9, Elit 12.
- Geç oyun ölçeklemesi: 14. etkin dalgadan sonra düşman can ve hasarı katlanarak artar (1-14 arası yumuşak tutuldu); sonsuz modda yükseltme sınırları başlangıç değerinde kalır.

### Aşama 2: Yeni yükseltmeler (tamamlandı)
Altı yeni kart, hepsi kodla (yeni 3B asset yok): **Delen Ok** (oklar +1 düşmanı deler), **Keskin Göz** (kritik şansı, 2 kat hasar), **Şifalı Ruh** (saniyede can yenileme), **Mıknatıs** (toplama alanı), **Dönen Bıçaklar** (etrafında dönen bıçaklar), **Patlayan Ok** (çarpınca alan hasarı). Kart ikonları `assets/icons/<kart id>.png`; ikonlar gelene kadar geçici ikonlar kullanılır, kullanıcı aynı dosya adlarıyla kendi çizimlerini koyar (prompt'lar `docs/ICON_PROMPTS.md`).
Sonraya kalanlar: sekme, zincir yıldırım, yavaşlatma, can çalma, kart nadirlikleri ve iki kartın maksimumundan doğan "evrim" kartları.

### Aşama 3: Boss ve düşman cilası (tamamlandı)
Her bölümün son dalgasında boss (yerdeki uyarı dairesiyle yumruk, yardımcı çağırma; canı yarıya inince üçlü yumruk). Sonsuz modda her 10. dalgada boss. Bölünen düşman (ölünce iki minik düşman). Her bölümün bossunun adı ve rengi farklı.
Sonraya kalan: bölümlere özel düşman karışımı.

### Aşama 4: Hikaye ve dükkan (tamamlandı)
Her bölümün ilk girişinde kısa bir diyalog (Yaşlı Kâhin, Avcı, Lanet), ilk temizlemede çıkış diyaloğu, son bölümde final sahnesi. Düşmanlar altın bırakır: zaferde hepsi, ölümde yarısı kasaya girer. Haritadaki dükkandan dört kalıcı küçük bonus alınır (can, hasar, hız, toplama alanı); seviye ve kartlar bölümün başlangıç seviyesinden gelir, dükkan bonusları üstüne biner.
Sonraya kalanlar: bölüm sonu özeti, daha fazla dükkan ürünü, sonsuz mod için ayrı rekor tablosu.

### Aşama 5: Cilalama (tamamlandı, kalanlar aşağıda)
- Ayarlar: müzik ve efekt ses seviyesi (kayıtlı), haritada "Ayarlar" düğmesi, oyunda Esc ile duraklatma menüsü (devam, ses, haritaya dön).
- Parçacık efektleri: vuruş kıvılcımı, ölüm patlaması, mücevher toplama, seviye atlama, boss yumruğu; en fazla 40 efekt aynı anda.
- Ekran sarsıntısı: boss yumruğu ve ağır hasar.
Sonraya kalanlar: bölüme özel müzik tonu (müzik dosyası tek, dinleyerek ayarlamak gerek), denge turu (oynayarak yapılmalı), bölüme özel düşman karışımı.

### Aşama 6: Kart düzeltmeleri (tamamlandı)
- **Patlayan Ok:** her ek kart patlama hasarını artırır (%50, %65, %80, ...); patlama okla birlikte kritik vurur.
- **Dönen Bıçaklar:** her bıçağın düşman başına kendi vuruş sayacı var; kahramana yapışan düşmanlar iç halka ile vurulur (bıçak sayısı kadar vuruş); bıçaklar da kritik vurur.
- Sonraya kalanlar: bölüme özel düşman karışımı, bölüm sonu özeti, yeni kartlar (sekme, yavaşlatma, can çalma).

### Değişiklik: dükkan kalktı
Dükkan ve altın kaldırıldı. Kalıcı bonuslar (can, hasar, hız, toplama alanı) artık bölüm bossu ilk kez yenilince sırayla verilir. Bosslar ayrıca yürürken kırmızı toplar atar.

### Aşama 7: Bölüme özel düşmanlar ve bölüm özeti (tamamlandı)
Her bölüm farklı düşman türlerini öne çıkarır (orman: tükürükçü, vadi: atılan, buzul: bölünen, bataklık: tükürükçü + atılan, kale: elit ağırlıklı). Zafer ekranı süreyi, öldürülen düşmanı ve seviyeyi gösterir.
