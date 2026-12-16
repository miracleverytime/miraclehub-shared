-- ======================================================================
-- Miracle Hub — loader.lua  [UNIVERSAL SMART LOADER v5]
-- Satu-satunya script yang di-inject oleh user untuk SEMUA map/game.
--
-- FITUR UTAMA:
--   1. Key System Hook (terpusat untuk seluruh map)
--   2. Auto-Detect Game via PlaceId / GameId
--   3. Router dinamis: mengambil framework dari MiracleHub-Shared,
--      dan logika spesifik dari repo map yang sesuai.
--
-- Inject Universal:
--   loadstring(game:HttpGet("https://raw.githubusercontent.com/miracleverytime/miraclehub-shared/main/loader.lua"))()
-- ======================================================================

local SHARED_BASE = "https://raw.githubusercontent.com/miracleverytime/miraclehub-shared/main/"
local _t = tostring(os.time())  -- cache buster

-- ======================================================================
-- 1. KEY SYSTEM HOOK (PLACEHOLDER)
-- ======================================================================
-- Nanti pasang verifikasi Key System kamu di sini (Luarmor, Platoboost, Panda, dll).
-- Jika gagal / user belum memasukkan key, hentikan script (return).
local function VerifyKeySystem()
    -- TODO(auth): Pasang logika Key System di sini di masa mendatang.
    -- Contoh:
    --   local keyValid = CheckUserKey()
    --   if not keyValid then return false end
    return true
end

if not VerifyKeySystem() then
    warn("[Miracle Hub] Key System verification failed.")
    return
end

-- ======================================================================
-- 2. GAME & MAP REGISTRY (PLACE ID MAPPING)
-- ======================================================================
-- Daftarkan seluruh game/map yang didukung di tabel ini.
-- Key   : PlaceId (number) atau GameId (number)
-- Value : URL raw GitHub repo untuk map tersebut (berisi core.lua, logic.lua, pages.lua)
local GAME_REGISTRY = {
    -- Steal An Egg - Anti-cheat aware automation hub with trust system
    [107778070777162] = "https://raw.githubusercontent.com/miracleverytime/MiracleHub-SteaLEgg/main/",

    -- Snipe For Animals
    [134649509355224] = "https://raw.githubusercontent.com/miracleverytime/miraclehub-snipe-for-animals/main/",
    [10776692342]     = "https://raw.githubusercontent.com/miracleverytime/miraclehub-snipe-for-animals/main/",

    -- Anime Pixel Legends
    [127888232241302] = "https://raw.githubusercontent.com/miracleverytime/miraclehub-anime-pixel-legends/main/",
    [10774764208]     = "https://raw.githubusercontent.com/miracleverytime/miraclehub-anime-pixel-legends/main/",

    -- Violence District
    [93978595733734]  = "https://raw.githubusercontent.com/miracleverytime/miraclehub-violence-district/main/",
    [6739698191]      = "https://raw.githubusercontent.com/miracleverytime/miraclehub-violence-district/main/",
    
    -- [Contoh 1: Grow A Garden 2]
    -- [1234567890]      = "https://raw.githubusercontent.com/YOUR_USER/MiracleHub-GAG2/main/",
    -- [126987765280960] = "https://raw.githubusercontent.com/YOUR_USER/MiracleHub-GAG2/main/", -- Fall Harvest

    -- [Contoh 2: Map / Game Lain]
    -- [9876543210]      = "https://raw.githubusercontent.com/YOUR_USER/MiracleHub-Game2/main/",
}

-- URL fallback jika map belum terdaftar (Universal Menu)
local FALLBACK_BASE = SHARED_BASE .. "fallback/"

local function ResolveGameBase()
    local currentPlaceId = game.PlaceId
    local currentGameId  = game.GameId

    local matchedBase = GAME_REGISTRY[currentPlaceId] or GAME_REGISTRY[currentGameId]
    if matchedBase then
        return matchedBase, false
    end

    -- Jika game belum terdaftar di registry -> Gunakan Universal Fallback Menu
    warn(string.format("[Miracle Hub] Map belum didukung (PlaceId: %s). Memuat Universal Fallback Menu.", tostring(currentPlaceId)))
    return FALLBACK_BASE, true
end

local GAME_BASE, IS_FALLBACK = ResolveGameBase()

-- ======================================================================
-- 3. PLATFORM DETECTION
-- ======================================================================
local function isMobilePlatform()
    if _G._MiracleHubIsMobile ~= nil then
        return _G._MiracleHubIsMobile
    end
    local UIS = game:GetService("UserInputService")
    local isMobile = UIS.TouchEnabled
    _G._MiracleHubIsMobile = isMobile
    return isMobile
end

local IS_MOBILE = isMobilePlatform()

local ctx = {}
ctx.isMobile    = IS_MOBILE
ctx.isFallback  = IS_FALLBACK
ctx.GAME_BASE   = GAME_BASE
ctx.SHARED_BASE = SHARED_BASE

