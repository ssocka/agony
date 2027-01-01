local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Workspace = workspace
local Stats = game:GetService("Stats")
local VUser = game:GetService("VirtualUser")
local Lighting = game:GetService("Lighting")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")

local LP = Players.LocalPlayer
local Camera = Workspace.CurrentCamera
local AUTHOR = "made levychess"
local GUI_NAME = "doza"
local SPLASH_DURATION = 3.0

local HAS_DRAWING = (Drawing ~= nil and Drawing.new ~= nil)
local HAS_MOUSE = (mousemoverel ~= nil)
local HAS_FILE = (writefile ~= nil and readfile ~= nil and isfile ~= nil)

local CONFIG_FILE = "doza_config.json"

local Cfg = {
    Fly = { Enabled = false, Speed = 60, Acceleration = 0.12, Damping = 0.10, Key = Enum.KeyCode.F },
    Noclip = { Enabled = false, Key = Enum.KeyCode.V },
    Aimbot = { Enabled = false, Smoothness = 0.10, FOV = 120, Part = "Head", Key = Enum.KeyCode.U, ShowFOV = true, SubSteps = 6, Deadzone = 3, MaxDistance = 500, FOVShape = "Circle" },
    ESP = { Enabled = true, FillColor = Color3.fromRGB(0, 255, 200), OutlineColor = Color3.fromRGB(255, 255, 255), FillTransparency = 0.6, Preset = 1 },
    ESPBox = { Enabled = false, Key = Enum.KeyCode.B, Color = Color3.fromRGB(0, 255, 200), Thickness = 1, ShowHealth = true, ShowName = true },
    Tracers = { Enabled = true, Color = Color3.fromRGB(255, 80, 80), Thickness = 2, Style = "Top", ColorIdx = 1, Rainbow = false },
    Fling = { Enabled = false, Power = 250, Key = Enum.KeyCode.G },
    FlingAll = { Key = Enum.KeyCode.T, Power = 400, Radius = 50 },
    Movement = { WalkSpeed = 16, JumpPower = 50, Apply = false },
    InfiniteJump = { Enabled = false, Key = Enum.KeyCode.J },
    BunnyHop = { Enabled = false, Key = Enum.KeyCode.N },
    AutoStrafe = { Enabled = false, Key = Enum.KeyCode.M },
    AntiAFK = { Enabled = true, Interval = 60 },
    Crosshair = { Enabled = false, Image = "rbxassetid://0", Size = 32, Key = Enum.KeyCode.X },
    Radar = { Enabled = false, Size = 150, Scale = 2.5 },
    Menu = { Draggable = true, KeybindList = true, ActiveTab = "Movement", Search = "" },
    AspectRatio = { Enabled = true, Scale = 1.0 },
    MenuVisible = true, WatermarkVisible = true, ShowFPS = true, ShowPing = true, ShowPlayerList = true, HideOnTab = false,
}

local Stealth = { Active = false, LastPanicTime = 0, ConfirmWindow = 1.5, ReturnPending = false, AutoPanicEnabled = true, ModeratorKeywords = {"Moderator", "Admin", "Owner", "Developer", "MOD", "ADMIN"} }
local SavedState = nil

local ESP_COLORS = {
    Color3.fromRGB(0, 255, 200), Color3.fromRGB(255, 80, 80),
    Color3.fromRGB(80, 160, 255), Color3.fromRGB(255, 255, 80),
    Color3.fromRGB(255, 80, 255),
}

local TRACER_COLORS = {
    { name = "Red",    color = Color3.fromRGB(255, 80, 80) },
    { name = "Pink",   color = Color3.fromRGB(255, 120, 200) },
    { name = "Purple", color = Color3.fromRGB(170, 90, 255) },
    { name = "Cyan",   color = Color3.fromRGB(0, 255, 220) },
    { name = "Green",  color = Color3.fromRGB(80, 255, 120) },
    { name = "Yellow", color = Color3.fromRGB(255, 240, 80) },
    { name = "Orange", color = Color3.fromRGB(255, 160, 60) },
    { name = "White",  color = Color3.fromRGB(255, 255, 255) },
}

local AIM_PARTS = { "Head", "Torso", "HumanoidRootPart", "UpperTorso", "LowerTorso" }
local FOV_SHAPES = { "Circle", "Square" }
local TABS = { "Movement", "Aimbot", "Visuals", "Fling", "Misc", "Stealth", "Extra" }

