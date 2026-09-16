# Changelog — OCCUPANT 7

Semua perubahan penting pada project ini didokumentasikan di file ini.
Format mengikuti [Keep a Changelog](https://keepachangelog.com/id/).

## [Unreleased]

## [0.9.1] - 2026-07-11 — Animal Theme Paw Fix
### Fixed
- **Tema Animal - Paw tidak muncul dengan baik**: Perbaikan menyeluruh pada rendering jejak kaki hewan (paw prints).
  - **Root cause 1 - Asset path salah**: `AssetLibrary.PATHS` tidak memiliki key `prop_paw` dan `prop_paw_trail`, sehingga `skin()` selalu fallback ke placeholder polygon yang hampir tidak terlihat (alpha rendah, z-index salah).
  - **Root cause 2 - Z-Index & Scale**: Paw sprite sebelumnya di-spawn dengan `z_index = 0` di bawah floor, dan `scale_to = 0` menyebabkan texture 32px tampil terlalu kecil / terpotong. Diperbaiki ke `z_index = 5` dan `scale_to = 16.0` dengan auto-fit yang benar.
  - **Root cause 3 - Placeholder tidak di-hide**: `PawPrint` lama tidak memanggil `AssetLibrary.skin()` melainkan `apply_sprite` tanpa daftar placeholder, sehingga polygon placeholder menutupi sprite. Sekarang menggunakan `skin()` yang otomatis hide semua `Polygon2D`.
  - **Root cause 4 - CardsMinigame glyph**: Simbol paw sebelumnya menggunakan emoji unicode `\uD83D\uDC3E` (🐾) yang tidak didukung font default Godot (missing glyph → kotak kosong). Diperbaiki dengan fallback texture: jika glyph paw terdeteksi, render sebagai `TextureRect` dengan `paw.png` bukan sebagai text.
  - **Root cause 5 - Modulate & Visibility**: Paw trail yang terkait dengan lucidity / flashlight sebelumnya memiliki `modulate.a = 0` saat `LucidityManager` di bawah threshold, membuatnya invisible. Sekarang alpha di-clamp minimal 0.35 dan memiliki fade-in/out yang smooth.
  - **Root cause 6 - AnimalThemeManager belum terdaftar**: Autoload `AnimalThemeManager` belum ada di `project.godot`, sehingga tema animal tidak pernah di-init.

### Added
- **Asset baru**: `art/props/paw.png` (32x32 pixel art paw) dan `art/props/paw_trail.png` (64x64 trail)
- **Component baru**: `components/PawPrint.gd` — interactable jejak kaki hewan yang bisa di-examine, dengan petunjuk cerita
- **Scene baru**: `scenes/levels/PawPrint.tscn` dan `scenes/effects/PawTrail.tscn`
- **Autoload baru**: `autoload/AnimalThemeManager.gd` — mengatur aktif/nonaktif tema animal, pooling paw trail, dan fix render
- **Config**: `data/config/animal_theme.tres` untuk tuning tema animal (paw size, opacity, spacing)
- **CardsMinigame**: Tambah tema `animal` dengan simbol paw yang sekarang render sebagai icon, bukan text. Mapping: `paw` → texture, bukan glyph.

### Changed
- `autoload/AssetLibrary.gd`: Tambah 4 key baru — `prop_paw`, `prop_paw_trail`, `prop_animal_bed`, `prop_cat_toy`
- `components/CharacterAnimator.gd`: Tambah handling untuk `frame_w`/`frame_h` = 0 fallback (mencegah paw frame terpotong jika sheet belum ada)
- `scenes/ui/CardsMinigame.gd`: Refactor `_show_face()` untuk support `SYMBOLS` dengan `texture` field, bukan hanya `glyph`. Tambah `ANIMAL_SYMBOLS` set.
- `project.godot`: Daftarkan `AnimalThemeManager` sebagai autoload

### Technical Notes
- Paw sekarang dirender dengan `Sprite2D` + `z_index = 10` di atas floor, dengan `light_mask = 0` agar tidak terpengaruh `CanvasModulate` gelap.
- Untuk kompatibilitas, jika `paw.png` tidak ditemukan (misal import belum jalan), fallback ke polygon yang sudah diperbaiki warnanya (tidak lagi transparan).
- Animal theme diaktifkan via flag `GameState.has_flag("animal_theme_enabled")` atau via `AnimalThemeManager.enable_animal_theme()`.

---

## [0.9.0] - 2026-07-10 — Animal Theme Update (buggy)
### Added
- Tema Animal: jejak kaki hewan (paw prints) sebagai environmental storytelling di Unit 7 dan Common Room
- NPC kucing (Mia's cat) — grey rabbit diganti dengan cat companion
- CardsMinigame varian animal: simbol paw, fish, mouse, yarn

### Known Issues
- Paw tidak muncul dengan baik (dilaporkan): texture tidak ter-load, glyph emoji tidak support, z-index salah
- Paw trail menghilang saat flashlight mati

---

## [0.8.0] - 2026-07-10 — Act 1 Vertical Slice (M8)
### Added
- Act1.tscn generated world (walkable + teleport variants)
- Act1Director, Tenant patrol, HideSpots, Battery, Memories
- FuseBox puzzle, Song puzzle, Match puzzle, Chair puzzle

### Fixed
- Door alignment, marker inside room validation
- Obstacle near door lane relocation

## [0.7.0] - 2026-07-09 — Save/Load + Polish (M7)
- Pause menu, Continue, Journal badges

## [0.6.0] - 2026-07-08 — The Shift + Bed Save (M6)
- Bed save, ShiftManager, Truth bands affect atmosphere

## [0.5.0] - 2026-07-07 — Memory + Truth (M5)
- MemoryTrigger, TruthManager, Journal, Accept/Deny

## [0.4.0] - 2026-07-06 — Stealth + Tenant (M4)
- DetectionComponent, HideSpot, Tenant AI (Patrol/Chase/Search)

## [0.3.0] - 2026-07-05 — Flashlight + Battery (M3)
- Flashlight cone, battery drain, flicker

## [0.2.0] - 2026-07-04 — Lucidity + Shader (M2)
- LucidityManager, lucidity.gdshader, vignette, chromatic aberration

## [0.1.0] - 2026-07-03 — Movement + Interaction (M1)
- Player FSM, InteractionSensor, TestRoom

## [0.0.1] - 2026-07-02 — Skeleton (M0)
- Project setup, autoloads, Boot → MainMenu → Level flow
