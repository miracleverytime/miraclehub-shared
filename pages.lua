-- ======================================================================
-- Miracle Hub — pages.lua  [TEMPLATE]
-- All page builders. Loaded FOURTH (after core, ui, logic, ultralow).
-- Registers each page via ctx.registerPage(name, builderFn).
--
-- STRUCTURE DEFAULT: 5 Pages (sama di semua hub untuk konsistensi)
--   1. Automation - semua automation loop game
--   2. Inventory  - inventory/item management
--   3. Show       - ESP/visuals/stats
--   4. Misc       - movement/fly/utilities (GENERIC, sudah jadi)
--   5. Settings   - config/general
-- (+ "Profile" desktop & "Main" mobile sudah built-in di ui.lua/ui.mobile.lua)
--
-- CARA PAKAI TEMPLATE INI:
--   1. Nama halaman di registerPage HARUS sama dengan sidebar ui.lua,
--      NAV_GROUPS ui.mobile.lua, dan pageMap bootstrap.lua.
--   2. Semua stateKey yang dipakai widget HARUS sudah ada di core.lua
--      (ctx.States) — kalau belum, tambah di sana dulu.
--   3. Halaman Misc di bawah sudah final (movement & fly generic).
--      Halaman lain: ganti isi section sesuai fitur game target
--      (cari marker TODO(map)).
-- ======================================================================

