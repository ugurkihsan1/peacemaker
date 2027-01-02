# Peacemaker — Kapıdakiler (Godot)

Peacemaker'ın temel oynanışı, ekip tarafından sağlanan **Kapıdakiler sürüm 5** HTML prototipinden Godot 4 / GDScript'e taşındı. Eski bağımsız sığınak denemesi artık ana oyun değil. HTML'nin orijinali değiştirilmeden `reference/kapidakiler-surum-5.html` içinde saklanır.

## Çalıştırma

1. Godot 4.8 (GDScript, Compatibility renderer) kur.
2. İstediğin dalı klonla veya ZIP dosyasını çıkar. Godot Project Manager üzerinden `project.godot` dosyasını içe aktar.
3. F5 ile çalıştır. 10 başlangıç karakterinden 5 kişi seç, oda inşa et, görev ata, geceyi atlat ve yeni durağa göç et.

**Mobil düzen:** Oyun 1280×720 mantıksal yatay ekranda açılır; dikey telefonlara ve tabletlere de uyum sağlar. Dokunarak karakter/oda seçimi, büyük butonlar ve dikey görev/olay paneli vardır. Başlangıçtaki on karakter yatayda beş, dar ekranda iki sütunda görünür. Kampta ve göçte beş kişiden büyük ekipler iki sıraya yayılır. Android/iOS dışa aktarma ve gerçek cihaz dokunmatik testi henüz yapılmadı.

Hedef Godot 4.3+; bu aktarım Godot 4.8 ile headless test edildi. Windows/macOS görsel ve dokunmatik test ayrıca yapılmalı. İhracat (export) ayarlarında `data/*.json` dosyalarını non-resource export filter üzerinden dahil et; hazır export paketi henüz yok.

## Oynanış

- 10 başlangıç karakteri, özellikler, ilişki ve arkadaşlık/kavga.
- 12 oda alanı, yapım, yemek/su/malzeme, otomatik ihtiyaçlar ve keşif.
- İlk durak yalnızca ateş başı ve garajla başlar; kiler, telsiz, yatak yeri ve mutfak boş odalara kurulur. Sekiz parça ve dört onarımla kamyonet hazırlanınca yola çıkılır.
- Gece nöbetçileri yerinden ayrılmaz; enerjisi biten uyuyakalır (dokunup uyandırılır), dövüşürken biten bitkin düşer.
- Keşifte gidilecek yer seçilir. Yerlerin eşyası, tehlikesi ve yolu farklıdır; eşya biter. Sayılar `data/scouting.json` içinde.
- Sargı, ağrı kesici, bozuk tabanca onarımı, ortak kitap, anma duvarı ve erzakla haraç.
- Orijinal 62 saniye gündüz / 42 saniye gece, hava olayları, çitler ve düşmanlar.
- Kapıya gelen yabancıları sorgula, içeri al veya reddet; gizli özellikler ve çete haracı.
- Yeni oyunda ilk seçtiğin karakter baltayla başlar. Sol üstten ekip ekranını aç. Silahı aktarmak için önce silaha, ardından alıcıya dokun. İki kişi de silahlıysa silahlarını takas ederler.
- Zombiler kat değiştirirken ortadaki merdiveni kullanır. Silahsızlar çit onarabilir. Kuleden ateş etmek için tabanca veya av tüfeği gerekir.
- Orman, okul, benzinlik, köprü ve kasaba; araç ve yük kapasitesiyle göç.
- Otomatik yerel kayıt ve yükleme. Godot kayıt biçimi HTML'nin localStorage kaydıyla uyumlu değildir.

Sığınakta çizimli oda ve orman arka planları kullanılır. Karakterlerin adımları ve görev hareketleri Godot içinde canlandırılır. Animasyonlar, yeni gelen karakterlerin görünüm varyasyonları, bazı görsel efektler ve mobil davranışlar HTML ile birebir eşlenmemiştir. HTML'deki tanımlı fakat aktif akışta çağrılmayan genel EV olay listesi veri olarak korunmuştur; yeni olay sistemi kararı sonra alınabilir.

## Ortak çalışma

`main` stabil sürüm; `dev` entegrasyon dalı. Her görev için `dev` üzerinden kısa ömürlü `feature/<konu>` dalı aç ve tamamlayınca `dev` hedefli pull request oluştur. `AGENTS.md`, `CLAUDE.md` ve `docs/architecture.md` dosyalarını oku.

## Test

```sh
godot --headless --path . --editor --import --quit
godot --headless --path . --script tests/smoke_test.gd
godot --headless --path . --script tests/exhaustion_items_test.gd
godot --headless --path . --script tests/ui_smoke_test.gd
godot --headless --path . --script tests/mobile_layout_test.gd
godot --headless --path . --script tests/journey_test.gd
godot --headless --path . --quit-after 10
```

Testlerde gerçek oyun kaydını etkilememek için geçici bir kullanıcı veri dizini kullan (ör. Linux/macOS: `XDG_DATA_HOME="$(mktemp -d)"` komut ön eki). Godot çalıştırılabilir dosyasının adı sistemine göre `godot4` olabilir.
