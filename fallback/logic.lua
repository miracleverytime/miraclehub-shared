-- ======================================================================
-- Miracle Hub — logic.lua  [UNIVERSAL FALLBACK MENU]
-- Logika universal (ESP player, movement lock, fly, anti-AFK, respawn handler).
-- ======================================================================

return function(ctx)
    local Colors            = ctx.Colors
    local States            = ctx.States
    local player            = ctx.player
    local UserInputService   = ctx.UserInputService
    local RunService        = ctx.RunService
    local CollectionService = ctx.CollectionService
    local ReplicatedStorage = ctx.ReplicatedStorage
    local TeleportService   = ctx.TeleportService
    local SESSION           = ctx.SESSION

    local Notify     = ctx.UI.Notify
    local humanoid   = ctx.humanoid

    local Logic = {}

    -- ====================== VISUALS + MOVEMENT LOCK (UNIVERSAL) ======================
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

    -- ====================== FLY (UNIVERSAL) ======================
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

    -- ====================== UNIVERSAL PLAYER ESP ======================
    local function UpdatePlayerESP()
        local Players = game:GetService("Players")
        for _, otherPlayer in ipairs(Players:GetPlayers()) do
            if otherPlayer ~= player and otherPlayer.Character then
                local char = otherPlayer.Character
                local root = char:FindFirstChild("HumanoidRootPart")
                local existing = root and root:FindFirstChild("MiracleUniversalESP")
                if States.espPlayers then
                    if root and not existing then
                        local bb = Instance.new("BillboardGui")
                        bb.Name = "MiracleUniversalESP"
                        bb.Size = UDim2.new(0, 120, 0, 30)
                        bb.AlwaysOnTop = true
                        bb.Adornee = root
                        bb.Parent = root

                        local lbl = Instance.new("TextLabel")
                        lbl.Size = UDim2.new(1, 0, 1, 0)
                        lbl.BackgroundTransparency = 1
                        lbl.Text = otherPlayer.DisplayName .. "\n[@" .. otherPlayer.Name .. "]"
                        lbl.TextColor3 = Colors.Accent
                        lbl.TextSize = 11
                        lbl.Font = Enum.Font.GothamBold
                        lbl.Parent = bb
                    end
                else
                    if existing then
                        existing:Destroy()
                    end
                end
            end
        end
    end

    task.spawn(function()
        while _G._MiracleHubSession == SESSION do
            pcall(UpdatePlayerESP)
            task.wait(1)
        end
    end)

    -- ====================== ANTI AFK ======================
    local VirtualUser = game:GetService("VirtualUser")
    Logic._antiAfkStats = {
        lastTriggerTime = 0,
        triggerCount    = 0,
        lastMethod      = "none",
        active          = false,
        nextTriggerIn   = 60,
        skippedActive   = 0,
    }
    local _afkStats = Logic._antiAfkStats
    local _lastRealInput = os.clock()
    local _IDLE_THRESHOLD = 300

    UserInputService.InputBegan:Connect(function(input)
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

    UserInputService.InputChanged:Connect(function(input)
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
        if VIM then
            pcall(function()
                VIM:SendKeyEvent(true,  Enum.KeyCode.LeftShift, false, game)
                task.wait(0.05)
                VIM:SendKeyEvent(false, Enum.KeyCode.LeftShift, false, game)
                success = true
                _afkStats.lastMethod = "VirtualInputManager"
            end)
        end
        if not success then
            pcall(function()
                local cam = workspace.CurrentCamera
                if cam then
                    if VirtualUser.CaptureController then VirtualUser:CaptureController() end
                    VirtualUser:Button2Down(Vector2.new(0, 0), cam.CFrame)
                    task.wait(0.05)
                    VirtualUser:Button2Up(Vector2.new(0, 0), cam.CFrame)
                    success = true
                    _afkStats.lastMethod = "VirtualUser.Button2"
                end
            end)
        end
        if success then
            _afkStats.lastTriggerTime = os.clock()
            _afkStats.triggerCount    = _afkStats.triggerCount + 1
        end
    end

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

    player.Idled:Connect(function()
        if States.antiAfk then TriggerAntiAfk() end
    end)

    ctx._triggerAntiAfk = TriggerAntiAfk

    -- ====================== CHARACTER RESPAWN HANDLER ======================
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
