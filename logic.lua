-- ======================================================================
-- Miracle Hub — logic.lua  [TEMPLATE]
-- Game logic + automation module. Loaded THIRD (after core, ui, ultralow).
--
-- Exposes ctx.Logic with all helpers used by pages.lua, and starts every
-- task.spawn automation loop, ESP, fly, anti-afk, respawn handler.
--
-- Reads from ctx: Colors, States, Data, player, humanoid, Networking,
--   PacketRemote, SESSION, services, UI.Notify
--
-- CARA PAKAI TEMPLATE INI:
--   Bagian GENERIC di bawah (movement lock, visual, fly, anti-AFK,
--   respawn handler) sudah jadi & dipakai oleh skeleton pages.lua —
--   biarkan apa adanya.
--
--   Bagian TODO(map) adalah tempat kamu menulis logika spesifik game:
--   helper (get plot/base, get inventory, fire remote), lalu loop
--   automation (auto-farm, auto-buy, dsb.). Ikuti POLA LOOP yang
--   dicontohkan — terutama session guard `while _G._MiracleHubSession
--   == SESSION do` supaya re-inject tidak bikin double loop.
-- ======================================================================

return function(ctx)
    local Colors            = ctx.Colors
    local States            = ctx.States
    local Data              = ctx.Data
    local player            = ctx.player
    local UserInputService   = ctx.UserInputService
    local RunService        = ctx.RunService
    local CollectionService = ctx.CollectionService
    local ReplicatedStorage = ctx.ReplicatedStorage
    local TeleportService   = ctx.TeleportService
    local HttpService       = ctx.HttpService
    local SESSION           = ctx.SESSION

    local Notify     = ctx.UI.Notify

    -- humanoid is reassigned on respawn; keep a local mutable copy
    local humanoid = ctx.humanoid

    -- PacketRemote / Networking can be refreshed; keep mutable locals
    local PacketRemote = ctx.PacketRemote
    local Networking   = ctx.Networking

    local Logic = {}

    -- ====================== PROXIMITY PROMPT HELPERS ======================
    -- Generic: beberapa executor punya fireproximityprompt; kalau tidak ada,
    -- fallback ke InputHoldBegin/End manual.
    local _fireprox = fireproximityprompt or function(p)
        p:InputHoldBegin()
        task.wait((p.HoldDuration or 0) + 0.05)
        p:InputHoldEnd()
    end

    function Logic.SafeFirePrompt(prompt)
        pcall(function() _fireprox(prompt) end)
    end

    -- ====================== GENERIC HELPERS ======================
    -- TODO(map): tulis helper inti game di sini. Contoh dari GAG2:
    --   Logic.GetMyPlot()        → model plot/base milik LocalPlayer
    --   Logic.GetPlantsFolder()  → folder objek yang di-farm
    --   Logic.GetItemCount(name) → jumlah item di inventory
    -- Helper dipakai oleh pages.lua (untuk info/dropdown) DAN loop di bawah.

    -- ====================== REMOTE FIRE HELPER ======================
    -- TODO(map): satu fungsi terpusat untuk menembak remote game.
    -- Contoh pola GAG2 (packet ID dari Data.PACKET):
    --
    --   function Logic.FirePacket(packetId, ...)
    --       if Networking and Networking.SendPacket then
    --           pcall(Networking.SendPacket, Networking, packetId, ...)
    --       elseif PacketRemote then
    --           pcall(function() PacketRemote:FireServer(packetId, ...) end)
    --       end
    --   end

    -- ======================================================================
    -- CONTOH POLA LOOP AUTOMATION (template — aktifkan & sesuaikan)
    -- ======================================================================
    -- Setiap fitur automation = 1 task.spawn + 1 state boolean + guard:
    --
    --   task.spawn(function()
    --       while _G._MiracleHubSession == SESSION do      -- session guard
    --           if States.autoExample then                  -- cek toggle
    --               local didSomething = false
    --               -- ... lakukan 1 aksi (beli 1 item, panen 1 objek, dsb)
    --               -- pakai pcall untuk semua akses instance/remote:
    --               --   pcall(function() ... end)
    --               if didSomething and States.notifyExample then
    --                   Notify("Example", "Selesai 1 aksi.", Colors.Success, 2)
    --               end
    --               task.wait(States.exampleDelay or 0.05)  -- delay antar aksi
    --           else
    --               task.wait(0.5)  -- idle: cek toggle lagi sebentar-sebentar
    --           end
    --       end
    --   end)
    --
    -- Aturan penting (pelajaran dari GAG2):
    --   1. SELALU `while _G._MiracleHubSession == SESSION do` — bukan
    --      `while true` — supaya loop mati otomatis saat re-inject/close.
    --   2. Jangan `repeat`/loop panjang tanpa task.wait → executor freeze.
    --   3. Rate-limit remote: kasih delay antar fire; beberapa game punya
    --      server-side rate limit (kalau kena, tambah adaptive backoff).
    --   4. Simpan hasil scan mahal di cache (lihat pola _fruitBaseWeightCache
    --      di GAG2 logic.lua) — jangan require/scan tiap siklus.
    -- TODO(map): hapus contoh ini dan tulis loop fitur game target.

    -- ====================== VISUALS + MOVEMENT LOCK (GENERIC) ======================
    -- Heartbeat loop: fullBright / noFog / noShadows / lock walkspeed & jump.
    -- Default Lighting & humanoid di-cache sekali lalu dikembalikan saat
    -- toggle OFF — JANGAN hapus pola cache-default ini.
    RunService.Heartbeat:Connect(function()
        local lighting = game:GetService("Lighting")
        if not Logic._lightingDefaults then
            Logic._lightingDefaults = {
                Brightness = lighting.Brightness,
                Ambient = lighting.Ambient,
                OutdoorAmbient = lighting.OutdoorAmbient,
                FogStart = lighting.FogStart,
                FogEnd = lighting.FogEnd,
                GlobalShadows = lighting.GlobalShadows,
            }
        end
        local defaults = Logic._lightingDefaults
        if States.fullBright then
            lighting.Brightness = States.brightness
            lighting.Ambient = Color3.fromRGB(255, 255, 255)
            lighting.OutdoorAmbient = Color3.fromRGB(255, 255, 255)
        else
            lighting.Brightness = defaults.Brightness
            lighting.Ambient = defaults.Ambient
            lighting.OutdoorAmbient = defaults.OutdoorAmbient
        end
        if States.noFog then
            lighting.FogEnd = 100000
            lighting.FogStart = 100000
        else
            lighting.FogEnd = defaults.FogEnd
            lighting.FogStart = defaults.FogStart
        end
        if States.noShadows then
            lighting.GlobalShadows = false
        else
            lighting.GlobalShadows = defaults.GlobalShadows
        end

        -- Save default humanoid values
        if humanoid and not Logic._humanoidDefaults then
            Logic._humanoidDefaults = {
                WalkSpeed = humanoid.WalkSpeed,
                JumpPower = humanoid.UseJumpPower and humanoid.JumpPower or nil,
                JumpHeight = (not humanoid.UseJumpPower) and humanoid.JumpHeight or nil,
                UseJumpPower = humanoid.UseJumpPower,
            }
        end
        local humDefaults = Logic._humanoidDefaults

        if States.lockWalkSpeed and humanoid then
            humanoid.WalkSpeed = States.walkSpeed
        elseif humanoid and humDefaults then
            humanoid.WalkSpeed = humDefaults.WalkSpeed
        end

        if States.lockJumpPower and humanoid then
            if humanoid.UseJumpPower then
                humanoid.JumpPower = States.jumpPower
            else
                -- Roblox baru pakai JumpHeight; konversi dari JumpPower: h = v²/2g
                humanoid.JumpHeight = (States.jumpPower * States.jumpPower) / (2 * 196.2)
            end
        elseif humanoid and humDefaults then
            if humanoid.UseJumpPower and humDefaults.JumpPower then
                humanoid.JumpPower = humDefaults.JumpPower
            elseif not humanoid.UseJumpPower and humDefaults.JumpHeight then
                humanoid.JumpHeight = humDefaults.JumpHeight
            end
        end
    end)

    -- ====================== FLY (GENERIC) ======================
    local flyBody = nil
    RunService.Heartbeat:Connect(function()
        if States.fly and player.Character then
            local root = player.Character:FindFirstChild("HumanoidRootPart")
            if root then
                if not flyBody or not flyBody.Parent then
                    flyBody = Instance.new("BodyVelocity")
                    flyBody.MaxForce = Vector3.new(1e6, 1e6, 1e6)
                    flyBody.Parent = root
                end
                local vel = Vector3.new()
                local cam = game:GetService("Workspace").CurrentCamera
                local cf = cam.CFrame
                if not ctx.isMobile then
                    if UserInputService:IsKeyDown(Enum.KeyCode.W) then vel += cf.LookVector end
                    if UserInputService:IsKeyDown(Enum.KeyCode.S) then vel -= cf.LookVector end
                    if UserInputService:IsKeyDown(Enum.KeyCode.A) then vel -= cf.RightVector end
                    if UserInputService:IsKeyDown(Enum.KeyCode.D) then vel += cf.RightVector end
                    if UserInputService:IsKeyDown(Enum.KeyCode.Space) then vel += Vector3.new(0, 1, 0) end
                    if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then vel -= Vector3.new(0, 1, 0) end
                end
                -- Di mobile, fly direction dikendalikan lewat joystick bawaan Roblox
                -- atau fly dinonaktifkan dari UI toggle saja.
                flyBody.Velocity = vel.Magnitude > 0 and vel.Unit * States.flySpeed or Vector3.new()
            end
        else
            if flyBody then flyBody:Destroy() flyBody = nil end
        end
    end)

    -- Infinite jump
    UserInputService.JumpRequest:Connect(function()
        if States.infiniteJump and humanoid then
            humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
        end
    end)

    -- ====================== ESP SYSTEM ======================
    -- TODO(map): ESP biasanya game-specific (folder/target berbeda).
    -- Pola dari GAG2 (lihat logic.lua asli bagian ESP SYSTEM):
    --   1. Simpan default Lighting/Highlight sekali (cache).
    --   2. Heartbeat/loop: scan folder target → buat BillboardGui label
    --      atau Highlight; tandai dengan child "MiracleESP*" supaya
    --      tidak duplikat; bersihkan saat toggle OFF.
    --   3. Pakai UI.GetMutationColor / Colors untuk warna konsisten.

    -- ====================== ANTI AFK (GENERIC) ======================
    --
    -- Simulasi input hanya saat user benar-benar idle (tidak ada input
    -- asli dalam _IDLE_THRESHOLD terakhir) — input asli user sudah cukup
    -- mereset timer AFK game, jadi tidak perlu trigger dan tidak ada
    -- risiko interrupt aksi player.
    --
    -- Logic._antiAfkStats bisa dibaca UI page untuk status real-time.

    local VirtualUser = game:GetService("VirtualUser")

    Logic._antiAfkStats = {
        lastTriggerTime = 0,      -- os.clock() saat terakhir trigger
        triggerCount    = 0,      -- total berapa kali trigger
        lastMethod      = "none", -- metode terakhir berhasil
        active          = false,  -- apakah loop jalan
        nextTriggerIn   = 60,     -- countdown ke trigger berikutnya (detik)
        skippedActive   = 0,      -- berapa kali skip karena user aktif
    }

    local _afkStats = Logic._antiAfkStats

    -- Tracking waktu input terakhir dari user (keyboard, mouse, touch)
    local _lastRealInput = os.clock()
    local _IDLE_THRESHOLD = 300  -- 5 menit tanpa input → anggap user idle

    UserInputService.InputBegan:Connect(function(input, processed)
        local t = input.UserInputType
        if t == Enum.UserInputType.Keyboard
            or t == Enum.UserInputType.MouseButton1
            or t == Enum.UserInputType.MouseButton2
            or t == Enum.UserInputType.MouseButton3
            or t == Enum.UserInputType.Touch
            or t == Enum.UserInputType.Gamepad1 then
            _lastRealInput = os.clock()
        end
    end)

    UserInputService.InputChanged:Connect(function(input, processed)
        local t = input.UserInputType
        if t == Enum.UserInputType.MouseMovement
            or t == Enum.UserInputType.MouseWheel
            or t == Enum.UserInputType.Touch then
            _lastRealInput = os.clock()
        end
    end)

    local VIM = nil
    pcall(function() VIM = game:GetService("VirtualInputManager") end)

    local function TriggerAntiAfk()
        local success = false

        -- Metode 1: VirtualInputManager (paling reliable, masuk UIS pipeline)
        if VIM then
            pcall(function()
                VIM:SendKeyEvent(true,  Enum.KeyCode.LeftShift, false, game)
                task.wait(0.05)
                VIM:SendKeyEvent(false, Enum.KeyCode.LeftShift, false, game)
                success = true
                _afkStats.lastMethod = "VirtualInputManager"
            end)
        end

        -- Metode 2: VirtualUser Button2 (right-click)
        if not success then
            pcall(function()
                local cam = workspace.CurrentCamera
                if cam then
                    if VirtualUser.CaptureController then
                        VirtualUser:CaptureController()
                    end
                    VirtualUser:Button2Down(Vector2.new(0, 0), cam.CFrame)
                    task.wait(0.05)
                    VirtualUser:Button2Up(Vector2.new(0, 0), cam.CFrame)
                    success = true
                    _afkStats.lastMethod = "VirtualUser.Button2"
                end
            end)
        end

        -- Metode 3: mousemoverel (Synapse / Fluxus legacy)
        if not success then
            pcall(function()
                if mousemoverel then
                    mousemoverel(1, 0)
                    task.wait(0.05)
                    mousemoverel(-1, 0)
                    success = true
                    _afkStats.lastMethod = "mousemoverel"
                end
            end)
        end

        -- Metode 4: VirtualUser Button1 (last resort)
        if not success then
            pcall(function()
                local cam = workspace.CurrentCamera
                if cam then
                    VirtualUser:Button1Down(Vector2.new(0, 0), cam.CFrame)
                    task.wait(0.05)
                    VirtualUser:Button1Up(Vector2.new(0, 0), cam.CFrame)
                    success = true
                    _afkStats.lastMethod = "VirtualUser.Button1"
                end
            end)
        end

        if success then
            _afkStats.lastTriggerTime = os.clock()
            _afkStats.triggerCount    = _afkStats.triggerCount + 1
        else
            _afkStats.lastMethod = "failed"
            warn("[Miracle Hub] Anti AFK: semua metode gagal — executor mungkin tidak support VIM/VirtualUser.")
        end
    end

    -- Loop utama: cek tiap detik, trigger tiap 60 detik HANYA saat user idle
    local ANTI_AFK_INTERVAL = 60
    task.spawn(function()
        _afkStats.active = true
        local countdown  = ANTI_AFK_INTERVAL

        while _G._MiracleHubSession == SESSION do
            task.wait(1)
            if States.antiAfk then
                countdown = countdown - 1
                _afkStats.nextTriggerIn = math.max(countdown, 0)

                if countdown <= 0 then
                    countdown = ANTI_AFK_INTERVAL
                    local idleSec = os.clock() - _lastRealInput
                    if idleSec >= _IDLE_THRESHOLD then
                        TriggerAntiAfk()
                    else
                        _afkStats.skippedActive = _afkStats.skippedActive + 1
                    end
                end
            else
                countdown = ANTI_AFK_INTERVAL
                _afkStats.nextTriggerIn = ANTI_AFK_INTERVAL
            end
        end
        _afkStats.active = false
    end)

    -- Fallback: Roblox Idled event sebagai safety net terakhir
    player.Idled:Connect(function()
        if States.antiAfk then
            TriggerAntiAfk()
        end
    end)

    ctx._triggerAntiAfk = TriggerAntiAfk

    -- ====================== CHARACTER RESPAWN HANDLER (GENERIC) ======================
    -- humanoid & character di-reassign saat respawn; default cache di-reset
    -- supaya nilai default baru di-capture ulang. JANGAN dihapus.
    player.CharacterAdded:Connect(function(char)
        ctx.character = char
        humanoid = char:WaitForChild("Humanoid")
        ctx.humanoid = humanoid
        flyBody = nil
        Logic._humanoidDefaults = nil
    end)

    ctx.Logic = Logic
    return ctx
end
