-- ======================================================================
-- Miracle Hub — ultralow.lua  [TEMPLATE]
-- "Ultra Low Graphic Mode" module.
-- Loaded SETELAH core (sebelum ui) ATAU dipanggil on-demand dari pages.
--
-- Cara pakai dari loader/bootstrap:
--   local ultralow = loadstring(game:HttpGet(BASE .. "ultralow.lua"))()
--   ultralow(ctx)
--
-- Cara pakai langsung dari pages.lua (jika sudah di-load sebelumnya):
--   ctx.UltraLow.Apply()
--
-- Filosofi:
--   - ONE-WAY: setelah aktif, TIDAK menyimpan state apapun untuk restore.
--     Player harus relog agar scene kembali normal.
--   - Sesadar mungkin menghapus VISUAL objects, bukan fungsional objects.
--     CollisionBlock, HarvestPart, Base, dsb. TIDAK dihapus.
--   - Dilakukan dalam coroutine bertahap agar tidak freeze client.
--
-- CARA PAKAI TEMPLATE INI:
--   Bagian GENERIC (batch processor, lighting/weather strip, render
--   quality, dekorasi global) sudah jadi. Bagian TODO(map) adalah tempat
--   kamu menulis pembersihan spesifik dunia game target (folder plot,
--   model tanaman, clutter map, dsb.) — lihat ultralow.lua GAG2 asli
--   sebagai referensi lengkap.
-- ======================================================================

