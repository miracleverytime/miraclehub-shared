# Miracle Hub — Template Developer Guide

Template untuk membangun hub Roblox (Luau) dengan **UI/UX dan struktur yang
konsisten** di semua map/game. Folder ini berisi skeleton lengkap dari semua
module plus panduan ini (`AGENTS.md`).

> Gunakan file GAG2 asli (`loader.lua`, `core.lua`, `ui.lua`, `ui.mobile.lua`,
> `ultralow.lua`, `logic.lua`, `pages.lua`, `bootstrap.lua`) di root repo
> sebagai **referensi implementasi penuh** — template ini adalah versi
> yang sudah "dikosongkan" dari hal spesifik-game, siap diisi untuk map baru.

---

## 1. Golden Rules (JANGAN dilanggar)

1. **UI/UX identik antar hub.** Jangan ubah palette (Neo), ukuran font,
   spacing, radius, interaction states, layout. Semua itu adalah identitas
   Miracle Hub. Yang boleh berbeda hanya: **teks sidebar, nama game, logika,
   fitur, dan isi halaman**.
2. **Jangan hardcode daftar item/ID di logic/pages.** Semua data game taruh di
   `ctx.Data` (core.lua), lalu logic/pages membacanya dari sana.
3. **Setiap loop wajib pakai session guard** (`while _G._MiracleHubSession ==
   SESSION do`), bukan `while true`, supaya re-inject tidak bikin loop dobel.
4. **Bungkus semua akses instance/remote dengan `pcall`.** Executor dan
   game-nya tidak pernah bisa dipercaya.
5. **Jangan ubah `_G._MiracleHubSession`, `_G._MiracleHubIsMobile`, nama
   ScreenGui `"MiracleHub"`, atau brand `MIRACLEHUB`** — itu sistem bersama.

---

## 2. Arsitektur Dual-Base

Satu tabel `ctx` dibagikan ke semua module. `loader.lua` mengambil module dari
dua repositori berbeda secara berurutan:
- **`SHARED_BASE`**: Framework UI & sistem inti (`MiracleHub-Shared`)
- **`GAME_BASE`**: Logika & konfigurasi game target (`MiracleHub-<MapName>`)

```
                         loader.lua (di-inject user)
                                     │
         ┌───────────────────────────┴───────────────────────────┐
         ▼                                                       ▼
   [ SHARED_BASE ]                                         [ GAME_BASE ]
(github.../MiracleHub-Shared/)                         (github.../MiracleHub-<Map>/)
  ├── ui.lua / ui.mobile.lua                             ├── core.lua
  ├── ultralow.lua                                       ├── logic.lua
  └── bootstrap.lua                                      └── pages.lua
```

| Module | Urutan | Sumber Host | Peran |
|---|---|---|---|
| `loader.lua` | Entry | `GAME_BASE` | Fetch chain, delay executor, loading screen updater |
| `core.lua` | 1 | `GAME_BASE` | Nama game, konfigurasi tab/sidebar, data remote, States |
| `ui.lua` / `ui.mobile.lua` | 2 | `SHARED_BASE` | Framework UI (desktop/mobile) data-driven |
| `ultralow.lua` | 3 | `SHARED_BASE` | Optimasi grafis ekstrem + hook `GameCleanup` |
| `logic.lua` | 4 | `GAME_BASE` | Remote firing, automation loops, anti-AFK, fly |
| `pages.lua` | 5 | `GAME_BASE` | Pembangunan komponen halaman via `ctx.registerPage` |
| `bootstrap.lua` | 6 | `SHARED_BASE` | Binding event, search, window drag, modal close, reveal |

---

## 3. Quick Start (Map Baru — Arsitektur Dual-Base)

Repo per-map kamu sekarang **hanya berisi 4 file**:
`loader.lua`, `core.lua`, `logic.lua`, dan `pages.lua`.

1. **Buat repo baru untuk map target** (misal `MiracleHub-BladeBall`).
2. **Salin 4 file**:
   - `loader.lua` -> sesuaikan `GAME_BASE` (dan `SHARED_BASE` jika pakai user GitHub sendiri).
   - `core.lua` -> isi `ctx.GAME_NAME`, `ctx.PAGES_CONFIG`, `ctx.SEARCH_ITEMS`, `Data.*`, dan `ctx.States`.
   - `logic.lua` -> tulis helper & loop otomatisasi.
   - `pages.lua` -> bangun UI tiap tab yang didaftarkan.
3. **Riset game target lewat MCP** (lihat §6).
4. **Test** (lihat §8).

---

## 4. Checklist Per-File

### `loader.lua` (di repo Map)
- [ ] `GAME_BASE` -> URL raw GitHub repo map ini.
- [ ] `SHARED_BASE` -> URL raw GitHub repo `MiracleHub-Shared`.

