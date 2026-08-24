-- ======================================================================
-- Miracle Hub — core.lua  [UNIVERSAL FALLBACK MENU]
-- Dimuat otomatis saat pemain inject di map yang belum didukung/didaftarkan.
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
    _G._MiracleHubSession = (_G._MiracleHubSession or 0) + 1
    ctx.SESSION = _G._MiracleHubSession

    local existingGui = playerGui:FindFirstChild("MiracleHub")
    if existingGui then existingGui:Destroy() end

    -- ====================== COLORS (NEO PALETTE) ======================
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

    -- ====================== METADATA ======================
    ctx.GAME_NAME   = "Universal (Unsupported Map)"
    ctx.HubVersion  = "v2.0.1"

    -- ====================== FALLBACK SIDEBAR NAVIGATION ======================
    -- 4 Tab: Information (penjelasan belum support), Player/Movement, Visuals/ESP, Settings
    ctx.PAGES_CONFIG = {
        { name = "Info",     icon = "rbxassetid://101376999186551", unicode = "\226\132\185", section = "MAIN" },
        { name = "Player",   icon = "rbxassetid://84735219386165",  unicode = "\226\152\134", section = "FEATURES" },
        { name = "Visuals",  icon = "rbxassetid://119728161663428", unicode = "\226\151\142", section = "FEATURES" },
        { name = "Settings", icon = "rbxassetid://70852659887126",  unicode = "\226\154\153", section = "MISC" },
    }

    -- ====================== SEARCH KEYWORDS ======================
    ctx.SEARCH_ITEMS = {
        {"info", "Info"}, {"map", "Info"}, {"discord", "Info"}, {"request", "Info"},
        {"walk", "Player"}, {"speed", "Player"}, {"fly", "Player"}, {"jump", "Player"}, {"movement", "Player"},
        {"esp", "Visuals"}, {"light", "Visuals"}, {"brightness", "Visuals"}, {"fog", "Visuals"},
        {"settings", "Settings"}, {"config", "Settings"},
    }

    -- ====================== ACTIVE LOOPS TRACKING ======================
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

    local Data = {}
    ctx.Data = Data
    ctx.PacketRemote = nil
    ctx.Networking   = nil

    -- ====================== DEFAULT STATES ======================
    ctx.States = {
        -- Player / Movement
        lockWalkSpeed = false,
        walkSpeed = 31,
        lockJumpPower = false,
        jumpPower = 50,
        infiniteJump = false,
        fly = false,
        flySpeed = 25,
        antiAfk = true,
        -- Visuals
        espPlayers = false,
        fullBright = false,
        brightness = 5,
        noFog = false,
        noShadows = false,
        -- Settings
        minimizeToTray = false,
        showNotifications = true,
    }

    return ctx
end
