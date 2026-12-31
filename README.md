# Peacemaker

Bağımsız 2D sığınak yönetimi ve hayatta kalma oyunu. Kendi dünyamızı, karakterlerimizi, görsel kimliğimizi ve olaylarımızı oluşturacağız.

## Çalıştırma

1. Godot 4 (GDScript, Compatibility renderer) kur.
2. Depoyu klonla ve Godot Project Manager üzerinden `project.godot` dosyasını içe aktar.
3. F6 ile sahneyi veya F5 ile projeyi çalıştır.

İlk prototipte geçici sığınak ekranı, kaynaklar, saat, duraklatma/hız kontrolleri ve malzeme harcayarak oda kurma var. Su üretimi, karakterler, saldırılar, olaylar ve kayıt sistemi henüz yok.

## Ortak çalışma

`main` stabil sürüm; `dev` entegrasyon dalı. Her görev için `dev` üzerinden kısa ömürlü `feature/<konu>` dalı aç ve tamamlayınca `dev` hedefli pull request oluştur. `AGENTS.md`, `CLAUDE.md` ve `docs/architecture.md` dosyalarını oku.

## Test

```sh
godot --headless --path . --editor --import --quit
godot --headless --path . --script tests/smoke_test.gd
godot --headless --path . --quit-after 10
```

Godot çalıştırılabilir dosyasının adı sistemine göre `godot4` veya farklı olabilir.
