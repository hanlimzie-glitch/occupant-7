# Animal Theme Paw Fix — v0.9.1

## Ringkasan Masalah
Pada update v0.9.0 tema animal ditambahkan dengan jejak kaki hewan (paw prints) sebagai environmental storytelling:
- Mia punya kucing abu-abu (Mr. Ears) — sebelumnya placeholder grey rabbit
- Paw trail menunjukkan jalan yang dilalui kucing saat malam kebakaran
- CardsMinigame varian animal dengan simbol paw 🐾

**Bug**: Paw tidak muncul dengan baik.

## Root Cause Analysis

### 1. Asset Path Missing (AssetLibrary.gd)
```gdscript
# Sebelum: tidak ada key prop_paw
# Sesudah: ditambahkan
"prop_paw": "res://art/props/paw.png",
"prop_paw_trail": "res://art/props/paw_trail.png",
```
Akibat: `skin()` selalu fallback ke placeholder polygon dengan alpha rendah.

### 2. Z-Index Salah
- Sebelum: `z_index = 0` → di bawah floor (floor z_index -10 tapi polygon floor menutupi)
- Sesudah: `z_index = 10` → di atas floor, di bawah player (player z_index 20)
- Fix di: `PawPrint.gd`, `PawPrint.tscn`, `Level.gd` auto-fix, `AnimalThemeManager`

### 3. Scale 0 / Terlalu Kecil
- Sebelum: `scale_to = 0` atau `frame_w/h = 0` → AtlasTexture region 0,0,0,0
- Sesudah: `scale_to = 16.0` dengan auto-detect fallback 32px
- Fix di: `PawPrint.gd` `_create_fallback_sprite()` dan `CharacterAnimator.gd`

### 4. Placeholder Tidak Di-Hide
- Sebelum: `apply_sprite` tanpa daftar placeholder → polygon menutupi sprite
- Sesudah: pakai `skin()` yang otomatis hide semua `Polygon2D`, plus double-check `_hide_placeholders()`

### 5. Emoji Glyph Tidak Support Font
- Sebelum: CardsMinigame pakai `"\uD83D\uDC3E"` (🐾) → Godot default font tidak punya emoji → kotak kosong
- Sesudah: support `texture` field di SYMBOLS, render sebagai `Button.icon` bukan text
```gdscript
{"glyph": "P", "texture": "prop_paw", "color": ..., "label": "paw"}
```
- Fallback: jika texture belum import, pakai glyph "P" dengan font size 16

### 6. Modulate Alpha 0 Saat Gelap
- Sebelum: paw trail `modulate.a = 0` saat `LucidityManager` < threshold atau `CanvasModulate` gelap
- Sesudah: clamp minimal 0.35, `light_mask = 0` agar tetap visible di kegelapan, fade smooth

### 7. AnimalThemeManager Belum Terdaftar
- Sebelum: autoload tidak ada di `project.godot`
- Sesudah: didaftarkan, dengan method `fix_existing_paws()` yang dipanggil di `Level._ready()` deferred

## File yang Diubah

### Added
- `art/props/paw.png` (32x32 pixel art)
- `art/props/paw_trail.png` (64x64)
- `art/props/cat_toy.png`, `animal_bed.png`
- `autoload/AnimalThemeManager.gd`
- `components/PawPrint.gd`
- `scenes/levels/PawPrint.tscn`
- `scenes/effects/PawTrail.tscn`
- `data/config/AnimalThemeConfig.gd` + `animal_theme.tres`
- `tests/test_animal_theme.gd`
- `CHANGELOG.md`
- `docs/ANIMAL_THEME_FIX.md` (file ini)

### Changed
- `autoload/AssetLibrary.gd` — tambah 4 keys
- `autoload/EventBus.gd` — tambah signal `animal_theme_changed`, `paw_print_found`
- `components/CharacterAnimator.gd` — auto-fix frame_w/h = 0
- `scenes/ui/CardsMinigame.gd` — refactor support texture, animal theme
- `scenes/levels/Level.gd` — auto-fix paws on load
- `tools/gen_act1.py` — tambah EXT paw, content paw di Unit7, handling kind paw
- `scenes/levels/Act1.tscn` — regenerated dengan paw
- `art/README.md` — dokumentasi props baru
- `project.godot` — daftarkan AnimalThemeManager

## Cara Verifikasi Fix

1. Buka project di Godot 4.3+
2. Jalankan `tests/test_animal_theme.gd` sebagai scene (atau via command line)
3. Atau mainkan Act1 — di Unit 7 seharusnya ada 2 paw prints yang visible dengan z_index benar
4. Di Mia's room (Unit6), CardsMinigame dengan tema animal — simbol paw harus muncul sebagai icon, bukan kotak kosong
5. Saat flashlight mati / lucidity rendah, paw harus tetap terlihat minimal 35% alpha, tidak hilang total

## Testing

```gdscript
# tests/test_animal_theme.gd
# 8 test cases, semua harus PASS
```

## Changelog Entry
Lihat `CHANGELOG.md` v0.9.1 untuk detail lengkap.

## Catatan untuk Artist
- Drop file `paw.png` 32x32 dengan transparent background
- Pastikan import settings: Filter Off, Mipmaps Off (pixel art)
- Setelah tambah file, buka Godot sekali agar .import ter-generate
