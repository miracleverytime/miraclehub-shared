-- ======================================================================
-- Miracle Hub — pages.lua  [UNIVERSAL FALLBACK MENU]
-- Halaman UI untuk map yang belum terdaftar / belum di-develop.
-- ======================================================================

return function(ctx)
    local Colors            = ctx.Colors
    local States            = ctx.States
    local player            = ctx.player

    local UI    = ctx.UI
    local Logic = ctx.Logic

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
    local CreateInfoText     = UI.CreateInfoText
    local CreateStatRow      = UI.CreateStatRow

    -- ====================== PAGE 1: INFO (UNSUPPORTED NOTICE) ======================
    ctx.registerPage("Info", function()
        local _, noticeContent = CreateSectionCard(" Unsupported Map Notice", 1, Colors.Warning)

        CreateInfoText(noticeContent, "Map Belum Terdaftar",
            "Map yang sedang kamu mainkan ini belum memiliki fitur otomatisasi khusus (belum di-develop).\n\n" ..
            "Saat ini kamu sedang menggunakan mode Universal Fallback dengan fitur bawaan Roblox (Movement, Visuals, ESP, Anti-AFK).",
            Colors.Warning)

        local _, metaContent = CreateSectionCard(" Game Metadata", 2, Colors.Accent)
        CreateStatRow(metaContent, "Place ID", tostring(game.PlaceId), Colors.Accent)
        CreateStatRow(metaContent, "Game ID", tostring(game.GameId), Colors.Accent)

        local _, reqContent = CreateSectionCard(" Request Map Support", 3, Colors.Electric)
        CreateInfoText(reqContent, "Ingin map ini di-develop?",
            "Silakan buat ticket / request support di Discord resmi kami dengan menyertakan Place ID di atas!",
            Colors.TextMuted)

        CreateActionButton(reqContent, "Copy PlaceId to Clipboard", function()
            local ok = pcall(function()
                if setclipboard then
                    setclipboard(tostring(game.PlaceId))
                end
            end)
            if ok then
                Notify("Clipboard", "Place ID berhasil disalin: " .. tostring(game.PlaceId), Colors.Success, 4)
            else
                Notify("Clipboard", "Place ID: " .. tostring(game.PlaceId), Colors.Accent, 5)
            end
        end, Colors.Electric)

        -- TODO(discord): Ganti dengan link discord kamu jika ada
        local DISCORD_INVITE = "https://discord.gg/YOUR_DISCORD"
        CreateActionButton(reqContent, "Copy Discord Server Link", function()
            pcall(function()
                if setclipboard then
                    setclipboard(DISCORD_INVITE)
                end
            end)
            Notify("Discord", "Link Discord disalin ke clipboard!", Colors.Rainbow, 4)
        end, Colors.Rainbow)
    end)

    -- ====================== PAGE 2: PLAYER / MOVEMENT ======================
    ctx.registerPage("Player", function()
        local _, moveContent = CreateSectionCard(" Movement Modification", 1, Colors.Electric)
        CreateToggle(moveContent, "Lock WalkSpeed", "lockWalkSpeed")
        CreateSlider(moveContent, "WalkSpeed", 1, 500, "walkSpeed")
        CreateToggle(moveContent, "Lock JumpPower", "lockJumpPower")
        CreateSlider(moveContent, "JumpPower", 1, 500, "jumpPower")
        CreateToggle(moveContent, "Infinite Jump", "infiniteJump")

        local _, flyContent = CreateSectionCard(" Universal Fly", 2, Colors.TextSecondary)
        CreateInfoText(flyContent, "Controls", "[F] Toggle Fly | [W/A/S/D] Move | [Space] Up | [Ctrl] Down")
        local _, _, setFlyVisual = CreateToggle(flyContent, "Fly", "fly",
            "Hold WASD to fly, Space=up, Ctrl=down",
            function(state)
                if ctx.ToggleFly then
                    ctx.ToggleFly(state)
                else
                    Notify("Player", "Fly " .. (state and "ON" or "OFF"), state and Colors.Success or Colors.TextMuted)
                end
            end)
        ctx._setFlyVisual = setFlyVisual
        CreateSlider(flyContent, "Fly Speed", 1, 300, "flySpeed")
    end)

    -- ====================== PAGE 3: VISUALS ======================
    ctx.registerPage("Visuals", function()
        local _, visContent = CreateSectionCard(" Lighting & World", 1, Colors.Electric)
        CreateToggle(visContent, "Full Bright", "fullBright")
        CreateSlider(visContent, "Brightness", 1, 10, "brightness")
        CreateToggle(visContent, "No Fog", "noFog")
        CreateToggle(visContent, "No Shadows", "noShadows")

        local _, espContent = CreateSectionCard(" ESP", 2, Colors.Accent)
        CreateToggle(espContent, "Universal Player ESP", "espPlayers")
    end)

    -- ====================== PAGE 4: SETTINGS ======================
    ctx.registerPage("Settings", function()
        local _, genContent = CreateSectionCard(" General Settings", 1, Colors.Accent)
        CreateToggle(genContent, "Show Notifications", "showNotifications")
        CreateToggle(genContent, "Minimize to Tray (close button)", "minimizeToTray")

        if ctx.UltraLow then
            CreateActionButton(genContent, "Enable Ultra Low Graphics", function()
                ctx.UltraLow.Apply()
            end, Colors.Warning)
        end
    end)

    return ctx
end
