# Miracle Hub — Shared Framework & Universal Loader

Repository ini berfungsi sebagai **Central Host & Universal Entry Point** untuk seluruh ekosistem script Miracle Hub.

## Modul Terpusat:
- **`loader.lua`**: Universal Smart Loader (Auto-detect PlaceId, Key System verification hook, fallback handler).
- **`ui.lua`**: Framework UI desktop (Neo Theme, Data-Driven).
- **`ui.mobile.lua`**: Framework UI mobile touch-optimized (Data-Driven).
- **`ultralow.lua`**: Optimasi grafis ekstrem + hook `GameCleanup`.
- **`bootstrap.lua`**: Window drag, modal close, minimize/restore, search box, reveal animation.
- **`fallback/`**: Modul Universal Fallback (`core.lua`, `logic.lua`, `pages.lua`) yang dimuat otomatis jika user inject di map yang belum di-develop.

---

## 🚀 Cara Inject (1 URL untuk Semua Game):
User hanya perlu mengeksekusi 1 script ini:
```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/miracleverytime/miraclehub-shared/main/loader.lua"))()
```

---

## 🛡️ Alur Kerja Universal:
1. **Game Terdaftar**: `loader.lua` mencocokkan `game.PlaceId` di `GAME_REGISTRY` → memuat `core`, `logic`, `pages` dari repo map yang sesuai.
2. **Game Belum Terdaftar**: `loader.lua` otomatis memuat **Fallback Menu** dari `fallback/` (fitur bawaan Roblox: WalkSpeed, Jump, Fly, ESP, Anti-AFK + Info cara request map di Discord).

---

## 🛠️ Menambahkan Game/Map Baru:
1. Buat repo map baru menggunakan template dari **`MiracleHub-Template`** (berisi `core.lua`, `logic.lua`, `pages.lua`).
2. Daftarkan `PlaceId` game di tabel `GAME_REGISTRY` pada file `loader.lua` di repo ini:
```lua
local GAME_REGISTRY = {
    [PLACE_ID_GAME] = "https://raw.githubusercontent.com/miracleverytime/MiracleHub-NamaMap/main/",
}
```