### `core.lua` (di repo Map)
- [ ] `ctx.GAME_NAME` (nama game).
- [ ] `ctx.PAGES_CONFIG` (daftar menu navigasi & icon).
- [ ] `ctx.SEARCH_ITEMS` (kata kunci pencarian).
- [ ] `ctx.ACTIVE_LOOP_KEYS` & `ctx.ACTIVE_LOOP_LABELS` (stat aktif).
- [ ] `Data.*` (item & packet ID remote).
- [ ] Remotes: `ctx.PacketRemote`, `ctx.Networking`.
- [ ] `ctx.States` (state default).

### `logic.lua` (di repo Map)
- [ ] Helper game & loop task.spawn dengan session guard.
- [ ] (Opsional) Daftarkan `ctx.UltraLow.GameCleanup = function() ... end`.

### `pages.lua` (di repo Map)
- [ ] `ctx.registerPage` untuk tiap nama halaman di `ctx.PAGES_CONFIG`.

---

## 5. Invariant UI/UX (dijaga antar hub)

- **Palette Neo** (di-override oleh `ui.lua`/`ui.mobile.lua`): gunmetal
  gelap + accent teal `#4DD6C9`. Jangan ganti warna accent.
- **Typography**: `Enum.Font.Code` untuk data/label, `Gotham` body,
  `GothamBold` judul.
- **Component builder**: selalu pakai `UI.CreateToggle/CreateSlider/
  CreateSectionCard/CreateDropdown/CreateMultiSelect/CreateActionButton/
  CreateInfoText/CreateStatRow` — jangan buat UI manual kalau ada builder-nya.
- **Loading flow**: `loader.lua` → bar → reveal → `SetActivePage`. Jangan ubah.
- **Keybind baku**: `Insert` = minimize/toggle, `F` = fly.
- **Notify**: `UI.Notify(title, msg, color)` untuk semua feedback.

---

## 6. Riset Game Target via MCP

> **ALUR UTAMA**: agent TIDAK menulis logika secara asal. Agent MENGGALI
> struktur game lewat **MCP** (koneksi agent ↔ DataModel client), lalu
> **menempel hasilnya ke `TODO(map)`** di template. Template menyediakan
> struktur; MCP menyediakan data game.

MCP dipakai untuk: list service, `GetChildren`/`GetDescendants`, baca Source
Script/ModuleScript, baca Attribute instance, dan cari instance by name/class
(`FindFirstChild`/`FindFirstChildOfClass`).

### Aturan emas riset
1. Selalu mulai dari `ReplicatedStorage` (tempat remote + data + module game
   berbagi) lalu `StarterPlayerScripts` (controller client) lalu `Workspace`
   (struktur instance dunia).
2. Jangan menebak nama — **konfirmasi via MCP** (baca Attribute & Source),
   baru tulis ke file.
3. Setiap temuan MCP harus berakhir di file & lokasi yang jelas (tabel di
   bawah). Jangan biarkan hasil riset "menggantung" di percakapan.

### Pemetaan: "cari apa di MCP" → "tempel ke mana"

| # | Cari di MCP | Tempel ke | TODO(map) di |
|---|---|---|---|
| 1 | `ReplicatedStorage` → folder `SharedModules`/`Packet` → `RemoteEvent`/`RemoteFunction`, baca **Attribute**-nya (packet ID angka) | `Data.PACKET` | `core.lua` |
| 2 | Module `Networking` (mis. `ReplicatedStorage.SharedModules.Networking`) — baca Source, catat fungsi send/fire + signature | `ctx.Networking` + `Logic.FirePacket` | `core.lua` + `logic.lua` |
| 3 | Module data statis (`SeedData`/`GearShopData`/`CrateData`/`SellValueData` dll) — baca Source, ekstrak daftar & harga | `Data.*` | `core.lua` |
| 4 | `Players.LocalPlayer` → `GetAttribute` (PlotId, MaxFruitCapacity, dll) | `ctx.States` / helper player | `core.lua` |
| 5 | `StarterPlayerScripts/Controllers/...` — baca Source controller untuk alur (equip/harvest/buy) & path instance | helper di `Logic` + loop | `logic.lua` |
| 6 | `Workspace` → struktur dunia (folder plot/base, model item, part fungsional) | helper `Logic.Get*` + `ultralow` | `logic.lua` + `ultralow.lua` |
| 7 | Folder/target ESP (player/items/drops/NPC) | `ESP SYSTEM` | `logic.lua` |
| 8 | Daftar item untuk dropdown/multiselect UI | `Data.*` lalu dipanggil `CreateDropdown`/`CreateMultiSelect` | `core.lua` + `pages.lua` |

### Contoh sesi (pola percakapan agent)
1. "List `ReplicatedStorage`" → temukan `SharedModules/Packet` → baca
   Attribute `RemoteEvent` → dapat `Data.PACKET = { PlantSeed = 9, ... }`.
2. "Baca Source `SharedModules/Networking`" → catat `SendPacket(packetId, ...)`
   → tulis `Logic.FirePacket` di `logic.lua`.
