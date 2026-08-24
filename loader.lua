-- ======================================================================
-- Miracle Hub — loader.lua  [DUAL-BASE v4]
-- Entry point script untuk di-inject.
--
-- ARSITEKTUR DUAL-BASE:
--   1. SHARED_BASE -> Modul framework generic (ui, ui.mobile, ultralow, bootstrap)
--      di-host terpusat di repo MiracleHub-Shared.
--   2. GAME_BASE   -> Modul spesifik game (core, logic, pages)
--      di-host di repo masing-masing map.
--
-- Inject per map:
--   loadstring(game:HttpGet("<GAME_BASE>/loader.lua"))()
-- ======================================================================

-- TODO(map): URL raw GitHub repo untuk MAP INI (berisi core.lua, logic.lua, pages.lua)
local GAME_BASE = "https://raw.githubusercontent.com/YOUR_USER/YOUR_MAP_HUB_REPO/main/"

-- URL raw GitHub repo SHARED FRAMEWORK (berisi ui.lua, ui.mobile.lua, ultralow.lua, bootstrap.lua)
local SHARED_BASE = "https://raw.githubusercontent.com/YOUR_USER/MiracleHub-Shared/main/"

local _t = tostring(os.time())  -- cache buster

local ctx = {}
ctx.GAME_BASE   = GAME_BASE
ctx.SHARED_BASE = SHARED_BASE

-- ====================== PLATFORM DETECTION ======================
-- Harus SEBELUM MODULES karena IS_MOBILE dipakai di tabel MODULES.
-- TouchEnabled exclusive untuk device/UI touch -> sinyal utama.
-- Cache di _G agar re-inject berikutnya konsisten dalam session yang sama.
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
ctx.isMobile = IS_MOBILE

-- Konfigurasi per modul:
--   name      = nama file modul
--   base      = sumber remote URL (GAME_BASE atau SHARED_BASE)
--   label     = teks di status bar loading
--   preDelay  = detik wait SEBELUM loadstring() — BytecodePatchWatcher recovery
--   postDelay = detik wait SETELAH moduleFn(ctx) — closure patch cooldown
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

-- ====================== LOADING SCREEN HELPER ======================
-- Dipanggil setelah ui.lua selesai (ctx.LoadingBarFill dll sudah ada).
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

-- ====================== LOAD HELPER ======================
local function loadModule(mod, stepIndex)
    local name      = mod.name
    local baseUrl   = mod.base or GAME_BASE
    local preDelay  = mod.preDelay
    local postDelay = mod.postDelay

    setLoadingUI(stepIndex - 0.8, "Preparing " .. (stepIndex) .. "/" .. TOTAL .. "...")

    -- 1. Fetch dari base yang sesuai (GAME_BASE / SHARED_BASE)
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

-- ====================== MAIN LOAD CHAIN ======================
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