local function main()
    local function getRoot()
        local c = LP.Character
        return c and c:FindFirstChild("HumanoidRootPart")
    end
    local function getHum()
        local c = LP.Character
        return c and c:FindFirstChildOfClass("Humanoid")
    end
    local function getVP() return Camera.ViewportSize end
    local function aspect(v)
        if not Cfg.AspectRatio.Enabled then
            return v * Cfg.AspectRatio.Scale
        end
        local vp = getVP()
        local a = vp.X / vp.Y
        local resMul = math.clamp(vp.X / 1920, 0.6, 1.6)
        local aspectMul
        if a > 2.0 then
            aspectMul = 1.4
        elseif a < 1.4 then
            aspectMul = 0.85
        else
            aspectMul = math.clamp(a / (16 / 9), 0.8, 1.3)
        end
        return v * aspectMul * resMul * Cfg.AspectRatio.Scale
    end
    local function screenToWorldAspect(dx, dy)
        local vp = getVP()
        local s = aspect(1)
        return dx / vp.X * 1920 / s, dy / vp.Y * 1080 / s
    end

    local function showSplash()
        task.spawn(function()
            local parent = nil
            for _ = 1, 50 do
                parent = LP:FindFirstChild("PlayerGui")
                if parent then break end
                task.wait(0.1)
            end
            if not parent then return end
            local gui = Instance.new("ScreenGui")
            gui.Name = "dozaSplash"
            gui.IgnoreGuiInset = true
            gui.DisplayOrder = 999999
            gui.ResetOnSpawn = false
            gui.Parent = parent
            local bg = Instance.new("Frame")
            bg.Size = UDim2.new(1, 0, 1, 0)
            bg.BackgroundColor3 = Color3.fromRGB(4, 7, 12)
            bg.BackgroundTransparency = 0.15
            bg.BorderSizePixel = 0
            bg.Parent = gui

            local drone = Instance.new("Frame")
            drone.Size = UDim2.new(0, 160, 0, 90)
            drone.AnchorPoint = Vector2.new(0.5, 0.5)
            drone.Position = UDim2.new(0.5, 0, -0.25, 0)
            drone.BackgroundTransparency = 1
            drone.Parent = bg

            local body = Instance.new("Frame")
            body.Size = UDim2.new(0, 78, 0, 36)
            body.AnchorPoint = Vector2.new(0.5, 0.5)
            body.Position = UDim2.new(0.5, 0, 0.5, 0)
            body.BackgroundColor3 = Color3.fromRGB(24, 30, 42)
            body.BorderSizePixel = 0
            body.Parent = drone
            local bcorner = Instance.new("UICorner")
            bcorner.CornerRadius = UDim.new(0, 10)
            bcorner.Parent = body
            local bstroke = Instance.new("UIStroke")
            bstroke.Color = Color3.fromRGB(0, 255, 200)
            bstroke.Thickness = 2
            bstroke.Transparency = 0.2
            bstroke.Parent = body

            local top = Instance.new("Frame")
            top.Size = UDim2.new(0, 50, 0, 8)
            top.AnchorPoint = Vector2.new(0.5, 0.5)
            top.Position = UDim2.new(0.5, 0, 0, 0)
            top.BackgroundColor3 = Color3.fromRGB(40, 50, 68)
            top.BorderSizePixel = 0
            top.Parent = body
            local tcorner = Instance.new("UICorner")
            tcorner.CornerRadius = UDim.new(0, 4)
            tcorner.Parent = top

            local gimbal = Instance.new("Frame")
            gimbal.Size = UDim2.new(0, 22, 0, 22)
            gimbal.AnchorPoint = Vector2.new(0.5, 0.5)
            gimbal.Position = UDim2.new(0.5, 0, 0.62, 0)
            gimbal.BackgroundColor3 = Color3.fromRGB(8, 12, 18)
            gimbal.BorderSizePixel = 0
            gimbal.Parent = body
            local gcorner = Instance.new("UICorner")
            gcorner.CornerRadius = UDim.new(1, 0)
            gcorner.Parent = gimbal
            local gstroke = Instance.new("UIStroke")
            gstroke.Color = Color3.fromRGB(0, 190, 255)
            gstroke.Thickness = 1.5
            gstroke.Parent = gimbal

            local lens = Instance.new("Frame")
            lens.Size = UDim2.new(0, 10, 0, 10)
            lens.AnchorPoint = Vector2.new(0.5, 0.5)
            lens.Position = UDim2.new(0.5, 0, 0.5, 0)
            lens.BackgroundColor3 = Color3.fromRGB(255, 50, 50)
            lens.BorderSizePixel = 0
            lens.Parent = gimbal
            local lcorner = Instance.new("UICorner")
            lcorner.CornerRadius = UDim.new(1, 0)
            lcorner.Parent = lens

            local led = Instance.new("Frame")
            led.Size = UDim2.new(0, 4, 0, 4)
            led.AnchorPoint = Vector2.new(0.5, 0.5)
            led.Position = UDim2.new(0, 10, 0.5, 0)
            led.BackgroundColor3 = Color3.fromRGB(255, 230, 80)
            led.BorderSizePixel = 0
            led.Parent = body
            local ledcorner = Instance.new("UICorner")
            ledcorner.CornerRadius = UDim.new(1, 0)
            ledcorner.Parent = led

            local armDefs = {
                {pos = UDim2.new(0, -28, 0, -12), rot = 45},
                {pos = UDim2.new(1, -28, 0, -12), rot = 135},
                {pos = UDim2.new(0, -28, 1, -12), rot = 315},
                {pos = UDim2.new(1, -28, 1, -12), rot = 225},
            }
            local rotors = {}
            for i, d in ipairs(armDefs) do
                local arm = Instance.new("Frame")
                arm.Size = UDim2.new(0, 30, 0, 4)
                arm.AnchorPoint = Vector2.new(0.5, 0.5)
                arm.Position = d.pos
                arm.BackgroundColor3 = Color3.fromRGB(48, 58, 76)
                arm.BorderSizePixel = 0
                arm.Rotation = d.rot
                arm.Parent = drone
                local ac = Instance.new("UICorner")
                ac.CornerRadius = UDim.new(0, 2)
                ac.Parent = arm

                local motor = Instance.new("Frame")
                motor.Size = UDim2.new(0, 10, 0, 10)
                motor.AnchorPoint = Vector2.new(0.5, 0.5)
                motor.Position = d.pos
                motor.BackgroundColor3 = Color3.fromRGB(20, 26, 36)
                motor.BorderSizePixel = 0
                motor.Parent = drone
                local mc = Instance.new("UICorner")
                mc.CornerRadius = UDim.new(1, 0)
                mc.Parent = motor

                local rotor = Instance.new("Frame")
                rotor.Size = UDim2.new(0, 34, 0, 5)
                rotor.AnchorPoint = Vector2.new(0.5, 0.5)
                rotor.Position = d.pos
                rotor.BackgroundColor3 = Color3.fromRGB(0, 255, 200)
                rotor.BackgroundTransparency = 0.4
                rotor.BorderSizePixel = 0
                rotor.Parent = drone
                local rc = Instance.new("UICorner")
                rc.CornerRadius = UDim.new(1, 0)
                rc.Parent = rotor
                rotors[i] = rotor
            end

            local shadow = Instance.new("Frame")
            shadow.Size = UDim2.new(0, 80, 0, 10)
            shadow.AnchorPoint = Vector2.new(0.5, 0.5)
            shadow.Position = UDim2.new(0.5, 0, 0.82, 0)
            shadow.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
            shadow.BackgroundTransparency = 0.75
            shadow.BorderSizePixel = 0
            shadow.Parent = bg
            local sc = Instance.new("UICorner")
            sc.CornerRadius = UDim.new(1, 0)
            sc.Parent = shadow

            local spinning = true
            task.spawn(function()
                while spinning do
                    for i, r in ipairs(rotors) do
                        if r and r.Parent then
                            r.Size = (i % 2 == 0) and UDim2.new(0, 34, 0, 3) or UDim2.new(0, 34, 0, 5)
                        end
                    end
                    task.wait(0.04)
                end
            end)

            task.spawn(function()
                while spinning do
                    if led and led.Parent then
                        led.BackgroundTransparency = (led.BackgroundTransparency == 0) and 1 or 0
                    end
                    if lens and lens.Parent then
                        lens.BackgroundColor3 = Color3.fromRGB(255, 50, 50)
                    end
                    task.wait(0.3)
                end
            end)

            local startT = tick()
            task.spawn(function()
                while true do
                    local elapsed = tick() - startT
                    local t = math.clamp(elapsed / SPLASH_DURATION, 0, 1)
                    local eased = t * t * (3 - 2 * t)
                    local wob = math.sin(elapsed * 10) * 0.005 * (1 - t)
                    drone.Position = UDim2.new(0.5 + wob, 0, -0.25 + 1.05 * eased, 0)
                    drone.Rotation = math.sin(elapsed * 5) * 4 * (1 - t)
                    shadow.Size = UDim2.new(0, 50 + 50 * eased, 0, 6 + 8 * eased)
                    shadow.BackgroundTransparency = 0.75 + 0.2 * (1 - eased)
                    if t >= 1 then break end
                    task.wait(0.016)
                end
            end)

            task.delay(SPLASH_DURATION, function()
                spinning = false
                local bx, by = drone.Position.X, drone.Position.Y
                drone.Visible = false
                shadow.Visible = false
                local flash = Instance.new("Frame")
                flash.Size = UDim2.new(0, 0, 0, 0)
                flash.AnchorPoint = Vector2.new(0.5, 0.5)
                flash.Position = UDim2.new(bx, 0, by, 0)
                flash.BackgroundColor3 = Color3.fromRGB(255, 255, 230)
                flash.BorderSizePixel = 0
                flash.Parent = bg
                local fc = Instance.new("UICorner")
                fc.CornerRadius = UDim.new(1, 0)
                fc.Parent = flash
                local r1 = Instance.new("Frame")
                r1.Size = UDim2.new(0, 8, 0, 8)
                r1.AnchorPoint = Vector2.new(0.5, 0.5)
                r1.Position = UDim2.new(bx, 0, by, 0)
                r1.BackgroundColor3 = Color3.fromRGB(255, 150, 60)
                r1.BackgroundTransparency = 0.2
                r1.BorderSizePixel = 0
                r1.Parent = bg
                local r1c = Instance.new("UICorner")
                r1c.CornerRadius = UDim.new(1, 0)
                r1c.Parent = r1
                local r2 = Instance.new("Frame")
                r2.Size = UDim2.new(0, 8, 0, 8)
                r2.AnchorPoint = Vector2.new(0.5, 0.5)
                r2.Position = UDim2.new(bx, 0, by, 0)
                r2.BackgroundColor3 = Color3.fromRGB(255, 60, 60)
                r2.BackgroundTransparency = 0.35
                r2.BorderSizePixel = 0
                r2.Parent = bg
                local r2c = Instance.new("UICorner")
                r2c.CornerRadius = UDim.new(1, 0)
                r2c.Parent = r2
                TweenService:Create(flash, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.new(0, 220, 0, 220), BackgroundTransparency = 1 }):Play()
                TweenService:Create(r1, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.new(0, 240, 0, 240), BackgroundTransparency = 1 }):Play()
                TweenService:Create(r2, TweenInfo.new(0.65, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.new(0, 340, 0, 340), BackgroundTransparency = 1 }):Play()
                for i = 1, 14 do
                    local p = Instance.new("Frame")
                    p.Size = UDim2.new(0, 6, 0, 6)
                    p.AnchorPoint = Vector2.new(0.5, 0.5)
                    p.Position = UDim2.new(bx, 0, by, 0)
                    p.BackgroundColor3 = (i % 2 == 0) and Color3.fromRGB(255, 180, 60) or Color3.fromRGB(255, 80, 60)
                    p.BorderSizePixel = 0
                    p.Parent = bg
                    local pc = Instance.new("UICorner")
                    pc.CornerRadius = UDim.new(1, 0)
                    pc.Parent = p
                    local ang = math.random() * math.pi * 2
                    local dist = 70 + math.random() * 130
                    TweenService:Create(p, TweenInfo.new(0.5 + math.random() * 0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                        Position = UDim2.new(bx + math.cos(ang) * dist / 1920, 0, by + math.sin(ang) * dist / 1080, 0),
                        BackgroundTransparency = 1,
                        Size = UDim2.new(0, 0, 0, 0),
                    }):Play()
                end
                task.delay(0.7, function()
                    pcall(function() if gui and gui.Parent then gui:Destroy() end end)
                end)
            end)
        end)
    end
    pcall(showSplash)

    local fly = { vel = nil, att = nil, align = nil, curVel = Vector3.zero }
    local function stopFly()
        fly.curVel = Vector3.zero
        if fly.vel then fly.vel:Destroy() fly.vel = nil end
        if fly.att then fly.att:Destroy() fly.att = nil end
        if fly.align then fly.align:Destroy() fly.align = nil end
        local hum = getHum()
        if hum then hum.PlatformStand = false hum.AutoRotate = true end
    end
    local function startFly()
        local root, hum = getRoot(), getHum()
        if not root or not hum then return end
        hum.PlatformStand = true
        hum.AutoRotate = false
        fly.att = Instance.new("Attachment")
        fly.att.Parent = root
        fly.vel = Instance.new("LinearVelocity")
        fly.vel.Attachment0 = fly.att
        fly.vel.MaxForce = 5e5
        fly.vel.VectorVelocity = Vector3.zero
        fly.vel.Parent = root
        fly.align = Instance.new("AlignOrientation")
        fly.align.Attachment0 = fly.att
        fly.align.Mode = Enum.OrientationAlignmentMode.OneAttachment
        fly.align.MaxTorque = 1e6
        fly.align.Responsiveness = 25
        fly.align.Parent = root
    end

    RunService.RenderStepped:Connect(function(dt)
        if Stealth.Active or not Cfg.Fly.Enabled then return end
        if not fly.vel or not fly.vel.Parent then
            startFly()
            if not fly.vel then return end
        end
        local root = getRoot()
        if not root then return end
        local move = Vector3.zero
        if UIS:IsKeyDown(Enum.KeyCode.W) then move += Camera.CFrame.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.S) then move -= Camera.CFrame.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.A) then move -= Camera.CFrame.RightVector end
        if UIS:IsKeyDown(Enum.KeyCode.D) then move += Camera.CFrame.RightVector end
        if UIS:IsKeyDown(Enum.KeyCode.Space) then move += Vector3.new(0, 1, 0) end
        if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then move -= Vector3.new(0, 1, 0) end
        local target = Vector3.zero
        if move.Magnitude > 0 then target = move.Unit * Cfg.Fly.Speed end
        local t = (target.Magnitude > fly.curVel.Magnitude) and Cfg.Fly.Acceleration or Cfg.Fly.Damping
        fly.curVel = fly.curVel:Lerp(target, 1 - (1 - t) ^ (dt * 60))
        fly.vel.VectorVelocity = fly.curVel
        local look = Camera.CFrame.LookVector
        local flat = Vector3.new(look.X, 0, look.Z)
        if flat.Magnitude > 0.001 then flat = flat.Unit else flat = Vector3.new(0, 0, -1) end
        fly.align.CFrame = CFrame.lookAt(root.Position, root.Position + flat)
    end)

    RunService.Stepped:Connect(function()
        if Stealth.Active or not Cfg.Noclip.Enabled then return end
        local c = LP.Character
        if not c then return end
        for _, p in ipairs(c:GetDescendants()) do
            if p:IsA("BasePart") then p.CanCollide = false end
        end
    end)

    local aim = { target = nil, lockTime = 0, mult = 0 }
    local cache = { target = nil, time = 0 }
    local function resetAim()
        aim.target = nil aim.lockTime = 0 aim.mult = 0
    end
    local function validTarget(part, hum)
        if not part or not part.Parent then return false end
        if not part:IsDescendantOf(Workspace) then return false end
        if not hum or hum.Health <= 0 then return false end
        return true
    end
    local function inFOV(sp, mouse)
        local dx = math.abs(sp.X - mouse.X)
        local dy = math.abs(sp.Y - mouse.Y)
        if Cfg.Aimbot.FOVShape == "Square" then
            return math.max(dx, dy) <= Cfg.Aimbot.FOV
        end
        return math.sqrt(dx*dx + dy*dy) <= Cfg.Aimbot.FOV
    end
    local function getTarget()
        local now = tick()
        local myRoot = getRoot()
        if cache.target and (now - cache.time) < 0.08 then
            local hum = cache.target.Parent and cache.target.Parent:FindFirstChildOfClass("Humanoid")
            if validTarget(cache.target, hum) then
                if not myRoot or (cache.target.Position - myRoot.Position).Magnitude <= Cfg.Aimbot.MaxDistance then
                    return cache.target
                end
            end
            cache.target = nil
        end
        local mouse = UIS:GetMouseLocation()
        local best, bestDist = nil, math.huge
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr == LP or not plr.Character then continue end
            local part = plr.Character:FindFirstChild(Cfg.Aimbot.Part)
            if not part then part = plr.Character:FindFirstChild("Head") end
            local hum = plr.Character:FindFirstChildOfClass("Humanoid")
            if not validTarget(part, hum) then continue end
            if myRoot and (part.Position - myRoot.Position).Magnitude > Cfg.Aimbot.MaxDistance then continue end
            local sp, on = Camera:WorldToViewportPoint(part.Position)
            if not on then continue end
            if not inFOV(sp, mouse) then continue end
            local d = (Vector2.new(sp.X, sp.Y) - mouse).Magnitude
            if d < bestDist then bestDist = d best = part end
        end
        cache.target = best
        cache.time = now
        return best
    end

    RunService.RenderStepped:Connect(function(dt)
        if Stealth.Active or not Cfg.Aimbot.Enabled or not HAS_MOUSE then
            resetAim()
            return
        end
        if aim.target then
            local hum = aim.target.Parent and aim.target.Parent:FindFirstChildOfClass("Humanoid")
            if not validTarget(aim.target, hum) then resetAim() end
        end
        local target = getTarget()
        if not target then resetAim() return end
        if aim.target ~= target then
            aim.target = target
            aim.lockTime = tick()
            aim.mult = 0
        end
        local sp = Camera:WorldToViewportPoint(target.Position)
        local mouse = UIS:GetMouseLocation()
        local delta = Vector2.new(sp.X, sp.Y) - mouse
        local dist = delta.Magnitude
        if dist < Cfg.Aimbot.Deadzone then
            aim.mult = aim.mult * 0.8
            return
        end
        local easeIn = math.clamp((tick() - aim.lockTime) / 0.20, 0, 1)
        local easeOut = math.clamp(dist / 80, 0.25, 1)
        aim.mult = aim.mult + (easeIn * easeOut - aim.mult) * math.clamp(dt * 8, 0, 1)
        local step = delta * Cfg.Aimbot.Smoothness * aim.mult
        local subs = math.max(1, Cfg.Aimbot.SubSteps)
        local subStep = step / subs
        for i = 1, subs do
            local ok = pcall(mousemoverel, subStep.X, subStep.Y)
            if not ok then break end
        end
    end)

    local highlights = {}
    local espBoxes = {}
    local tracers = {}
    local espFrame = 0

    RunService.Heartbeat:Connect(function()
        if Stealth.Active then
            for plr, h in pairs(highlights) do
                if h and h.Parent then h:Destroy() end
                highlights[plr] = nil
            end
            return
        end
        espFrame += 1
        if espFrame % 3 ~= 0 then return end
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr == LP then continue end
            if Cfg.ESP.Enabled and plr.Character then
                local h = highlights[plr]
                if not h or not h.Parent then
                    h = Instance.new("Highlight")
                    h.Name = "ESP_Highlight"
                    h.Adornee = plr.Character
                    h.Parent = Camera
                    highlights[plr] = h
                else
                    h.Adornee = plr.Character
                end
                h.FillColor = Cfg.ESP.FillColor
                h.OutlineColor = Cfg.ESP.OutlineColor
                h.FillTransparency = Cfg.ESP.FillTransparency
                h.OutlineTransparency = 0
            else
                if highlights[plr] then highlights[plr]:Destroy() highlights[plr] = nil end
            end
        end
    end)

    local function boxCorners(part)
        local cf = part.CFrame
        local size = part.Size
        local topCF = cf * CFrame.new(0, size.Y / 2, 0)
        local botCF = cf * CFrame.new(0, -size.Y / 2, 0)
        local offs = {
            Vector3.new(-size.X/2, 0, -size.Z/2), Vector3.new(size.X/2, 0, -size.Z/2),
            Vector3.new(size.X/2, 0, size.Z/2), Vector3.new(-size.X/2, 0, size.Z/2),
        }
        local top, bot = {}, {}
        for i, o in ipairs(offs) do
            top[i] = Camera:WorldToViewportPoint((topCF * CFrame.new(o)).Position)
            bot[i] = Camera:WorldToViewportPoint((botCF * CFrame.new(o)).Position)
        end
        return top, bot
    end

    if HAS_DRAWING then
        RunService.RenderStepped:Connect(function()
            if Stealth.Active or not Cfg.ESPBox.Enabled then
                for _, b in pairs(espBoxes) do
                    if b.box then b.box.Visible = false end
                    if b.hpBg then b.hpBg.Visible = false end
                    if b.hpFill then b.hpFill.Visible = false end
                    if b.name then b.name.Visible = false end
                end
                return
            end
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr == LP or not plr.Character then continue end
                local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
                local hum = plr.Character:FindFirstChildOfClass("Humanoid")
                if not hrp or not hum or hum.Health <= 0 then
                    if espBoxes[plr] then
                        if espBoxes[plr].box then espBoxes[plr].box.Visible = false end
                        if espBoxes[plr].hpBg then espBoxes[plr].hpBg.Visible = false end
                        if espBoxes[plr].hpFill then espBoxes[plr].hpFill.Visible = false end
                        if espBoxes[plr].name then espBoxes[plr].name.Visible = false end
                    end
                    continue
                end
                local top, bot = boxCorners(hrp)
                local minX, maxX, minY, maxY = math.huge, -math.huge, math.huge, -math.huge
                local any = false
                for i = 1, 4 do
                    local t, ton = top[i]
                    local b, bon = bot[i]
                    if ton or bon then any = true end
                    for _, x in ipairs({t.X, b.X}) do
                        if x < minX then minX = x end
                        if x > maxX then maxX = x end
                    end
                    for _, y in ipairs({t.Y, b.Y}) do
                        if y < minY then minY = y end
                        if y > maxY then maxY = y end
                    end
                end
                if not espBoxes[plr] then
                    local b = {}
                    b.box = Drawing.new("Square")
                    b.box.Color = Cfg.ESPBox.Color
                    b.box.Filled = false
                    b.box.Thickness = Cfg.ESPBox.Thickness
                    b.hpBg = Drawing.new("Square")
                    b.hpBg.Color = Color3.fromRGB(0, 0, 0)
                    b.hpBg.Filled = true
                    b.hpBg.Transparency = 0.7
                    b.hpFill = Drawing.new("Square")
                    b.hpFill.Color = Color3.fromRGB(0, 255, 0)
                    b.hpFill.Filled = true
                    b.hpFill.Transparency = 1
                    b.name = Drawing.new("Text")
                    b.name.Size = 12
                    b.name.Color = Color3.fromRGB(255, 255, 255)
                    b.name.Outline = true
                    b.name.Center = true
                    espBoxes[plr] = b
                end
                local b = espBoxes[plr]
                local bw = math.max(maxX - minX, 2)
                local bh = math.max(maxY - minY, 2)
                if any and bw < 2000 and bh < 2000 then
                    b.box.Position = Vector2.new(minX, minY)
                    b.box.Size = Vector2.new(bw, bh)
                    b.box.Visible = true
                    if Cfg.ESPBox.ShowHealth then
                        local hp = math.clamp(hum.Health / hum.MaxHealth, 0, 1)
                        local barW = 3
                        b.hpBg.Position = Vector2.new(minX - barW - 3, minY)
                        b.hpBg.Size = Vector2.new(barW, bh)
                        b.hpBg.Visible = true
                        b.hpFill.Position = Vector2.new(minX - barW - 3, minY + bh * (1 - hp))
                        b.hpFill.Size = Vector2.new(barW, bh * hp)
                        b.hpFill.Color = Color3.fromRGB(255 * (1 - hp), 255 * hp, 0)
                        b.hpFill.Visible = true
                    else
                        b.hpBg.Visible = false
                        b.hpFill.Visible = false
                    end
                    if Cfg.ESPBox.ShowName then
                        b.name.Position = Vector2.new(minX + bw / 2, minY - 16)
                        b.name.Text = plr.Name
                        b.name.Visible = true
                    else
                        b.name.Visible = false
                    end
                else
                    b.box.Visible = false
                    b.hpBg.Visible = false
                    b.hpFill.Visible = false
                    b.name.Visible = false
                end
            end
        end)
    end

    if HAS_DRAWING then
        local rainbowT = 0
        RunService.RenderStepped:Connect(function(dt)
            if Stealth.Active or not Cfg.Tracers.Enabled then
                for _, l in pairs(tracers) do if l then l.Visible = false end end
                return
            end
            rainbowT += dt
            local currentColor
            if Cfg.Tracers.Rainbow then
                currentColor = Color3.fromHSV((rainbowT * 0.5) % 1, 1, 1)
            else
                local cEntry = TRACER_COLORS[Cfg.Tracers.ColorIdx] or TRACER_COLORS[1]
                currentColor = cEntry.color
                Cfg.Tracers.Color = currentColor
            end
            local vp = getVP()
            local th = aspect(Cfg.Tracers.Thickness)
            local fx, fy
            if Cfg.Tracers.Style == "Top" then fx, fy = vp.X / 2, 0
            elseif Cfg.Tracers.Style == "Bottom" then fx, fy = vp.X / 2, vp.Y
            else fx, fy = vp.X / 2, vp.Y / 2 end
            local alive = {}
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr == LP or not plr.Character then continue end
                local root = plr.Character:FindFirstChild("HumanoidRootPart")
                if not root then continue end
                alive[plr] = true
                if not tracers[plr] then
                    local line = Drawing.new("Line")
                    line.Transparency = 0.9
                    tracers[plr] = line
                end
                local line = tracers[plr]
                line.Color = currentColor
                local sp, on = Camera:WorldToViewportPoint(root.Position)
                if on then
                    line.From = Vector2.new(fx, fy)
                    line.To = Vector2.new(sp.X, sp.Y)
                    line.Thickness = th
                    line.Visible = true
                else
                    line.Visible = false
                end
            end
            for plr, line in pairs(tracers) do
                if not alive[plr] then
                    if line then
                        pcall(function() line:Remove() end)
                    end
                    tracers[plr] = nil
                end
            end
        end)
    end

    local fovCircle = nil
    local fovSquare = nil
    if HAS_DRAWING then
        fovCircle = Drawing.new("Circle")
        fovCircle.Thickness = 1
        fovCircle.Color = Color3.fromRGB(0, 255, 200)
        fovCircle.Transparency = 0.7
        fovCircle.NumSides = 64
        fovCircle.Radius = Cfg.Aimbot.FOV
        fovCircle.Visible = false
        fovSquare = Drawing.new("Square")
        fovSquare.Color = Color3.fromRGB(0, 255, 200)
        fovSquare.Thickness = 1
        fovSquare.Filled = false
        fovSquare.Visible = false
    end

    RunService.RenderStepped:Connect(function()
        if not fovCircle then return end
        if Stealth.Active or not (Cfg.Aimbot.ShowFOV and Cfg.Aimbot.Enabled) then
            fovCircle.Visible = false
            fovSquare.Visible = false
            return
        end
        local mouse = UIS:GetMouseLocation()
        local r = aspect(Cfg.Aimbot.FOV)
        if Cfg.Aimbot.FOVShape == "Square" then
            fovCircle.Visible = false
            fovSquare.Position = Vector2.new(mouse.X - r, mouse.Y - r)
            fovSquare.Size = Vector2.new(r * 2, r * 2)
            fovSquare.Visible = true
        else
            fovSquare.Visible = false
            fovCircle.Position = mouse
            fovCircle.Radius = r
            fovCircle.Visible = true
        end
    end)

    local radarGui = nil
    local radarDots = {}
    local function buildRadar()
        if radarGui then radarGui:Destroy() radarGui = nil end
        radarDots = {}
        if not Cfg.Radar.Enabled then return end
        local parent = LP:FindFirstChild("PlayerGui")
        if not parent then return end
        radarGui = Instance.new("ScreenGui")
        radarGui.Name = "dozaRadar"
        radarGui.IgnoreGuiInset = true
        radarGui.ResetOnSpawn = false
        radarGui.DisplayOrder = 999997
        radarGui.Parent = parent
        local frame = Instance.new("Frame")
        frame.Size = UDim2.new(0, Cfg.Radar.Size, 0, Cfg.Radar.Size)
        frame.Position = UDim2.new(1, -Cfg.Radar.Size - 20, 1, -Cfg.Radar.Size - 20)
        frame.BackgroundColor3 = Color3.fromRGB(12, 18, 24)
        frame.BackgroundTransparency = 0.25
        frame.BorderSizePixel = 0
        frame.Parent = radarGui
        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 8)
        corner.Parent = frame
        local stroke = Instance.new("UIStroke")
        stroke.Color = Color3.fromRGB(0, 255, 200)
        stroke.Thickness = 1
        stroke.Transparency = 0.3
        stroke.Parent = frame
        local center = Instance.new("Frame")
        center.Size = UDim2.new(0, 4, 0, 4)
        center.Position = UDim2.new(0.5, -2, 0.5, -2)
        center.BackgroundColor3 = Color3.fromRGB(0, 255, 200)
        center.BorderSizePixel = 0
        center.Parent = frame
        local cc = Instance.new("UICorner")
        cc.CornerRadius = UDim.new(1, 0)
        cc.Parent = center
    end

    task.spawn(function()
        local parent = nil
        for _ = 1, 50 do
            parent = LP:FindFirstChild("PlayerGui")
            if parent then break end
            task.wait(0.1)
        end
        if Cfg.Radar.Enabled then buildRadar() end
    end)

    RunService.RenderStepped:Connect(function()
        if not radarGui then return end
        radarGui.Enabled = not Stealth.Active and Cfg.Radar.Enabled
        if not radarGui.Enabled then return end
        local frame = radarGui:FindFirstChildOfClass("Frame")
        if not frame then return end
        local size = Cfg.Radar.Size
        local scale = Cfg.Radar.Scale
        local myRoot = getRoot()
        if not myRoot then return end
        local myPos = myRoot.Position
        local myLook = Camera.CFrame.LookVector
        local myYaw = math.atan2(-myLook.X, -myLook.Z)
        local used = {}
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr == LP or not plr.Character then continue end
            local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
            if not hrp then continue end
            local hum = plr.Character:FindFirstChildOfClass("Humanoid")
            if not hum or hum.Health <= 0 then continue end
            local rel = hrp.Position - myPos
            local rx = rel.X * math.cos(myYaw) - rel.Z * math.sin(myYaw)
            local rz = rel.X * math.sin(myYaw) + rel.Z * math.cos(myYaw)
            local px = frame.AbsolutePosition.X + size / 2 + rx * scale
            local py = frame.AbsolutePosition.Y + size / 2 + rz * scale
            if px < frame.AbsolutePosition.X or px > frame.AbsolutePosition.X + size then continue end
            if py < frame.AbsolutePosition.Y or py > frame.AbsolutePosition.Y + size then continue end
            if not radarDots[plr] then
                local dot = Instance.new("Frame")
                dot.Size = UDim2.new(0, 6, 0, 6)
                dot.BackgroundColor3 = Color3.fromRGB(255, 80, 80)
                dot.BorderSizePixel = 0
                dot.Parent = frame
                local dc = Instance.new("UICorner")
                dc.CornerRadius = UDim.new(1, 0)
                dc.Parent = dot
                radarDots[plr] = dot
            end
            local dot = radarDots[plr]
            dot.Position = UDim2.new(0, px - frame.AbsolutePosition.X - 3, 0, py - frame.AbsolutePosition.Y - 3)
            dot.Visible = true
            used[plr] = true
        end
        for plr, dot in pairs(radarDots) do
            if not used[plr] then
                if dot then dot:Destroy() end
                radarDots[plr] = nil
            end
        end
    end)

    local crossGui = nil
    local crossImg = nil
    local function buildCrosshair()
        if crossGui then crossGui:Destroy() crossGui = nil end
        if not Cfg.Crosshair.Enabled then return end
        local parent = LP:FindFirstChild("PlayerGui")
        if not parent then return end
        crossGui = Instance.new("ScreenGui")
        crossGui.Name = "dozaCrosshair"
        crossGui.IgnoreGuiInset = true
        crossGui.ResetOnSpawn = false
        crossGui.DisplayOrder = 999998
        crossGui.Parent = parent
        crossImg = Instance.new("ImageLabel")
        crossImg.AnchorPoint = Vector2.new(0.5, 0.5)
        crossImg.Position = UDim2.new(0.5, 0, 0.5, 0)
        crossImg.Size = UDim2.new(0, Cfg.Crosshair.Size, 0, Cfg.Crosshair.Size)
        crossImg.BackgroundTransparency = 1
        crossImg.Image = Cfg.Crosshair.Image
        crossImg.ScaleType = Enum.ScaleType.Fit
        crossImg.Parent = crossGui
    end
    task.spawn(function()
        local parent = nil
        for _ = 1, 50 do
            parent = LP:FindFirstChild("PlayerGui")
            if parent then break end
            task.wait(0.1)
        end
        if Cfg.Crosshair.Enabled then buildCrosshair() end
    end)

    RunService.RenderStepped:Connect(function()
        if not crossImg then return end
        crossImg.Visible = not Stealth.Active and Cfg.Crosshair.Enabled
        crossImg.Size = UDim2.new(0, Cfg.Crosshair.Size, 0, Cfg.Crosshair.Size)
        if crossImg.Image ~= Cfg.Crosshair.Image then
            crossImg.Image = Cfg.Crosshair.Image
        end
    end)

    local function doFling(char, power)
        if not char then return end
        local hrp = char:FindFirstChild("HumanoidRootPart")
        local hum = char:FindFirstChildOfClass("Humanoid")
        if not hrp or not hum then return end
        local myRoot = getRoot()
        if not myRoot then return end
        local dir = hrp.Position - myRoot.Position
        if dir.Magnitude < 0.1 then dir = Vector3.new(0, 1, 0) end
        dir = dir.Unit
        local bv = Instance.new("BodyVelocity")
        bv.Velocity = dir * (power or Cfg.Fling.Power) + Vector3.new(0, 60, 0)
        bv.MaxForce = Vector3.new(1e6, 1e6, 1e6)
        bv.Parent = hrp
        task.delay(0.15, function()
            if bv and bv.Parent then bv:Destroy() end
        end)
    end

    local function flingAll()
        local myRoot = getRoot()
        if not myRoot then return end
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr == LP or not plr.Character then continue end
            local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
            if not hrp then continue end
            if (hrp.Position - myRoot.Position).Magnitude <= Cfg.FlingAll.Radius then
                doFling(plr.Character, Cfg.FlingAll.Power)
            end
        end
    end

    RunService.Heartbeat:Connect(function()
        if Stealth.Active or not Cfg.Fling.Enabled then return end
        local myRoot = getRoot()
        if not myRoot then return end
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr == LP or not plr.Character then continue end
            local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
            if not hrp then continue end
            if (hrp.Position - myRoot.Position).Magnitude < 5 then
                doFling(plr.Character)
            end
        end
    end)

    local function applyMove()
        local hum = getHum()
        if not hum then return end
        if Cfg.Movement.Apply then
            hum.WalkSpeed = Cfg.Movement.WalkSpeed
            hum.JumpPower = Cfg.Movement.JumpPower
        else
            hum.WalkSpeed = 16
            hum.JumpPower = 50
        end
    end
    LP.CharacterAdded:Connect(function()
        task.wait(0.5)
        applyMove()
    end)

    UIS.JumpRequest:Connect(function()
        if Stealth.Active or not Cfg.InfiniteJump.Enabled then return end
        local hum = getHum()
        if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
    end)

    RunService.Heartbeat:Connect(function()
        if Stealth.Active or not Cfg.BunnyHop.Enabled then return end
        local hum = getHum()
        if not hum then return end
        if hum.FloorMaterial ~= Enum.Material.Air then
            hum:ChangeState(Enum.HumanoidStateType.Jumping)
        end
    end)

    local strafe = 1
    local lastStrafe = 0
    RunService.Heartbeat:Connect(function()
        if Stealth.Active or not Cfg.AutoStrafe.Enabled then return end
        local hum = getHum()
        if not hum or hum.FloorMaterial ~= Enum.Material.Air then return end
        if tick() - lastStrafe < 0.15 then return end
        lastStrafe = tick()
        strafe = -strafe
        pcall(function()
            VUser:CaptureController()
            if strafe > 0 then
                VUser:KeyDown(0x44)
                task.delay(0.1, function() VUser:KeyUp(0x44) end)
            else
                VUser:KeyDown(0x41)
                task.delay(0.1, function() VUser:KeyUp(0x41) end)
            end
        end)
    end)

    task.spawn(function()
        while true do
            task.wait(Cfg.AntiAFK.Interval)
            if Cfg.AntiAFK.Enabled and not Stealth.Active then
                pcall(function()
                    VUser:CaptureController()
                    VUser:ClickButton1(Vector2.new(math.random(100, 800), math.random(100, 600)))
                end)
            end
        end
    end)

    local function saveConfig()
        if not HAS_FILE then return end
        local data = {}
        for k, v in pairs(Cfg) do
            if type(v) == "table" then
                data[k] = {}
                for k2, v2 in pairs(v) do
                    if type(v2) ~= "Color3" then
                        data[k][k2] = v2
                    end
                end
            end
        end
        pcall(function()
            writefile(CONFIG_FILE, HttpService:JSONEncode(data))
        end)
    end

    local function loadConfig()
        if not HAS_FILE then return end
        if not isfile(CONFIG_FILE) then return end
        local ok, decoded = pcall(function()
            return HttpService:JSONDecode(readfile(CONFIG_FILE))
        end)
        if not ok or type(decoded) ~= "table" then return end
        for k, v in pairs(decoded) do
            if type(Cfg[k]) == "table" and type(v) == "table" then
                for k2, v2 in pairs(v) do
                    if Cfg[k][k2] ~= nil then
                        Cfg[k][k2] = v2
                    end
                end
            end
        end
        if Cfg.Aimbot.Part and not table.find(AIM_PARTS, Cfg.Aimbot.Part) then
            Cfg.Aimbot.Part = "Head"
        end
        if Cfg.Aimbot.FOVShape and not table.find(FOV_SHAPES, Cfg.Aimbot.FOVShape) then
            Cfg.Aimbot.FOVShape = "Circle"
        end
        if Cfg.Tracers.ColorIdx then
            Cfg.Tracers.ColorIdx = math.clamp(Cfg.Tracers.ColorIdx, 1, #TRACER_COLORS)
        end
        if Cfg.AspectRatio and Cfg.AspectRatio.Scale then
            Cfg.AspectRatio.Scale = math.clamp(Cfg.AspectRatio.Scale, 0.5, 2.0)
        end
    end

    task.spawn(function()
        task.wait(1)
        loadConfig()
        if Cfg.Crosshair.Enabled then buildCrosshair() end
        if Cfg.Radar.Enabled then buildRadar() end
    end)

    local function serverHop()
        pcall(function()
            local servers = {}
            local url = "https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&limit=100"
            local ok, res = pcall(function()
                return HttpService:JSONDecode(game:HttpGet(url))
            end)
            if ok and res and res.data then
                for _, s in ipairs(res.data) do
                    if s.playing < s.maxPlayers and s.id ~= game.JobId then
                        table.insert(servers, s.id)
                    end
                end
            end
            if #servers > 0 then
                TeleportService:TeleportToPlaceInstance(game.PlaceId, servers[math.random(1, #servers)], LP)
            end
        end)
    end

    local Menu = {
        x = 20, y = 20, width = 380, titleH = 40, tabH = 30, sectionH = 24, rowH = 28,
        collapsed = false, scroll = 0,
        sections = {
            { title = "Movement", startIdx = 1, endIdx = 4, tab = "Movement" },
            { title = "Aimbot", startIdx = 5, endIdx = 14, tab = "Aimbot" },
            { title = "Visuals", startIdx = 15, endIdx = 20, tab = "Visuals" },
            { title = "Fling", startIdx = 21, endIdx = 25, tab = "Fling" },
            { title = "Misc", startIdx = 26, endIdx = 33, tab = "Misc" },
            { title = "Stealth", startIdx = 34, endIdx = 35, tab = "Stealth" },
            { title = "Extra", startIdx = 36, endIdx = 52, tab = "Extra" },
        },
        items = {
            { type = "toggle", label = "Fly (F)", get = function() return Cfg.Fly.Enabled end, toggle = function() Cfg.Fly.Enabled = not Cfg.Fly.Enabled end },
            { type = "slider", label = "Fly Speed", get = function() return Cfg.Fly.Speed end, set = function(v) Cfg.Fly.Speed = v end, min = 10, max = 300, step = 5 },
            { type = "slider", label = "Fly Accel", get = function() return Cfg.Fly.Acceleration end, set = function(v) Cfg.Fly.Acceleration = v end, min = 0.02, max = 0.5, step = 0.01 },
            { type = "toggle", label = "Noclip (V)", get = function() return Cfg.Noclip.Enabled end, toggle = function() Cfg.Noclip.Enabled = not Cfg.Noclip.Enabled end },
            { type = "toggle", label = "Aimbot (U)", get = function() return Cfg.Aimbot.Enabled end, toggle = function() Cfg.Aimbot.Enabled = not Cfg.Aimbot.Enabled end },
            { type = "slider", label = "Aim Smooth", get = function() return Cfg.Aimbot.Smoothness end, set = function(v) Cfg.Aimbot.Smoothness = v end, min = 0.02, max = 0.5, step = 0.01 },
            { type = "slider", label = "Aim FOV", get = function() return Cfg.Aimbot.FOV end, set = function(v) Cfg.Aimbot.FOV = v end, min = 20, max = 400, step = 10 },
            { type = "slider", label = "Aim Substeps", get = function() return Cfg.Aimbot.SubSteps end, set = function(v) Cfg.Aimbot.SubSteps = math.floor(v) end, min = 1, max = 10, step = 1 },
            { type = "slider", label = "Aim Deadzone", get = function() return Cfg.Aimbot.Deadzone end, set = function(v) Cfg.Aimbot.Deadzone = v end, min = 0, max = 20, step = 1 },
            { type = "slider", label = "Aim MaxDist", get = function() return Cfg.Aimbot.MaxDistance end, set = function(v) Cfg.Aimbot.MaxDistance = v end, min = 50, max = 1000, step = 25 },
            { type = "cycle", label = "Aim Part", get = function() return Cfg.Aimbot.Part end, cycle = function()
                local idx = 1
                for i, v in ipairs(AIM_PARTS) do if v == Cfg.Aimbot.Part then idx = i break end end
                Cfg.Aimbot.Part = AIM_PARTS[(idx % #AIM_PARTS) + 1]
            end },
            { type = "cycle", label = "FOV Shape", get = function() return Cfg.Aimbot.FOVShape end, cycle = function()
                local idx = 1
                for i, v in ipairs(FOV_SHAPES) do if v == Cfg.Aimbot.FOVShape then idx = i break end end
                Cfg.Aimbot.FOVShape = FOV_SHAPES[(idx % #FOV_SHAPES) + 1]
            end },
            { type = "toggle", label = "Aimbot FOV", get = function() return Cfg.Aimbot.ShowFOV end, toggle = function() Cfg.Aimbot.ShowFOV = not Cfg.Aimbot.ShowFOV end },
            { type = "toggle", label = "Infinite Jump", get = function() return Cfg.InfiniteJump.Enabled end, toggle = function() Cfg.InfiniteJump.Enabled = not Cfg.InfiniteJump.Enabled end },
            { type = "toggle", label = "ESP", get = function() return Cfg.ESP.Enabled end, toggle = function() Cfg.ESP.Enabled = not Cfg.ESP.Enabled end },
            { type = "toggle", label = "Tracers", get = function() return Cfg.Tracers.Enabled end, toggle = function() Cfg.Tracers.Enabled = not Cfg.Tracers.Enabled end },
            { type = "slider", label = "Tracer Width", get = function() return Cfg.Tracers.Thickness end, set = function(v) Cfg.Tracers.Thickness = v end, min = 1, max = 6, step = 0.5 },
            { type = "cycle", label = "Tracer Style", get = function() return Cfg.Tracers.Style end, cycle = function()
                local o = {"Top", "Bottom", "Center"}
                local idx = 1
                for i, v in ipairs(o) do if v == Cfg.Tracers.Style then idx = i break end end
                Cfg.Tracers.Style = o[(idx % #o) + 1]
            end },
            { type = "cycle", label = "Tracer Color", get = function() return TRACER_COLORS[Cfg.Tracers.ColorIdx].name end, cycle = function()
                Cfg.Tracers.ColorIdx = (Cfg.Tracers.ColorIdx % #TRACER_COLORS) + 1
                Cfg.Tracers.Color = TRACER_COLORS[Cfg.Tracers.ColorIdx].color
            end },
            { type = "toggle", label = "Rainbow Tracers", get = function() return Cfg.Tracers.Rainbow end, toggle = function() Cfg.Tracers.Rainbow = not Cfg.Tracers.Rainbow end },
            { type = "toggle", label = "Walk Fling (G)", get = function() return Cfg.Fling.Enabled end, toggle = function() Cfg.Fling.Enabled = not Cfg.Fling.Enabled end },
            { type = "slider", label = "Fling Power", get = function() return Cfg.Fling.Power end, set = function(v) Cfg.Fling.Power = v end, min = 50, max = 1000, step = 25 },
            { type = "toggle", label = "Fling Touch", get = function() return Cfg.Fling.Enabled end, toggle = function() Cfg.Fling.Enabled = not Cfg.Fling.Enabled end },
            { type = "button", label = "Fling All (T)", action = function() flingAll() end },
            { type = "slider", label = "FlingAll Radius", get = function() return Cfg.FlingAll.Radius end, set = function(v) Cfg.FlingAll.Radius = v end, min = 10, max = 200, step = 5 },
            { type = "toggle", label = "Anti-AFK", get = function() return Cfg.AntiAFK.Enabled end, toggle = function() Cfg.AntiAFK.Enabled = not Cfg.AntiAFK.Enabled end },
            { type = "toggle", label = "Show FPS", get = function() return Cfg.ShowFPS end, toggle = function() Cfg.ShowFPS = not Cfg.ShowFPS end },
            { type = "toggle", label = "Show Ping", get = function() return Cfg.ShowPing end, toggle = function() Cfg.ShowPing = not Cfg.ShowPing end },
            { type = "toggle", label = "Show Players", get = function() return Cfg.ShowPlayerList end, toggle = function() Cfg.ShowPlayerList = not Cfg.ShowPlayerList end },
            { type = "toggle", label = "Watermark", get = function() return Cfg.WatermarkVisible end, toggle = function() Cfg.WatermarkVisible = not Cfg.WatermarkVisible end },
            { type = "toggle", label = "Hide on Tab", get = function() return Cfg.HideOnTab end, toggle = function() Cfg.HideOnTab = not Cfg.HideOnTab end },
            { type = "cycle", label = "ESP Color", get = function() return tostring(Cfg.ESP.Preset or 1) end, cycle = function()
                Cfg.ESP.Preset = (Cfg.ESP.Preset or 1) % #ESP_COLORS + 1
                Cfg.ESP.FillColor = ESP_COLORS[Cfg.ESP.Preset]
            end },
            { type = "toggle", label = "Auto-Panic Mod", get = function() return Stealth.AutoPanicEnabled end, toggle = function() Stealth.AutoPanicEnabled = not Stealth.AutoPanicEnabled end },
            { type = "toggle", label = "Movement Apply", get = function() return Cfg.Movement.Apply end, toggle = function() Cfg.Movement.Apply = not Cfg.Movement.Apply end },
            { type = "slider", label = "WalkSpeed", get = function() return Cfg.Movement.WalkSpeed end, set = function(v) Cfg.Movement.WalkSpeed = v end, min = 8, max = 200, step = 1 },
            { type = "slider", label = "JumpPower", get = function() return Cfg.Movement.JumpPower end, set = function(v) Cfg.Movement.JumpPower = v end, min = 50, max = 500, step = 5 },
            { type = "toggle", label = "ESP Box (B)", get = function() return Cfg.ESPBox.Enabled end, toggle = function() Cfg.ESPBox.Enabled = not Cfg.ESPBox.Enabled end },
            { type = "toggle", label = "Box Health", get = function() return Cfg.ESPBox.ShowHealth end, toggle = function() Cfg.ESPBox.ShowHealth = not Cfg.ESPBox.ShowHealth end },
            { type = "toggle", label = "Box Name", get = function() return Cfg.ESPBox.ShowName end, toggle = function() Cfg.ESPBox.ShowName = not Cfg.ESPBox.ShowName end },
            { type = "slider", label = "Box Thickness", get = function() return Cfg.ESPBox.Thickness end, set = function(v) Cfg.ESPBox.Thickness = v end, min = 1, max = 4, step = 0.5 },
            { type = "toggle", label = "Bunny Hop (N)", get = function() return Cfg.BunnyHop.Enabled end, toggle = function() Cfg.BunnyHop.Enabled = not Cfg.BunnyHop.Enabled end },
            { type = "toggle", label = "Auto Strafe (M)", get = function() return Cfg.AutoStrafe.Enabled end, toggle = function() Cfg.AutoStrafe.Enabled = not Cfg.AutoStrafe.Enabled end },
            { type = "toggle", label = "Crosshair (X)", get = function() return Cfg.Crosshair.Enabled end, toggle = function() Cfg.Crosshair.Enabled = not Cfg.Crosshair.Enabled buildCrosshair() end },
            { type = "slider", label = "Crosshair Size", get = function() return Cfg.Crosshair.Size end, set = function(v) Cfg.Crosshair.Size = v end, min = 8, max = 128, step = 2 },
            { type = "toggle", label = "Radar", get = function() return Cfg.Radar.Enabled end, toggle = function() Cfg.Radar.Enabled = not Cfg.Radar.Enabled buildRadar() end },
            { type = "slider", label = "Radar Size", get = function() return Cfg.Radar.Size end, set = function(v) Cfg.Radar.Size = v end, min = 80, max = 300, step = 10 },
            { type = "toggle", label = "Draggable Menu", get = function() return Cfg.Menu.Draggable end, toggle = function() Cfg.Menu.Draggable = not Cfg.Menu.Draggable end },
            { type = "toggle", label = "Keybind List", get = function() return Cfg.Menu.KeybindList end, toggle = function() Cfg.Menu.KeybindList = not Cfg.Menu.KeybindList end },
            { type = "toggle", label = "Aspect Ratio Fix", get = function() return Cfg.AspectRatio.Enabled end, toggle = function() Cfg.AspectRatio.Enabled = not Cfg.AspectRatio.Enabled end },
            { type = "slider", label = "UI Scale", get = function() return Cfg.AspectRatio.Scale end, set = function(v) Cfg.AspectRatio.Scale = v end, min = 0.5, max = 2.0, step = 0.05 },
            { type = "button", label = "Save Config", action = function() saveConfig() end },
            { type = "button", label = "Load Config", action = function() loadConfig() end },
            { type = "button", label = "Server Hop", action = function() serverHop() end },
        },
        aimKeys = { "Aim Smooth", "Aim FOV", "Aim Substeps", "Aim Deadzone", "Aim MaxDist", "Aimbot FOV", "Aimbot (U)" },
    }

    local rows = {}
    local secLabels = {}
    local tabLabels = {}
    local bg, border, title, subtitle, shadow, shadowSoft, acc1, acc2, acc3, collapse, hover
    local watermark, fpsText, pingText, plText, keybindText
    local scrollBarTrack, scrollBarThumb
    local searchBg, searchText
    local searchActive = false

    local function createUI()
        shadowSoft = Drawing.new("Square")
        shadowSoft.Color = Color3.fromRGB(0, 0, 0)
        shadowSoft.Filled = true
        shadowSoft.Transparency = 0.35
        shadow = Drawing.new("Square")
        shadow.Color = Color3.fromRGB(0, 0, 0)
        shadow.Filled = true
        shadow.Transparency = 0.65
        bg = Drawing.new("Square")
        bg.Color = Color3.fromRGB(12, 18, 24)
        bg.Filled = true
        bg.Transparency = 0.94
        acc1 = Drawing.new("Square")
        acc1.Color = Color3.fromRGB(0, 120, 200)
        acc1.Filled = true
        acc1.Transparency = 1
        acc2 = Drawing.new("Square")
        acc2.Color = Color3.fromRGB(0, 200, 255)
        acc2.Filled = true
        acc2.Transparency = 1
        acc3 = Drawing.new("Square")
        acc3.Color = Color3.fromRGB(120, 255, 220)
        acc3.Filled = true
        acc3.Transparency = 1
        border = Drawing.new("Square")
        border.Color = Color3.fromRGB(40, 90, 110)
        border.Filled = false
        border.Thickness = 1
        title = Drawing.new("Text")
        title.Text = GUI_NAME
        title.Color = Color3.fromRGB(180, 255, 240)
        title.Size = 22
        title.Outline = true
        subtitle = Drawing.new("Text")
        subtitle.Text = AUTHOR
        subtitle.Color = Color3.fromRGB(100, 150, 160)
        subtitle.Size = 13
        subtitle.Outline = true
        collapse = Drawing.new("Text")
        collapse.Text = "−"
        collapse.Color = Color3.fromRGB(180, 255, 240)
        collapse.Size = 20
        collapse.Outline = true
        hover = Drawing.new("Square")
        hover.Color = Color3.fromRGB(30, 70, 90)
        hover.Filled = true
        hover.Transparency = 0.55
        scrollBarTrack = Drawing.new("Square")
        scrollBarTrack.Color = Color3.fromRGB(30, 45, 55)
        scrollBarTrack.Filled = true
        scrollBarTrack.Transparency = 0.9
        scrollBarTrack.Visible = false
        scrollBarThumb = Drawing.new("Square")
        scrollBarThumb.Color = Color3.fromRGB(0, 200, 255)
        scrollBarThumb.Filled = true
        scrollBarThumb.Transparency = 0.85
        scrollBarThumb.Visible = false
        keybindText = Drawing.new("Text")
        keybindText.Size = 12
        keybindText.Color = Color3.fromRGB(180, 220, 230)
        keybindText.Outline = true
        keybindText.Text = "F=Fly V=Noclip U=Aimbot J=InfJump G=Fling T=FlingAll B=Box N=BH M=Strafe X=Cross P=Panic H=Menu"
        keybindText.Visible = false
        searchBg = Drawing.new("Square")
        searchBg.Color = Color3.fromRGB(18, 28, 36)
        searchBg.Filled = true
        searchBg.Transparency = 0.9
        searchText = Drawing.new("Text")
        searchText.Size = 13
        searchText.Color = Color3.fromRGB(180, 255, 240)
        searchText.Outline = true
        searchText.Text = "Search..."
        for i, _ in ipairs(TABS) do
            local t = Drawing.new("Text")
            t.Size = 13
            t.Color = Color3.fromRGB(160, 200, 210)
            t.Outline = true
            t.Text = TABS[i]
            tabLabels[i] = t
        end
        for i, item in ipairs(Menu.items) do
            local r = {}
            r.label = Drawing.new("Text")
            r.label.Size = 15
            r.label.Color = Color3.fromRGB(200, 230, 240)
            r.label.Outline = true
            r.value = Drawing.new("Text")
            r.value.Size = 15
            r.value.Color = Color3.fromRGB(0, 255, 200)
            r.value.Outline = true
            if item.type == "slider" then
                r.sbg = Drawing.new("Square")
                r.sbg.Color = Color3.fromRGB(30, 45, 55)
                r.sbg.Filled = true
                r.sbg.Transparency = 0.9
                r.sfill = Drawing.new("Square")
                r.sfill.Color = Color3.fromRGB(0, 200, 255)
                r.sfill.Filled = true
                r.sfill.Transparency = 0.85
                r.shand = Drawing.new("Square")
                r.shand.Color = Color3.fromRGB(180, 255, 240)
                r.shand.Filled = true
                r.shand.Transparency = 1
            elseif item.type == "button" then
                r.btnBg = Drawing.new("Square")
                r.btnBg.Color = Color3.fromRGB(25, 60, 80)
                r.btnBg.Filled = true
                r.btnBg.Transparency = 0.85
            end
            rows[i] = r
        end
        for i, _ in ipairs(Menu.sections) do
            local s = Drawing.new("Text")
            s.Size = 13
            s.Color = Color3.fromRGB(100, 170, 190)
            s.Outline = true
            secLabels[i] = s
        end
    end

    if HAS_DRAWING then pcall(createUI) end

    local function isVisibleItem(item)
        if Cfg.Menu.Search ~= "" then
            local q = Cfg.Menu.Search:lower()
            return item.label:lower():find(q, 1, true) ~= nil
        end
        return true
    end

    local function rowY(idx)
        local y = Menu.y + Menu.titleH + Menu.tabH + 34 + Menu.scroll
        for _, sec in ipairs(Menu.sections) do
            if Cfg.Menu.Search ~= "" then
                for i = sec.startIdx, sec.endIdx do
                    local item = Menu.items[i]
                    if isVisibleItem(item) then
                        if i == idx then return y end
                        y += Menu.rowH
                    end
                end
            else
                if sec.tab == Cfg.Menu.ActiveTab then
                    y += Menu.sectionH
                    for i = sec.startIdx, sec.endIdx do
                        if i == idx then return y end
                        y += Menu.rowH
                    end
                end
            end
        end
        return y
    end

    local function contentH()
        local t = Menu.titleH + Menu.tabH + 34
        if Cfg.Menu.Search ~= "" then
            for i, item in ipairs(Menu.items) do
                if isVisibleItem(item) then t += Menu.rowH end
            end
        else
            for _, sec in ipairs(Menu.sections) do
                if sec.tab == Cfg.Menu.ActiveTab then
                    t += Menu.sectionH + (sec.endIdx - sec.startIdx + 1) * Menu.rowH
                end
            end
        end
        return t + 10
    end

    local function visibleH()
        return math.min(contentH(), getVP().Y * 0.72)
    end

    local function clampScroll()
        local maxS = math.max(0, contentH() - visibleH())
        if Menu.scroll > 0 then Menu.scroll = 0 end
        if Menu.scroll < -maxS then Menu.scroll = -maxS end
    end

    local function hideAll()
        local objs = {shadow, shadowSoft, bg, acc1, acc2, acc3, border, title, subtitle, collapse, hover, watermark, fpsText, pingText, plText, keybindText, fovCircle, fovSquare, scrollBarTrack, scrollBarThumb, searchBg, searchText}
        for _, o in ipairs(objs) do if o then o.Visible = false end end
        for _, r in pairs(rows) do
            if r.label then r.label.Visible = false end
            if r.value then r.value.Visible = false end
            if r.sbg then r.sbg.Visible = false end
            if r.sfill then r.sfill.Visible = false end
            if r.shand then r.shand.Visible = false end
            if r.btnBg then r.btnBg.Visible = false end
        end
        for _, s in pairs(secLabels) do if s then s.Visible = false end end
        for _, t in pairs(tabLabels) do if t then t.Visible = false end end
        for _, l in pairs(tracers) do if l then l.Visible = false end end
        for _, b in pairs(espBoxes) do
            if b.box then b.box.Visible = false end
            if b.hpBg then b.hpBg.Visible = false end
            if b.hpFill then b.hpFill.Visible = false end
            if b.name then b.name.Visible = false end
        end
        for plr, h in pairs(highlights) do
            if h and h.Parent then h:Destroy() end
            highlights[plr] = nil
        end
    end

    local function saveState()
        SavedState = {
            Fly = Cfg.Fly.Enabled, Noclip = Cfg.Noclip.Enabled, Aimbot = Cfg.Aimbot.Enabled,
            ESP = Cfg.ESP.Enabled, ESPBox = Cfg.ESPBox.Enabled, Tracers = Cfg.Tracers.Enabled,
            InfiniteJump = Cfg.InfiniteJump.Enabled, Fling = Cfg.Fling.Enabled,
            BunnyHop = Cfg.BunnyHop.Enabled, AutoStrafe = Cfg.AutoStrafe.Enabled,
            MovementApply = Cfg.Movement.Apply, MenuVisible = Cfg.MenuVisible, WatermarkVisible = Cfg.WatermarkVisible,
        }
    end

    local function restoreState()
        if not SavedState then return end
        Cfg.Fly.Enabled = SavedState.Fly
        Cfg.Noclip.Enabled = SavedState.Noclip
        Cfg.Aimbot.Enabled = SavedState.Aimbot
        Cfg.ESP.Enabled = SavedState.ESP
        Cfg.ESPBox.Enabled = SavedState.ESPBox
        Cfg.Tracers.Enabled = SavedState.Tracers
        Cfg.InfiniteJump.Enabled = SavedState.InfiniteJump
        Cfg.Fling.Enabled = SavedState.Fling
        Cfg.BunnyHop.Enabled = SavedState.BunnyHop
        Cfg.AutoStrafe.Enabled = SavedState.AutoStrafe
        Cfg.Movement.Apply = SavedState.MovementApply
        Cfg.MenuVisible = SavedState.MenuVisible
        Cfg.WatermarkVisible = SavedState.WatermarkVisible
        SavedState = nil
    end

    local function panicFull()
        saveState()
        Cfg.Fly.Enabled = false stopFly()
        Cfg.Noclip.Enabled = false
        Cfg.Aimbot.Enabled = false
        Cfg.ESP.Enabled = false
        Cfg.ESPBox.Enabled = false
        Cfg.Tracers.Enabled = false
        Cfg.InfiniteJump.Enabled = false
        Cfg.Fling.Enabled = false
        Cfg.BunnyHop.Enabled = false
        Cfg.AutoStrafe.Enabled = false
        Cfg.Movement.Apply = false
        local hum = getHum()
        if hum then hum.WalkSpeed = 16 hum.JumpPower = 50 end
        hideAll()
        Stealth.Active = true
        Stealth.ReturnPending = false
    end

    local function stealthReturn()
        if not Stealth.Active then return end
        Stealth.Active = false
        Stealth.ReturnPending = false
        restoreState()
    end

    local function handlePanic()
        local now = tick()
        if not Stealth.Active then
            panicFull()
            Stealth.LastPanicTime = now
            return
        end
        if Stealth.ReturnPending and (now - Stealth.LastPanicTime) <= Stealth.ConfirmWindow then
            stealthReturn()
        else
            Stealth.ReturnPending = true
            Stealth.LastPanicTime = now
        end
    end

    local function isMod(name)
        local l = name:lower()
        for _, kw in ipairs(Stealth.ModeratorKeywords) do
            if l:find(kw:lower(), 1, true) then return true end
        end
        return false
    end

    Players.PlayerAdded:Connect(function(plr)
        if not Stealth.AutoPanicEnabled then return end
        if isMod(plr.Name) or isMod(plr.DisplayName) then
            if not Stealth.Active then panicFull() end
        end
    end)

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and isMod(plr.Name) then
            if not Stealth.Active then panicFull() end
            break
        end
    end

    local dragMenu = false
    local dragOffsetX, dragOffsetY = 0, 0

    if HAS_DRAWING then
        local frame = 0
        RunService.RenderStepped:Connect(function()
            if not bg then return end
            if Stealth.Active or not Cfg.MenuVisible or (Cfg.HideOnTab and UIS:GetFocusedTextBox() and not searchActive) then
                hideAll()
                return
            end
            frame += 1
            if frame % 2 ~= 0 then return end
            local w = aspect(Menu.width)
            local vh = visibleH()
            local topClip = Menu.y + Menu.titleH + Menu.tabH + 34
            local botClip = Menu.y + vh
            shadowSoft.Position = Vector2.new(Menu.x + 2, Menu.y + 2)
            shadowSoft.Size = Vector2.new(w, vh)
            shadowSoft.Visible = true
            shadow.Position = Vector2.new(Menu.x + 4, Menu.y + 4)
            shadow.Size = Vector2.new(w, vh)
            shadow.Visible = true
            bg.Position = Vector2.new(Menu.x, Menu.y)
            bg.Size = Vector2.new(w, vh)
            bg.Visible = true
            acc1.Position = Vector2.new(Menu.x, Menu.y)
            acc1.Size = Vector2.new(w, 3)
            acc1.Visible = true
            acc2.Position = Vector2.new(Menu.x, Menu.y)
            acc2.Size = Vector2.new(w * 0.7, 3)
            acc2.Visible = true
            acc3.Position = Vector2.new(Menu.x, Menu.y)
            acc3.Size = Vector2.new(w * 0.35, 3)
            acc3.Visible = true
            border.Position = Vector2.new(Menu.x, Menu.y)
            border.Size = Vector2.new(w, vh)
            border.Visible = true
            title.Position = Vector2.new(Menu.x + 12, Menu.y + 6)
            title.Visible = true
            subtitle.Position = Vector2.new(Menu.x + 12, Menu.y + 28)
            subtitle.Visible = true
            collapse.Position = Vector2.new(Menu.x + w - 24, Menu.y + 10)
            collapse.Text = Menu.collapsed and "+" or "−"
            collapse.Visible = true
            local tabY = Menu.y + Menu.titleH
            for i, tab in ipairs(TABS) do
                local tw = w / #TABS
                local tx = Menu.x + (i - 1) * tw + tw / 2
                tabLabels[i].Position = Vector2.new(tx, tabY + 8)
                tabLabels[i].Color = (Cfg.Menu.ActiveTab == tab) and Color3.fromRGB(0, 255, 200) or Color3.fromRGB(140, 170, 180)
                tabLabels[i].Visible = true
            end
            searchBg.Position = Vector2.new(Menu.x + 10, tabY + Menu.tabH + 4)
            searchBg.Size = Vector2.new(w - 20, 24)
            searchBg.Visible = true
            searchText.Position = Vector2.new(Menu.x + 18, tabY + Menu.tabH + 8)
            searchText.Text = (#Cfg.Menu.Search > 0) and Cfg.Menu.Search or "Search..."
            searchText.Color = (#Cfg.Menu.Search > 0) and Color3.fromRGB(0, 255, 200) or Color3.fromRGB(100, 150, 160)
            searchText.Visible = true
            if Cfg.Menu.KeybindList then
                keybindText.Position = Vector2.new(Menu.x, Menu.y + vh + 6)
                keybindText.Visible = true
            else
                keybindText.Visible = false
            end
            if Menu.collapsed then
                for _, r in pairs(rows) do
                    r.label.Visible = false
                    r.value.Visible = false
                    if r.sbg then r.sbg.Visible = false end
                    if r.sfill then r.sfill.Visible = false end
                    if r.shand then r.shand.Visible = false end
                    if r.btnBg then r.btnBg.Visible = false end
                end
                for _, s in pairs(secLabels) do s.Visible = false end
                for _, t in pairs(tabLabels) do t.Visible = false end
                searchBg.Visible = false
                searchText.Visible = false
                hover.Visible = false
                scrollBarTrack.Visible = false
                scrollBarThumb.Visible = false
                return
            end
            local y = Menu.y + Menu.titleH + Menu.tabH + 34 + Menu.scroll
            if Cfg.Menu.Search ~= "" then
                for i, item in ipairs(Menu.items) do
                    if isVisibleItem(item) then
                        local r = rows[i]
                        if y + Menu.rowH > topClip and y < botClip then
                            r.label.Position = Vector2.new(Menu.x + 14, y + 7)
                            r.label.Text = item.label
                            r.label.Visible = true
                            if item.type == "toggle" then
                                local val = item.get()
                                r.value.Position = Vector2.new(Menu.x + w - 44, y + 7)
                                r.value.Text = val and "[X]" or "[  ]"
                                r.value.Color = val and Color3.fromRGB(0, 255, 200) or Color3.fromRGB(100, 120, 130)
                                r.value.Visible = true
                            elseif item.type == "slider" then
                                local val = item.get()
                                local t = math.clamp((val - item.min) / (item.max - item.min), 0, 1)
                                local bx = Menu.x + 14
                                local by = y + 21
                                local bw = w - 28
                                r.sbg.Position = Vector2.new(bx, by)
                                r.sbg.Size = Vector2.new(bw, 4)
                                r.sbg.Visible = true
                                r.sfill.Position = Vector2.new(bx, by)
                                r.sfill.Size = Vector2.new(bw * t, 4)
                                r.sfill.Visible = true
                                r.shand.Position = Vector2.new(bx + bw * t - 3, by - 3)
                                r.shand.Size = Vector2.new(6, 10)
                                r.shand.Visible = true
                                r.value.Position = Vector2.new(Menu.x + w - 80, y + 7)
                                r.value.Text = (item.step < 1) and string.format("%.2f", val) or tostring(math.floor(val))
                                r.value.Color = Color3.fromRGB(0, 255, 200)
                                r.value.Visible = true
                            elseif item.type == "cycle" then
                                r.value.Position = Vector2.new(Menu.x + w - 130, y + 7)
                                r.value.Text = "◂ " .. tostring(item.get()) .. " ▸"
                                r.value.Color = Color3.fromRGB(255, 200, 100)
                                r.value.Visible = true
                            elseif item.type == "button" then
                                r.btnBg.Position = Vector2.new(Menu.x + 12, y + 3)
                                r.btnBg.Size = Vector2.new(w - 24, Menu.rowH - 6)
                                r.btnBg.Visible = true
                                r.label.Position = Vector2.new(Menu.x + w / 2 - 40, y + 7)
                                r.value.Visible = false
                            end
                        else
                            r.label.Visible = false
                            r.value.Visible = false
                            if r.sbg then r.sbg.Visible = false end
                            if r.sfill then r.sfill.Visible = false end
                            if r.shand then r.shand.Visible = false end
                            if r.btnBg then r.btnBg.Visible = false end
                        end
                        y += Menu.rowH
                    else
                        local r = rows[i]
                        r.label.Visible = false
                        r.value.Visible = false
                        if r.sbg then r.sbg.Visible = false end
                        if r.sfill then r.sfill.Visible = false end
                        if r.shand then r.shand.Visible = false end
                        if r.btnBg then r.btnBg.Visible = false end
                    end
                end
                for _, s in pairs(secLabels) do s.Visible = false end
            else
                for si, sec in ipairs(Menu.sections) do
                    if sec.tab == Cfg.Menu.ActiveTab then
                        if y + Menu.sectionH > topClip and y < botClip then
                            secLabels[si].Position = Vector2.new(Menu.x + 12, y + 3)
                            secLabels[si].Text = "▸ " .. sec.title
                            secLabels[si].Visible = true
                        else
                            secLabels[si].Visible = false
                        end
                        y += Menu.sectionH
                        for i = sec.startIdx, sec.endIdx do
                            local item = Menu.items[i]
                            local r = rows[i]
                            if y + Menu.rowH > topClip and y < botClip then
                                r.label.Position = Vector2.new(Menu.x + 14, y + 7)
                                r.label.Text = item.label
                                r.label.Visible = true
                                if item.type == "toggle" then
                                    local val = item.get()
                                    r.value.Position = Vector2.new(Menu.x + w - 44, y + 7)
                                    r.value.Text = val and "[X]" or "[  ]"
                                    r.value.Color = val and Color3.fromRGB(0, 255, 200) or Color3.fromRGB(100, 120, 130)
                                    r.value.Visible = true
                                elseif item.type == "slider" then
                                    local val = item.get()
                                    local t = math.clamp((val - item.min) / (item.max - item.min), 0, 1)
                                    local bx = Menu.x + 14
                                    local by = y + 21
                                    local bw = w - 28
                                    r.sbg.Position = Vector2.new(bx, by)
                                    r.sbg.Size = Vector2.new(bw, 4)
                                    r.sbg.Visible = true
                                    r.sfill.Position = Vector2.new(bx, by)
                                    r.sfill.Size = Vector2.new(bw * t, 4)
                                    r.sfill.Visible = true
                                    r.shand.Position = Vector2.new(bx + bw * t - 3, by - 3)
                                    r.shand.Size = Vector2.new(6, 10)
                                    r.shand.Visible = true
                                    r.value.Position = Vector2.new(Menu.x + w - 80, y + 7)
                                    r.value.Text = (item.step < 1) and string.format("%.2f", val) or tostring(math.floor(val))
                                    r.value.Color = Color3.fromRGB(0, 255, 200)
                                    r.value.Visible = true
                                elseif item.type == "cycle" then
                                    r.value.Position = Vector2.new(Menu.x + w - 130, y + 7)
                                    r.value.Text = "◂ " .. tostring(item.get()) .. " ▸"
                                    r.value.Color = Color3.fromRGB(255, 200, 100)
                                    r.value.Visible = true
                                elseif item.type == "button" then
                                    r.btnBg.Position = Vector2.new(Menu.x + 12, y + 3)
                                    r.btnBg.Size = Vector2.new(w - 24, Menu.rowH - 6)
                                    r.btnBg.Visible = true
                                    r.label.Position = Vector2.new(Menu.x + w / 2 - 40, y + 7)
                                    r.value.Visible = false
                                end
                            else
                                r.label.Visible = false
                                r.value.Visible = false
                                if r.sbg then r.sbg.Visible = false end
                                if r.sfill then r.sfill.Visible = false end
                                if r.shand then r.shand.Visible = false end
                                if r.btnBg then r.btnBg.Visible = false end
                            end
                            y += Menu.rowH
                        end
                    else
                        secLabels[si].Visible = false
                        for i = sec.startIdx, sec.endIdx do
                            local r = rows[i]
                            r.label.Visible = false
                            r.value.Visible = false
                            if r.sbg then r.sbg.Visible = false end
                            if r.sfill then r.sfill.Visible = false end
                            if r.shand then r.shand.Visible = false end
                            if r.btnBg then r.btnBg.Visible = false end
                        end
                    end
                end
            end
            local cH = contentH()
            if cH > vh then
                local trackX = Menu.x + w - 5
                local trackY = Menu.y + Menu.titleH + Menu.tabH + 34
                local trackH = vh - Menu.titleH - Menu.tabH - 36
                scrollBarTrack.Position = Vector2.new(trackX, trackY)
                scrollBarTrack.Size = Vector2.new(3, trackH)
                scrollBarTrack.Visible = true
                local maxS = cH - vh
                local tScroll = math.clamp(-Menu.scroll / maxS, 0, 1)
                local thumbH = math.max(12, trackH * (vh / cH))
                local thumbY = trackY + (trackH - thumbH) * tScroll
                scrollBarThumb.Position = Vector2.new(trackX - 1, thumbY)
                scrollBarThumb.Size = Vector2.new(5, thumbH)
                scrollBarThumb.Visible = true
            else
                scrollBarTrack.Visible = false
                scrollBarThumb.Visible = false
            end
            local mouse = UIS:GetMouseLocation()
            hover.Visible = false
            if mouse.X >= Menu.x and mouse.X <= Menu.x + w and mouse.Y >= topClip and mouse.Y <= botClip then
                for i, item in ipairs(Menu.items) do
                    local itemVisible = isVisibleItem(item) and (Cfg.Menu.Search ~= "" or (function()
                        for _, sec in ipairs(Menu.sections) do
                            if sec.tab == Cfg.Menu.ActiveTab and i >= sec.startIdx and i <= sec.endIdx then
                                return true
                            end
                        end
                        return false
                    end)())
                    if itemVisible then
                        local ry = rowY(i)
                        if mouse.Y >= ry and mouse.Y <= ry + Menu.rowH then
                            hover.Position = Vector2.new(Menu.x + 4, ry)
                            hover.Size = Vector2.new(w - 8, Menu.rowH)
                            hover.Visible = true
                            break
                        end
                    end
                end
            end
        end)
    end

    local function inRect(p, x, y, w, h)
        return p.X >= x and p.X <= x + w and p.Y >= y and p.Y <= y + h
    end

    local function updateSlider(item, mouse)
        local w = aspect(Menu.width)
        local bx = Menu.x + 14
        local bw = w - 28
        local t = math.clamp((mouse.X - bx) / bw, 0, 1)
        local v = item.min + (item.max - item.min) * t
        v = math.floor((v + item.step / 2) / item.step) * item.step
        item.set(math.clamp(v, item.min, item.max))
    end

    local function isAimLabel(label)
        for _, k in ipairs(Menu.aimKeys) do
            if k == label then return true end
        end
        return false
    end

    local dragging = nil
    local scrollDrag = nil
    local scrollTouch = nil
    local scrollTouchY = 0
    local scrollStart = 0

    UIS.InputBegan:Connect(function(input, processed)
        if processed then return end
        if searchActive then
            if input.UserInputType == Enum.UserInputType.Keyboard then
                if input.KeyCode == Enum.KeyCode.Backspace then
                    Cfg.Menu.Search = Cfg.Menu.Search:sub(1, -2)
                elseif input.KeyCode == Enum.KeyCode.Return then
                    searchActive = false
                else
                    local name = input.KeyCode.Name
                    if #name == 1 then
                        Cfg.Menu.Search = Cfg.Menu.Search .. name:lower()
                    end
                end
            end
            return
        end
        if Stealth.Active or not Cfg.MenuVisible then return end
        if HAS_DRAWING and input.UserInputType == Enum.UserInputType.MouseWheel then
            local m = UIS:GetMouseLocation()
            local w = aspect(Menu.width)
            local vh = visibleH()
            if inRect(m, Menu.x, Menu.y, w, vh) then
                local delta = (input.Position and input.Position.Z) or 0
                if delta == 0 then delta = 1 end
                Menu.scroll = Menu.scroll + delta * 35
                clampScroll()
            end
            return
        end
        if input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
        if HAS_DRAWING then
            local m = UIS:GetMouseLocation()
            local w = aspect(Menu.width)
            local vh = visibleH()
            local tabY = Menu.y + Menu.titleH
            for i, tab in ipairs(TABS) do
                local tw = w / #TABS
                local tx = Menu.x + (i - 1) * tw
                if inRect(m, tx, tabY, tw, Menu.tabH) then
                    Cfg.Menu.ActiveTab = tab
                    Menu.scroll = 0
                    return
                end
            end
            if inRect(m, Menu.x + 10, tabY + Menu.tabH + 4, w - 20, 24) then
                searchActive = true
                Cfg.Menu.Search = ""
                UIS:CaptureController()
                return
            end
            if inRect(m, Menu.x + w - 24, Menu.y + 4, 20, 20) then
                Menu.collapsed = not Menu.collapsed
                return
            end
            if Cfg.Menu.Draggable and inRect(m, Menu.x, Menu.y, w - 24, Menu.titleH) then
                dragMenu = true
                dragOffsetX = m.X - Menu.x
                dragOffsetY = m.Y - Menu.y
                return
            end
            if Menu.collapsed then return end
            if m.Y < Menu.y + Menu.titleH + Menu.tabH + 34 or m.Y > Menu.y + vh then return end
            if contentH() > vh and inRect(m, Menu.x + w - 10, Menu.y + Menu.titleH + Menu.tabH + 34, 10, vh - Menu.titleH - Menu.tabH - 34) then
                scrollDrag = true
                return
            end
            if inRect(m, Menu.x, Menu.y + Menu.titleH + Menu.tabH + 34, w - 10, vh - Menu.titleH - Menu.tabH - 34) then
                scrollTouch = true
                scrollTouchY = m.Y
                scrollStart = Menu.scroll
            end
            local topClip = Menu.y + Menu.titleH + Menu.tabH + 34
            local botClip = Menu.y + vh
            for i, item in ipairs(Menu.items) do
                local itemVisible = isVisibleItem(item) and (Cfg.Menu.Search ~= "" or (function()
                    for _, sec in ipairs(Menu.sections) do
                        if sec.tab == Cfg.Menu.ActiveTab and i >= sec.startIdx and i <= sec.endIdx then
                            return true
                        end
                    end
                    return false
                end)())
                if itemVisible then
                    local y = rowY(i)
                    if y + Menu.rowH > topClip and y < botClip and inRect(m, Menu.x, y, w, Menu.rowH) then
                        if item.type == "toggle" then
                            item.toggle()
                            if isAimLabel(item.label) then resetAim() end
                        elseif item.type == "slider" then
                            updateSlider(item, m)
                            dragging = item
                            if isAimLabel(item.label) then resetAim() end
                        elseif item.type == "cycle" then
                            item.cycle()
                        elseif item.type == "button" then
                            item.action()
                        end
                        scrollTouch = nil
                        return
                    end
                end
            end
        end
    end)

    UIS.InputChanged:Connect(function(input, processed)
        if processed or Stealth.Active then return end
        if input.UserInputType ~= Enum.UserInputType.MouseMovement then return end
        if HAS_DRAWING then
            if dragMenu then
                local m = UIS:GetMouseLocation()
                Menu.x = m.X - dragOffsetX
                Menu.y = m.Y - dragOffsetY
                return
            end
            if scrollDrag then
                local m = UIS:GetMouseLocation()
                local trackY = Menu.y + Menu.titleH + Menu.tabH + 34
                local trackH = visibleH() - Menu.titleH - Menu.tabH - 36
                local t = math.clamp((m.Y - trackY) / trackH, 0, 1)
                local maxS = math.max(0, contentH() - visibleH())
                Menu.scroll = -t * maxS
                clampScroll()
                return
            end
            if scrollTouch then
                local m = UIS:GetMouseLocation()
                Menu.scroll = scrollStart + (m.Y - scrollTouchY)
                clampScroll()
                return
            end
            if not dragging then return end
            updateSlider(dragging, UIS:GetMouseLocation())
            if isAimLabel(dragging.label) then resetAim() end
        end
    end)

    UIS.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = nil
            scrollDrag = nil
            scrollTouch = nil
            dragMenu = false
        end
    end)

    UIS.InputBegan:Connect(function(input, processed)
        if processed then return end
        if input.KeyCode == Enum.KeyCode.P then handlePanic() return end
        if Stealth.Active then return end
        if input.KeyCode == Cfg.Fly.Key then
            Cfg.Fly.Enabled = not Cfg.Fly.Enabled
            if not Cfg.Fly.Enabled then stopFly() end
        elseif input.KeyCode == Cfg.Noclip.Key then
            Cfg.Noclip.Enabled = not Cfg.Noclip.Enabled
        elseif input.KeyCode == Cfg.Aimbot.Key then
            Cfg.Aimbot.Enabled = not Cfg.Aimbot.Enabled
            if not Cfg.Aimbot.Enabled then resetAim() end
        elseif input.KeyCode == Cfg.InfiniteJump.Key then
            Cfg.InfiniteJump.Enabled = not Cfg.InfiniteJump.Enabled
        elseif input.KeyCode == Cfg.Fling.Key then
            Cfg.Fling.Enabled = not Cfg.Fling.Enabled
        elseif input.KeyCode == Cfg.FlingAll.Key then
            flingAll()
        elseif input.KeyCode == Cfg.ESPBox.Key then
            Cfg.ESPBox.Enabled = not Cfg.ESPBox.Enabled
        elseif input.KeyCode == Cfg.BunnyHop.Key then
            Cfg.BunnyHop.Enabled = not Cfg.BunnyHop.Enabled
        elseif input.KeyCode == Cfg.AutoStrafe.Key then
            Cfg.AutoStrafe.Enabled = not Cfg.AutoStrafe.Enabled
        elseif input.KeyCode == Cfg.Crosshair.Key then
            Cfg.Crosshair.Enabled = not Cfg.Crosshair.Enabled
            buildCrosshair()
        elseif input.KeyCode == Enum.KeyCode.H then
            Cfg.MenuVisible = not Cfg.MenuVisible
        end
    end)

    if HAS_DRAWING then
        watermark = Drawing.new("Text")
        watermark.Text = AUTHOR .. " | " .. GUI_NAME .. " | P=Panic"
        watermark.Size = 14
        watermark.Color = Color3.fromRGB(180, 255, 240)
        watermark.Outline = true
        watermark.Visible = true
        fpsText = Drawing.new("Text")
        fpsText.Size = 13
        fpsText.Color = Color3.fromRGB(150, 220, 230)
        fpsText.Outline = true
        fpsText.Visible = true
        pingText = Drawing.new("Text")
        pingText.Size = 13
        pingText.Color = Color3.fromRGB(150, 220, 230)
        pingText.Outline = true
        pingText.Visible = true
        plText = Drawing.new("Text")
        plText.Size = 12
        plText.Color = Color3.fromRGB(150, 220, 230)
        plText.Outline = true
        plText.Visible = true
    end

    local statFrame = 0
    local lastFps = tick()
    local fpsCount = 0
    RunService.RenderStepped:Connect(function()
        if not watermark then return end
        statFrame += 1
        fpsCount += 1
        if statFrame % 15 ~= 0 then return end
        local vp = getVP()
        local sc = aspect(1)
        watermark.Visible = not (Stealth.Active or not Cfg.WatermarkVisible)
        if watermark.Visible then
            watermark.Position = Vector2.new(10 * sc, vp.Y - 30 * sc)
        end
        if fpsText then
            if Stealth.Active or not Cfg.ShowFPS then
                fpsText.Visible = false
            else
                local now = tick()
                local fps = fpsCount / math.max(now - lastFps, 0.001)
                lastFps = now
                fpsCount = 0
                fpsText.Position = Vector2.new(10 * sc, 10 * sc)
                fpsText.Text = "FPS: " .. tostring(math.floor(fps))
                fpsText.Visible = true
            end
        end
        if pingText then
            if Stealth.Active or not Cfg.ShowPing then
                pingText.Visible = false
            else
                local p = 0
                pcall(function() p = Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
                pingText.Position = Vector2.new(10 * sc, 28 * sc)
                pingText.Text = "Ping: " .. tostring(math.floor(p)) .. " ms"
                pingText.Visible = true
            end
        end
        if plText then
            if Stealth.Active or not Cfg.ShowPlayerList then
                plText.Visible = false
            else
                local lines = {}
                for _, plr in ipairs(Players:GetPlayers()) do
                    local hum = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
                    local hp = hum and math.floor(hum.Health) or 0
                    table.insert(lines, plr.Name .. " [" .. tostring(hp) .. "]")
                end
                plText.Position = Vector2.new(vp.X - 200 * sc, 10 * sc)
                plText.Text = table.concat(lines, "\n")
                plText.Visible = true
            end
        end
    end)
end

main()
print("[doza] loaded")