-- ======================================================================
-- 4. MODULE LOAD CHAIN (HYBRID DUAL-SOURCE)
-- ======================================================================
local MODULES = {
    {
        name      = "core.lua",
        base      = GAME_BASE,
        label     = "Connecting to servers...",
        preDelay  = 0.5,
        postDelay = 0.5,
    },
    {
        name      = IS_MOBILE and "ui.mobile.lua" or "ui.lua",
        base      = SHARED_BASE,
        label     = "Loading assets & icons...",
        preDelay  = IS_MOBILE and 3.5 or 2.5,
        postDelay = IS_MOBILE and 2.5 or 2.0,
    },
    {
        name      = "ultralow.lua",
        base      = SHARED_BASE,
        label     = "Optimizing performance...",
        preDelay  = 1.0,
        postDelay = 0.5,
    },
    {
        name      = "logic.lua",
        base      = GAME_BASE,
        label     = "Loading features...",
        preDelay  = IS_MOBILE and 3.0 or 2.5,
        postDelay = IS_MOBILE and 2.5 or 2.0,
    },
    {
        name      = "pages.lua",
        base      = GAME_BASE,
        label     = "Almost there...",
        preDelay  = IS_MOBILE and 2.5 or 2.0,
        postDelay = IS_MOBILE and 2.0 or 1.5,
    },
    {
        name      = "bootstrap.lua",
        base      = SHARED_BASE,
        label     = "Finishing up...",
        preDelay  = IS_MOBILE and 1.5 or 1.0,
        postDelay = 0.0,
    },
}

local TOTAL = #MODULES

local function setLoadingUI(stepIndex, statusText)
    local barFill  = ctx.LoadingBarFill
    local pctLabel = ctx.LoadingPercent
    local stLabel  = ctx.LoadingStatus

    if not (barFill and pctLabel and stLabel) then return end

    local pct = stepIndex / TOTAL
    local TweenService = game:GetService("TweenService")
    local info = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    TweenService:Create(barFill, info, {Size = UDim2.new(pct, 0, 1, 0)}):Play()

    pctLabel.Text = math.floor(pct * 100) .. "%"
    stLabel.Text  = statusText
end

local function loadModule(mod, stepIndex)
    local name      = mod.name
    local baseUrl   = mod.base or GAME_BASE
    local preDelay  = mod.preDelay
    local postDelay = mod.postDelay

    setLoadingUI(stepIndex - 0.8, "Preparing " .. (stepIndex) .. "/" .. TOTAL .. "...")

    -- 1. Fetch
    local src
    local ok, err = pcall(function()
        src = game:HttpGet(baseUrl .. name .. "?t=" .. _t, true)
    end)
    if not ok or not src then
        setLoadingUI(stepIndex - 0.8, "Connection error. Retrying...")
        warn("[MiracleHub] FETCH FAILED — " .. name .. " from " .. baseUrl .. ": " .. tostring(err))
        return false
    end

    -- 2. Strip UTF-8 BOM
    if src:sub(1, 3) == "\239\187\191" then src = src:sub(4) end

    -- 3. PRE-COMPILE DELAY
    setLoadingUI(stepIndex - 0.5, mod.label)
    task.wait(preDelay)

    -- 4. Compile
    local fn, compileErr = loadstring(src, "=" .. name)
    if not fn then
        setLoadingUI(stepIndex - 0.5, "Failed to load. Please re-inject.")
        warn("[MiracleHub] COMPILE ERROR — " .. name .. ": " .. tostring(compileErr))
        return false
    end

    -- 5. Run outer wrapper
    local runOk, moduleFn = pcall(fn)
    if not runOk then
        setLoadingUI(stepIndex - 0.5, "Failed to load. Please re-inject.")
        warn("[MiracleHub] RUN ERROR — " .. name .. ": " .. tostring(moduleFn))
        return false
    end
    if type(moduleFn) ~= "function" then
        warn("[MiracleHub] " .. name .. " did not return a function.")
        return false
    end

    -- 6. Yield sebelum init
    setLoadingUI(stepIndex - 0.2, mod.label)
    task.wait(0.2)

    -- 7. Init module
    local initOk, initErr = pcall(moduleFn, ctx)
    if not initOk then
        setLoadingUI(stepIndex - 0.2, "Failed to load. Please re-inject.")
        warn("[MiracleHub] INIT ERROR — " .. name .. ": " .. tostring(initErr))
        return false
    end

    -- 8. POST-INIT COOLDOWN
    setLoadingUI(stepIndex, mod.label)
    if postDelay > 0 then
        task.wait(postDelay)
    end

    return true
end

local loaded = 0
for i, mod in ipairs(MODULES) do
    local ok = loadModule(mod, i)
    if not ok then
        warn("[MiracleHub] Load chain ABORTED at: " .. mod.name)
        break
    end
    loaded = loaded + 1
end

if loaded < TOTAL then
    setLoadingUI(loaded, "Something went wrong. Please re-inject.")
end

return ctx