return function(ctx)
    local States = ctx.States

    -- ================================================================
    -- HELPER: yield-safe batch processor
    -- ================================================================
    local BATCH_SIZE   = 50     -- objek per batch sebelum task.wait
    local BATCH_YIELD  = 0.01   -- detik antar batch

    local function ProcessBatch(list, fn)
        local count = 0
        for _, v in ipairs(list) do
            pcall(fn, v)
            count = count + 1
            if count % BATCH_SIZE == 0 then
                task.wait(BATCH_YIELD)
            end
        end
    end

    -- ================================================================
    -- HELPER: Safely get a service
    -- ================================================================
    local function GetSvc(name)
        local ok, svc = pcall(function() return game:GetService(name) end)
        return ok and svc or nil
    end

    -- ================================================================
    -- MODULE NAMESPACE
    -- ================================================================
    local UltraLow = {}
    ctx.UltraLow   = UltraLow

    -- Status flag (hanya informatif, tidak dipakai untuk restore)
    UltraLow.Active = false

    -- ================================================================
    -- TODO(map): PEMBERSIHAN DUNIA GAME (GAME-SPECIFIC)
    -- ================================================================
    -- Tulis fungsi-fungsi pembersihan spesifik di sini. Referensi pola
    -- dari GAG2 (liat ultralow.lua asli):
    --   RemoveOtherPlayerPlants() → hapus tanaman/objek milik player lain
    --   RemoveMutationVFX()       → hapus effect/particle mutasi
    --   FlattenMyPlants()         → flatten model milik sendiri (transparent,
    --                               no shadow) — TANPA hapus part fungsional
    --                               (HarvestPart/CollisionBlock/Base)
    --   CleanupMapClutter()       → hapus clutter di folder "Map"
    --   StopNonEssentialScripts() → disable Script non-esensial
    --
    -- Contoh kerangka (whitelist part yang JANGAN dihapus):
    --
    --   local KEEP_PARTS = { HarvestPart = true, CollisionBlock = true, Base = true }
    --   local function FlattenMyPlants()
    --       local gardens = workspace:FindFirstChild("Gardens")
    --       ... loop model → flatten visual children (keep KEEP_PARTS) ...
    --   end

    -- ================================================================
    -- HAPUS / NONAKTIFKAN ATMOSPHERE & CUACA (GENERIC)
    -- ================================================================
    local function RemoveWeatherEffects()
        local lighting = game:GetService("Lighting")
        if not lighting then return end

        local effectsToRemove = {}
        for _, child in ipairs(lighting:GetChildren()) do
            if child:IsA("Atmosphere")
                or child:IsA("BloomEffect")
                or child:IsA("BlurEffect")
                or child:IsA("ColorCorrectionEffect")
                or child:IsA("DepthOfFieldEffect")
                or child:IsA("SunRaysEffect")
            then
                table.insert(effectsToRemove, child)
            end
        end
        for _, e in ipairs(effectsToRemove) do
            pcall(function() e:Destroy() end)
        end

        -- Nonaktifkan Sky (hapus objek Sky agar langit polos)
        for _, child in ipairs(lighting:GetChildren()) do
            if child:IsA("Sky") then
                pcall(function() child:Destroy() end)
            end
        end

        -- Set properti Lighting ke minimum:
        pcall(function()
            lighting.GlobalShadows    = false
            lighting.FogEnd           = 100000
            lighting.FogStart         = 100000
            lighting.Brightness       = 2
            lighting.Ambient          = Color3.fromRGB(128, 128, 128)
            lighting.OutdoorAmbient   = Color3.fromRGB(128, 128, 128)
            lighting.ClockTime        = 14   -- siang, cahaya bersih
            lighting.GeographicLatitude = 0
        end)
    end

    -- ================================================================
    -- TURUNKAN RENDER QUALITY & LOD (GENERIC)
    -- ================================================================
    local function LowerRenderQuality()
        local UserSettings = UserSettings()
        local gs = GetSvc("GraphicsSettings")

        pcall(function()
            if settings then
                settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
            end
        end)

        pcall(function()
            local ugs = UserSettings:GetService("UserGameSettings")
            if ugs then
                ugs.SavedQualityLevel = Enum.SavedQualitySetting.QualityLevel1
            end
        end)

        pcall(function()
            game.Workspace.StreamingEnabled = false
        end)
    end

    -- ================================================================
    -- HAPUS OBJEK DEKORASI DI WORKSPACE (GENERIC)
    -- ================================================================
    -- TODO(map): sesuaikan DECO_NAMES dengan nama folder dekorasi game target.
    local DECO_NAMES = {
        "Ambient", "Decorations", "Deco", "Props", "Clouds",
        "Skybox", "Weather", "Particles", "VFX", "Effects",
        "WaterEffect", "RainEffect", "WindEffect",
    }

    -- Daftar ClassName yang aman untuk dihapus (visual only)
    local SAFE_REMOVE_CLASS = {
        ParticleEmitter = true,
        Trail           = true,
        Smoke           = true,
        Fire            = true,
        Sparkles        = true,
        SelectionBox    = true,
        Decal           = true,
        Texture         = true,
        PointLight      = true,
        SpotLight       = true,
        SurfaceLight    = true,
    }

    local function RemoveDecorations()
        local workspace = game:GetService("Workspace")
        local toRemove  = {}

        for _, name in ipairs(DECO_NAMES) do
            local child = workspace:FindFirstChild(name, true)
            if child and not child:IsA("BasePart") and not child:IsA("Model") then
                table.insert(toRemove, child)
            end
        end

        for _, desc in ipairs(workspace:GetDescendants()) do
            if SAFE_REMOVE_CLASS[desc.ClassName] then
                -- Jangan hapus efek di karakter player sendiri
                local inCharacter = false
                local ancestor    = desc.Parent
                while ancestor do
                    if ancestor == game.Players.LocalPlayer.Character then
                        inCharacter = true
                        break
                    end
                    ancestor = ancestor.Parent
                end
                if not inCharacter then
                    table.insert(toRemove, desc)
                end
            end
        end

        ProcessBatch(toRemove, function(obj)
            if obj and obj.Parent then
                pcall(function() obj:Destroy() end)
            end
        end)
    end

    -- ================================================================
    -- HAPUS TEKSTUR DARI BASEPART (GENERIC - "decompress" texture)
    -- ================================================================
    -- TODO(map): sesuaikan folder yang di-skip (plot/base milik player).
    local function StripTextures()
        local workspace = game:GetService("Workspace")
        local targets   = {}

        for _, desc in ipairs(workspace:GetDescendants()) do
            if desc:IsA("BasePart") then
                local inCharacter = false
                local ancestor    = desc.Parent
                while ancestor do
                    if ancestor == game.Players.LocalPlayer.Character then
                        inCharacter = true
                        break
                    end
                    ancestor = ancestor.Parent
                end
                if not inCharacter then
                    table.insert(targets, desc)
                end
            end
        end

        ProcessBatch(targets, function(part)
            pcall(function()
                part.Material = Enum.Material.SmoothPlastic
                for _, c in ipairs(part:GetChildren()) do
                    if c:IsA("Decal") or c:IsA("Texture") then
                        c:Destroy()
                    end
                end
            end)
        end)
    end

    -- ================================================================
    -- FUNGSI UTAMA: Apply Ultra Low Graphic
    -- ================================================================
    function UltraLow.Apply()
        if UltraLow.Active then
            warn("[UltraLow] Sudah aktif, skip.")
            return
        end
        UltraLow.Active = true

        task.spawn(function()
            if ctx.UI and ctx.UI.Notify then
                ctx.UI.Notify(
                    "Ultra Low Graphic",
                    "Menerapkan... Ini tidak bisa di-undo tanpa relog.",
                    Color3.fromRGB(255, 200, 60),
                    5
                )
            end

            -- Update state agar visual loop di logic.lua juga ikut
            if ctx.States then
                ctx.States.noFog      = true
                ctx.States.noShadows  = true
                ctx.States.fullBright = true
                ctx.States.brightness = 2
            end

            -- Jalankan hook game-specific cleanup bila didaftarkan oleh logic.lua
            if type(UltraLow.GameCleanup) == "function" then
                pcall(function()
                    UltraLow.GameCleanup()
                end)
                task.wait(0.1)
            end

            task.spawn(RemoveWeatherEffects); task.wait(0.05)
            task.spawn(LowerRenderQuality);   task.wait(0.05)
            task.spawn(RemoveDecorations);    task.wait(0.2)
            task.spawn(StripTextures);        task.wait(0.3)

            task.wait(0.5)
            if ctx.UI and ctx.UI.Notify then
                ctx.UI.Notify(
                    "Ultra Low Graphic AKTIF",
                    "Scene sudah dioptimasi. Relog untuk kembali normal.",
                    Color3.fromRGB(80, 200, 120),
                    6
                )
            end
        end)
    end

    -- ================================================================
    -- EXPOSE ke ctx
    -- ================================================================
    ctx.UltraLow = UltraLow
    return ctx
end