return function(ctx)
    local Colors            = ctx.Colors
    local States            = ctx.States
    local Data              = ctx.Data
    local player            = ctx.player
    local RunService        = ctx.RunService
    local GetActivePage     = ctx.GetActivePage

    local UI    = ctx.UI
    local Logic = ctx.Logic

    -- UI shorthands
    local Create             = UI.Create
    local CreateCorner       = UI.CreateCorner
    local CreateStroke       = UI.CreateStroke
    local CreateListLayout   = UI.CreateListLayout
    local Tween              = UI.Tween
    local Notify             = UI.Notify
    local CreateSectionCard  = UI.CreateSectionCard
    local CreateSubHeader    = UI.CreateSubHeader
    local CreateToggle       = UI.CreateToggle
    local CreateSlider       = UI.CreateSlider
    local CreateActionButton = UI.CreateActionButton
    local CreateDropdown     = UI.CreateDropdown
    local CreateDynamicDropdown = UI.CreateDynamicDropdown
    local CreateMultiSelect  = UI.CreateMultiSelect
    local CreateInfoText     = UI.CreateInfoText
    local CreateStatRow      = UI.CreateStatRow

    -- Logic shorthands
    -- TODO(map): tarik helper Logic yang sering dipakai, contoh:
    --   local GetMyPlot = Logic.GetMyPlot

    -- =========================================================
    -- POLA UMUM (dari GAG2)
    -- =========================================================
    -- 1. Section:  local _, content = CreateSectionCard(" Judul", layoutOrder, Colors.X)
    --    (spasi di depan judul memberi jarak icon; accentColor opsional)
    -- 2. Widget mengikat langsung ke States:
    --      CreateToggle(content, "Label", "stateKey")
    --      CreateToggle(content, "Label", "stateKey", "deskripsi", onToggleFn)
    --      CreateSlider(content, "Label", min, max, "stateKey")
    --      CreateDropdown(content, "Label", {"opsi1", "opsi2"}, "stateKey")
    --      CreateMultiSelect(content, "Label", itemList, "targetsTableKey")
    --      CreateActionButton(content, "Teks Tombol", function() ... end, Colors.X)
    --      CreateInfoText(content, "Judul", "penjelasan", Colors.TextMuted)
    --      local _, valLbl = CreateStatRow(content, "Label", "nilai", Colors.Accent)
    -- 3. Live-update UI (mis. progress/counter): spawn loop yang berhenti
    --    saat user pindah halaman:
    --      task.spawn(function()
    --          while GetActivePage() == "Automation" do
    --              task.wait(0.5)
    --              if GetActivePage() ~= "Automation" then break end
    --              pcall(function() valLbl.Text = ... end)
    --          end
    --      end)

    -- ====================== PAGE 1: AUTOMATION ======================
    ctx.registerPage("Automation", function()

        -- TODO(map): ganti section contoh ini dengan fitur automation game.
        -- Urutan rekomendasi (pola GAG2): farming/collecting dulu, lalu
        -- shop/buy, lalu sell, lalu fitur pendukung lain.
        local _, farmContent = CreateSectionCard(" Example Feature", 1, Colors.Success)

        CreateInfoText(farmContent, "Belum ada fitur",
            "Halaman ini untuk semua automation loop game target.\n" ..
            "Tambah state di core.lua, tulis loop di logic.lua,\nlalu buat widget-nya di sini.",
            Colors.TextMuted)

        -- Contoh widget (aktifkan setelah state & loop-nya ada):
        -- CreateToggle(farmContent, "Auto Example", "autoExample")
        -- CreateSlider(farmContent, "Delay", 0.05, 5, "exampleDelay", "s")
        -- CreateMultiSelect(farmContent, "Targets", Data.ITEMS, "exampleTargets")
    end)

    -- ====================== PAGE 2: INVENTORY ======================
    ctx.registerPage("Inventory", function()

        -- TODO(map): fitur inventory game (lihat/inspect item, equip,
        -- sort, scan, dsb.)
        local _, invContent = CreateSectionCard(" Inventory", 1, Colors.Gold)

        CreateInfoText(invContent, "Belum ada fitur",
            "Halaman ini untuk manajemen inventory/item game target.",
            Colors.TextMuted)
    end)

    -- ====================== PAGE 3: SHOW ======================
    ctx.registerPage("Show", function()

        -- ── Visuals (GENERIC — state sudah ada di core.lua) ──
        local _, visContent = CreateSectionCard(" Visuals", 1, Colors.Electric)

        CreateToggle(visContent, "Full Bright", "fullBright")
        CreateSlider(visContent, "Brightness", 1, 10, "brightness")
        CreateToggle(visContent, "No Fog", "noFog")
        CreateToggle(visContent, "No Shadows", "noShadows")

        -- ── ESP ──
        local _, espContent = CreateSectionCard(" ESP", 2, Colors.Accent)

        CreateToggle(espContent, "ESP Players", "espPlayers")
        -- TODO(map): tambah toggle ESP spesifik game (items, drops, NPC, dsb.)
        -- setelah sistem ESP-nya ditulis di logic.lua.
        CreateInfoText(espContent, "Catatan",
            "ESP spesifik game (item/drop/NPC) perlu ditulis dulu di logic.lua.",
            Colors.TextMuted)
    end)

    -- ====================== PAGE 4: MISC (GENERIC — FINAL) ======================
    ctx.registerPage("Misc", function()

        -- ═══════════════════════════════════════════════════════════
        -- Section 1:  Movement
        -- ═══════════════════════════════════════════════════════════
        local _, moveContent = CreateSectionCard(" Movement", 1, Colors.Electric)

        CreateToggle(moveContent, "Lock WalkSpeed", "lockWalkSpeed")
        CreateSlider(moveContent, "WalkSpeed", 1, 500, "walkSpeed")
        CreateToggle(moveContent, "Lock JumpPower", "lockJumpPower")
        CreateSlider(moveContent, "JumpPower", 1, 500, "jumpPower")
        CreateToggle(moveContent, "Infinite Jump", "infiniteJump")

        -- ═══════════════════════════════════════════════════════════
        -- Section 2:  Fly
        -- ═══════════════════════════════════════════════════════════
        local _, flyContent = CreateSectionCard(" Fly", 2, Colors.TextSecondary)

        CreateInfoText(flyContent, "Controls", "[F] Toggle Fly | [W/A/S/D] Move | [Space] Up | [Ctrl] Down")

        local _, _, setFlyVisual = CreateToggle(flyContent, "Fly", "fly",
            "Hold WASD to fly, Space=up, Ctrl=down",
            function(state)
                if ctx.ToggleFly then
                    ctx.ToggleFly(state)
                else
                    Notify("Misc", "Fly " .. (state and "ON" or "OFF"), state and Colors.Success or Colors.TextMuted)
                end
            end)

        ctx._setFlyVisual = setFlyVisual
        CreateSlider(flyContent, "Fly Speed", 1, 300, "flySpeed")

        -- TODO(map): tambah section utility spesifik game di bawah
        -- (teleport, server tools, dsb.)
    end)

    -- ====================== PAGE 5: SETTINGS ======================
    ctx.registerPage("Settings", function()

        local _, genContent = CreateSectionCard(" General", 1, Colors.Accent)

        CreateToggle(genContent, "Show Notifications", "showNotifications")
        CreateToggle(genContent, "Minimize to Tray (close button)", "minimizeToTray")

        -- TODO(map): tambah opsi config spesifik hub ini (keybind custom,
        -- save/load config, ultra low graphics trigger, dsb.)
        -- Contoh dari GAG2: tombol "Ultra Low Graphic Mode" memanggil
        -- ctx.UltraLow.Apply() bila module ultralow.lua sudah di-load.
        if ctx.UltraLow then
            CreateActionButton(genContent, "Enable Ultra Low Graphics", function()
                ctx.UltraLow.Apply()
            end, Colors.Warning)
        end
    end)

    return ctx
end
