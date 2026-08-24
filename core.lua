-- ======================================================================
-- Miracle Hub — core.lua  [TEMPLATE]
-- Foundation module: services, player refs, Colors, game Data, States.
-- Loaded FIRST. Fills the shared `ctx` table that every other module reads.
--
-- Usage (from loader): require-style via loadstring
--   local core = loadstring(game:HttpGet(BASE .. "core.lua"))()
--   core(ctx)
--
-- CARA PAKAI TEMPLATE INI:
--   Cari semua marker  TODO(map)  — itu bagian yang WAJIB disesuaikan
--   dengan game/map target. Sisanya generic dan jangan diubah agar
--   UI/UX konsisten antar semua hub.
-- ======================================================================

return function(ctx)
    -- ====================== SERVICES ======================
    local Players              = game:GetService("Players")
    local TweenService         = game:GetService("TweenService")
    local UserInputService      = game:GetService("UserInputService")
    local RunService           = game:GetService("RunService")
    local CollectionService    = game:GetService("CollectionService")
    local ReplicatedStorage    = game:GetService("ReplicatedStorage")
    local TeleportService      = game:GetService("TeleportService")
    local HttpService          = game:GetService("HttpService")

    ctx.Players           = Players
    ctx.TweenService      = TweenService
    ctx.UserInputService  = UserInputService
    ctx.RunService        = RunService
    ctx.CollectionService = CollectionService
    ctx.ReplicatedStorage = ReplicatedStorage
    ctx.TeleportService   = TeleportService
    ctx.HttpService       = HttpService

    -- ====================== PLATFORM DETECTION ======================
    -- Harus diset di core (sebelum ui_mobile / ui dipanggil) supaya
    -- bootstrap.lua bisa masuk ke branch mobile yang benar saat reinject.
    -- FIX: pakai cache _G (sama seperti loader.lua) supaya re-inject setelah
    -- Ultra Low aktif TIDAK flip ke desktop karena MouseEnabled berubah-ubah
    -- di beberapa executor mobile.
    ctx.isMobile = _G._MiracleHubIsMobile
    if ctx.isMobile == nil then
        ctx.isMobile = UserInputService.TouchEnabled
        _G._MiracleHubIsMobile = ctx.isMobile
    end

    -- ====================== PLAYER REFS ======================
    local player    = Players.LocalPlayer
    local playerGui = player:WaitForChild("PlayerGui")
    local character = player.Character or player.CharacterAdded:Wait()
    local humanoid  = character:WaitForChild("Humanoid")

    ctx.player    = player
    ctx.playerGui = playerGui
    ctx.character = character
    ctx.humanoid  = humanoid

    -- ====================== SESSION GUARD ======================
    -- Kill semua loop dari inject sebelumnya (cegah double loop).
    -- JANGAN ganti nama key _G._MiracleHubSession — dipakai oleh semua
    -- module sebagai guard `while _G._MiracleHubSession == SESSION do`.
    _G._MiracleHubSession = (_G._MiracleHubSession or 0) + 1
    ctx.SESSION = _G._MiracleHubSession

    -- Remove existing GUI if any
    -- "MiracleHub" adalah nama brand hub (sama di semua map) — biarkan.
    local existingGui = playerGui:FindFirstChild("MiracleHub")
    if existingGui then existingGui:Destroy() end

    -- ====================== COLORS ======================
    -- Palette dasar. ui.lua / ui.mobile.lua akan OVERRIDE dengan Neo
    -- palette — JANGAN ubah bagian ini supaya konsisten antar hub.
    ctx.Colors = {
        Background = Color3.fromRGB(12, 12, 14),
        BackgroundLight = Color3.fromRGB(20, 20, 24),
        BackgroundLighter = Color3.fromRGB(30, 30, 36),
        Surface = Color3.fromRGB(40, 40, 48),
        SurfaceLight = Color3.fromRGB(55, 55, 65),
        Border = Color3.fromRGB(60, 60, 72),
        BorderLight = Color3.fromRGB(80, 80, 95),
        TextPrimary = Color3.fromRGB(255, 255, 255),
        TextSecondary = Color3.fromRGB(180, 180, 190),
        TextMuted = Color3.fromRGB(120, 120, 135),
        Accent = Color3.fromRGB(200, 200, 210),
        AccentHover = Color3.fromRGB(220, 220, 230),
        ToggleOn = Color3.fromRGB(80, 200, 120),
        ToggleOnDark = Color3.fromRGB(40, 100, 60),
        ToggleOff = Color3.fromRGB(40, 40, 48),
        ToggleKnob = Color3.fromRGB(255, 255, 255),
        SliderTrack = Color3.fromRGB(40, 40, 48),
        SliderFill = Color3.fromRGB(200, 200, 210),
        Success = Color3.fromRGB(50, 255, 100),
        Error = Color3.fromRGB(180, 80, 80),
        Warning = Color3.fromRGB(255, 200, 60),
        Gold = Color3.fromRGB(255, 215, 0),
        Electric = Color3.fromRGB(80, 160, 255),
        Rainbow = Color3.fromRGB(255, 100, 200),
        Frozen = Color3.fromRGB(100, 210, 255),
        BadgeRare = Color3.fromRGB(60, 120, 255),
        BadgeLegend = Color3.fromRGB(200, 100, 255),
    }

    -- ====================== HUB & GAME METADATA ======================
    -- TODO(map): Nama game target (ditampilkan di loading screen & profil akun)
    ctx.GAME_NAME   = "YOUR GAME NAME"
    ctx.HubVersion  = "v2.0.1"

    -- ====================== NAVIGATION DEFINITION (DATA-DRIVEN) ======================
    -- TODO(map): Konfigurasi navigasi sidebar. ui.lua & ui.mobile.lua akan
    -- membaca tabel ini secara dinamis untuk membangun menu navigasi.
    -- Format tiap item: { name = "NamaPage", icon = "rbxassetid://..." atau "unicode", section = "HEADER_NAME" }
    ctx.PAGES_CONFIG = {
        { name = "Automation", icon = "rbxassetid://94453083847569",  unicode = "\226\154\153", section = "MAIN" },
        { name = "Inventory",  icon = "rbxassetid://132085929213539", unicode = "\226\151\143", section = "MAIN" },
        { name = "Show",       icon = "rbxassetid://119728161663428", unicode = "\226\151\142", section = "MAIN" },
        { name = "Misc",       icon = "rbxassetid://84735219386165",  unicode = "\226\152\134", section = "MISC" },
        { name = "Settings",   icon = "rbxassetid://70852659887126",  unicode = "\226\154\153", section = "MISC" },
    }

    -- ====================== SEARCH KEYWORDS ======================
    -- TODO(map): Keyword pencarian yang memetakan string query ke nama halaman.
    ctx.SEARCH_ITEMS = {
        {"automation", "Automation"}, {"auto", "Automation"},
        {"inventory", "Inventory"}, {"bag", "Inventory"}, {"item", "Inventory"},
        {"esp", "Show"}, {"visual", "Show"}, {"highlight", "Show"},
        {"walk", "Misc"}, {"speed", "Misc"}, {"fly", "Misc"}, {"jump", "Misc"},
        {"settings", "Settings"}, {"config", "Settings"},
    }

    -- ====================== ACTIVE LOOPS TRACKING ======================
    -- TODO(map): State boolean yang dihitung sebagai "Active Loops" di statistik profil.
    ctx.ACTIVE_LOOP_KEYS = {
        "fly", "lockWalkSpeed", "lockJumpPower", "infiniteJump",
        "fullBright", "noFog", "noShadows", "espPlayers",
        "antiAfk",
    }
    ctx.ACTIVE_LOOP_LABELS = {
        fly               = "Fly",
        lockWalkSpeed     = "Lock Walk Speed",
        lockJumpPower     = "Lock Jump Power",
        infiniteJump      = "Infinite Jump",
        fullBright        = "Full Bright",
        noFog             = "No Fog",
        noShadows         = "No Shadows",
        espPlayers        = "ESP Players",
        antiAfk           = "Anti AFK",
    }

    -- ====================== GAME DATA ======================
    -- TODO(map): ISI tabel-tabel ini dari hasil decompile/scanner game
    -- target (lihat AGENTS.md bagian "Riset Game Target"). Contoh pola
    -- (dari hub Grow A Garden 2):
    --
    --   Data.SEEDS  = { "Carrot", "Strawberry", ... }      -- daftar item shop
    --   Data.CRATES = { "Bridge Crate", ... }               -- kategori item lain
    --   Data.SELL_VALUE_DATA = { Carrot = 5, ... }          -- harga base
    --   Data.PACKET = { PlantSeed = 9, SellFruit = 167 }    -- packet ID remote
    --
    -- Semua key bebas — yang penting pages.lua & logic.lua membaca dari
    -- sini (JANGAN hardcode daftar item di dalam logic/pages).
    local Data = {}

    -- TODO(map): contoh — daftar item utama game (ganti nama & isi sesuai game)
    Data.ITEMS = {}

    -- TODO(map): packet ID RemoteEvent/RemoteFunction game.
    -- Cara dapat: scan attribute RemoteEvent di ReplicatedStorage atau
    -- capture buffer dari decompile controller game.
    Data.PACKET = {}

    ctx.Data = Data

    -- ====================== PLAYER ATTRIBUTES ======================
    -- TODO(map): attribute penting milik LocalPlayer untuk game ini.
    -- Contoh GAG2:
    --   ctx.MY_PLOT_ID = player:GetAttribute("PlotId") or 6
    -- Kalau game tidak punya konsep plot/base, hapus saja — tapi update
    -- juga bootstrap.lua (Notify akhir) & ultralow.lua yang mungkin memakainya.

    -- ====================== REMOTE REFERENCES ======================
    -- TODO(map): cari RemoteEvent/RemoteFunction utama + module Networking
    -- game. Contoh GAG2:
    --
    --   ctx.PacketRemote = ReplicatedStorage.SharedModules.Packet:FindFirstChild("RemoteEvent")
    --   pcall(function() ctx.Networking = require(ReplicatedStorage.SharedModules.Networking) end)
    --
    -- Selalu bungkus require() dengan pcall — beberapa executor gagal
    -- require ModuleScript tertentu.
    ctx.PacketRemote = nil
    ctx.Networking   = nil

    -- ====================== STATES ======================
    -- Semua toggle/slider/option UI disimpan di sini. pages.lua membaca
    -- & menulis via key string (CreateToggle(parent, label, "stateKey")).
    --
    -- Aturan:
    --   1. State GENERIC (movement/visual/settings) di bawah JANGAN diubah
    --      karena dipakai oleh skeleton pages.lua & logic.lua.
    --   2. Tambah state fitur game di blok TODO(map) dengan default aman
    --      (false / 0 / {} / nilai tengah).
    --   3. State multi-select SELALU table kosong {}, bukan nil.
    ctx.States = {
        -- Player (generic — dipakai skeleton Misc/logic)
        lockWalkSpeed = false,
        walkSpeed = 31,
        lockJumpPower = false,
        jumpPower = 50,
        infiniteJump = false,
        fly = false,
        flySpeed = 25,
        antiAfk = true,
        -- Visuals (generic — dipakai skeleton Show/logic)
        espPlayers = false,
        fullBright = false,
        brightness = 5,
        noFog = false,
        noShadows = false,
        -- Settings (generic — dipakai bootstrap/ui)
        minimizeToTray = false,
        showNotifications = true,

        -- TODO(map): state fitur spesifik game ini. Contoh pola:
        -- autoExample       = false,   -- toggle utama
        -- exampleDelay      = 0.05,    -- delay antar aksi
        -- exampleLoopDelay  = 2.0,     -- delay antar siklus loop
        -- exampleTargets    = {},      -- multi-select item target
        -- exampleAll        = false,   -- "targetkan semua" switch
        -- notifyExample     = true,    -- notif fitur
    }

    return ctx
end