3. "Baca Source `SharedModules/SeedData`" → ekstrak daftar + harga → isi
   `Data.SEEDS` / `Data.SELL_VALUE_DATA` di `core.lua`.
4. "`Workspace` → `FindFirstChild("Gardens")` → `GetChildren`" → tulis
   `Logic.GetMyPlot()` di `logic.lua`.
5. `pages.lua`: daftar dari `Data.SEEDS` masuk ke `CreateMultiSelect`.

### Catatan tambahan
- Folder `script-ingame/` (dump decompile GAG2) tetap bisa dipakai sebagai
  referensi LINTAS-MAP untuk memahami pola umum (naming convention, struktur
  remote, dsb.), tapi untuk map baru hasil risetnya WAJIB via MCP agar selalu
  akurat dengan versi game terbaru.
- Kalau MCP tidak bisa baca Source tertentu (script server-only), tandai
  sebagai "tidak terkonfirmasi" dan jangan hardcode nilai tebak-tebakan —
  tulis komentar `-- TODO(map): konfirmasi via MCP` di titik tersebut.

---

## 7. Konvensi & Pola

### Session guard (WAJIB)
```lua
task.spawn(function()
    while _G._MiracleHubSession == SESSION do
        if States.autoX then
            -- 1 aksi + pcall + delay
            task.wait(States.xDelay or 0.05)
        else
            task.wait(0.5)
        end
    end
end)
```

### State
- Nama camelCase, default aman (`false`/`0`/`{}`/nilai tengah).
- Multi-select SELALU `{}` (table), jangan `nil`.
- `CreateToggle(parent, "Label", "stateKey")` membaca/menulis `States[stateKey]`.

### Remote
- Satu fungsi terpusat `Logic.FirePacket(id, ...)` dengan fallback
  `Networking` → `PacketRemote`, semuanya dibungkus `pcall`.
- Rate-limit: delay antar fire + adaptive backoff bila server menolak.

### Cache
- Data hasil require/scan mahal di-cache (pola `_cache` + `_loaded`), jangan
  dipanggil tiap siklus loop.

### Namespace Isolation (`_G` & ScreenGui)
Agar tidak terjadi tabrakan runtime bila ada 2 script berbeda atau bila executor
menyimpan `_G` melintasi teleport game:
- Default global session: `_G._MiracleHubSession` (aman jika 1 script aktif per game).
- Jika membuat script untuk sub-map atau multi-script dalam 1 place: gunakan prefix
  unik per map di `core.lua`, contoh: `_G._MH_GAG2_Session` atau `_G._MH_MapName_Session`.
- Platform cache: `_G._MiracleHubIsMobile` (dibagikan untuk deteksi touch).

### Marker `TODO(map)`
- Semua hal spesifik-game ditandai `-- TODO(map):`. Sebelum release, pastikan
  tidak ada `TODO(map)` tersisa: `rg "TODO\\(map\\)"`.

---

## 8. Testing Checklist

- [ ] **Desktop**: inject → loading → reveal → semua halaman render.
- [ ] **Mobile**: inject → versi `ui.mobile.lua` → layout pas, tap target ≥32px.
- [ ] **Re-inject** (inject ulang tanpa relog): tidak ada loop dobel, GUI lama
      hilang, platform tidak "flip" desktop↔mobile.
- [ ] **Ultra Low** → re-inject: tetap mobile/desktop benar (cache `_G`).
- [ ] Toggle semua fitur ON→OFF→ON: state kembali benar, tidak ada error.
- [ ] Tutup hub → loop berhenti (session guard jalan).

---

## 9. Pitfall Umum (pelajaran dari GAG2)

- **Deteksi mobile**: pakai `UserInputService.TouchEnabled` saja (cache di
  `_G._MiracleHubIsMobile`); `MouseEnabled` tidak reliable di beberapa
  executor (Delta/Codex/Fluxus/Arceus) setelah loading berat.
- **Re-inject loop dobel**: selalu session guard; increment `_G._MiracleHubSession`
  di core.
- **Closure patch / BytecodePatchWatcher**: beberapa executor butuh delay
  sebelum/sesudah `loadstring` (sudah ditangani `preDelay`/`postDelay` di loader).
- **BOM UTF-8**: strip `\239\187\191` sebelum `loadstring`.
- **Respawn**: humanoid di-reassign di `CharacterAdded`; reset cache default
  (walkspeed/jump) supaya re-capture.
- **Remote refresh**: simpan `PacketRemote`/`Networking` sebagai local mutable,
  refresh bila nil saat runtime.
- **Rate limit server**: fire terlalu cepat → kena kick/rate-limit; beri delay.

---

## 10. Struktur File Template

```
template/
├── AGENTS.md        ← panduan ini
├── loader.lua
├── core.lua
├── ui.lua
├── ui.mobile.lua
├── ultralow.lua
├── logic.lua
├── pages.lua
└── bootstrap.lua
```
