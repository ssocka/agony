local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Workspace = workspace
local Stats = game:GetService("Stats")

local LP = Players.LocalPlayer
local Camera = Workspace.CurrentCamera
local AUTHOR = "made levychess"
local GUI_NAME = "levchik"
local CORE_ACTIVE = true

local HAS_DRAWING = (Drawing ~= nil and Drawing.new ~= nil)
local HAS_MOUSE = (mousemoverel ~= nil)

local Config = {
    Fly = { Enabled = false, Speed = 60, Acceleration = 0.12, Damping = 0.10, Key = Enum.KeyCode.F },
    Noclip = { Enabled = false, Key = Enum.KeyCode.V },
    Aimbot = {
        Enabled = false, Smoothness = 0.10, FOV = 120, Part = "Head",
        Key = Enum.KeyCode.U, ShowFOV = true, SubSteps = 6, Deadzone = 3,
        MaxDistance = 500,
    },
    ESP = { Enabled = true, FillColor = Color3.fromRGB(0, 255, 100), OutlineColor = Color3.fromRGB(255, 255, 255), FillTransparency = 0.6, Preset = 1 },
    ESPBox = { Enabled = false, Key = Enum.KeyCode.B, Color = Color3.fromRGB(0, 255, 100), Thickness = 1, ShowHealth = true, ShowName = true },
    Tracers = { Enabled = true, Color = Color3.fromRGB(255, 80, 80), Thickness = 2, Style = "Top" },
    Fling = { Enabled = false, Power = 250, Key = Enum.KeyCode.G },
    Movement = { WalkSpeed = 16, JumpPower = 50, Apply = false },
    InfiniteJump = { Enabled = false, Key = Enum.KeyCode.J },
    BunnyHop = { Enabled = false, Key = Enum.KeyCode.N },
    AutoStrafe = { Enabled = false, Key = Enum.KeyCode.M },
    AntiAFK = { Enabled = true, Interval = 60 },
    MenuVisible = true,
    WatermarkVisible = true,
    ShowFPS = true,
    ShowPing = true,
    ShowPlayerList = true,
    HideOnTab = false,
}

local Stealth = {
    Active = false, LastPanicTime = 0, ConfirmWindow = 1.5,
    ReturnPending = false, AutoPanicEnabled = true,
    ModeratorKeywords = {"Moderator", "Admin", "Owner", "Developer", "MOD", "ADMIN"},
}
local SavedState = nil

local function getChar() return LP.Character end
local function getRoot()
    local c = getChar()
    return c and c:FindFirstChild("HumanoidRootPart")
end
local function getHumanoid()
    local c = getChar()
    return c and c:FindFirstChildOfClass("Humanoid")
end
local function getViewport() return Camera.ViewportSize end
local function aspectCompensate(v)
    local vp = getViewport()
    local aspect = vp.X / vp.Y
    local aspectMul = math.clamp(aspect / (16 / 9), 0.75, 1.35)
    local resMul = math.clamp(vp.X / 1920, 0.7, 1.5)
    return v * aspectMul * resMul
end

local ESP_COLORS = {
    Color3.fromRGB(0, 255, 100),
    Color3.fromRGB(255, 80, 80),
    Color3.fromRGB(80, 160, 255),
    Color3.fromRGB(255, 255, 80),
    Color3.fromRGB(255, 80, 255),
}

local flyVel, flyAtt, flyAlign
local currentFlyVelocity = Vector3.zero

local function stopFly()
    currentFlyVelocity = Vector3.zero
    if flyVel then flyVel:Destroy() flyVel = nil end
    if flyAtt then flyAtt:Destroy() flyAtt = nil end
    if flyAlign then flyAlign:Destroy() flyAlign = nil end
    local hum = getHumanoid()
    if hum then hum.PlatformStand = false hum.AutoRotate = true end
end

local function startFly()
    if not CORE_ACTIVE then return end
    local root = getRoot()
    local hum = getHumanoid()
    if not root or not hum then return end
    hum.PlatformStand = true
    hum.AutoRotate = false
    flyAtt = Instance.new("Attachment")
    flyAtt.Parent = root
    flyVel = Instance.new("LinearVelocity")
    flyVel.Attachment0 = flyAtt
    flyVel.MaxForce = 5e5
    flyVel.VectorVelocity = Vector3.zero
    flyVel.Parent = root
    flyAlign = Instance.new("AlignOrientation")
    flyAlign.Attachment0 = flyAtt
    flyAlign.Mode = Enum.OrientationAlignmentMode.OneAttachment
    flyAlign.MaxTorque = 1e6
    flyAlign.Responsiveness = 25
    flyAlign.Parent = root
end

RunService.RenderStepped:Connect(function(dt)
    if not CORE_ACTIVE then return end
    if Stealth.Active or not Config.Fly.Enabled then return end
    if not flyVel or not flyVel.Parent then
        startFly()
        if not flyVel then return end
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
    local targetVel = Vector3.zero
    if move.Magnitude > 0 then targetVel = move.Unit * Config.Fly.Speed end
    local t = (targetVel.Magnitude > currentFlyVelocity.Magnitude) and Config.Fly.Acceleration or Config.Fly.Damping
    local alpha = 1 - (1 - t) ^ (dt * 60)
    currentFlyVelocity = currentFlyVelocity:Lerp(targetVel, alpha)
    flyVel.VectorVelocity = currentFlyVelocity
    local camLook = Camera.CFrame.LookVector
    local flatLook = Vector3.new(camLook.X, 0, camLook.Z)
    if flatLook.Magnitude > 0.001 then flatLook = flatLook.Unit else flatLook = Vector3.new(0, 0, -1) end
    flyAlign.CFrame = CFrame.lookAt(root.Position, root.Position + flatLook)
end)

RunService.Stepped:Connect(function()
    if not CORE_ACTIVE then return end
    if Stealth.Active or not Config.Noclip.Enabled then return end
    local c = getChar()
    if not c then return end
    for _, part in ipairs(c:GetDescendants()) do
        if part:IsA("BasePart") then part.CanCollide = false end
    end
end)

local aimState = { lockedTarget = nil, lockTime = 0, currentMult = 0 }
local targetCache = { target = nil, time = 0 }

local function resetAimState()
    aimState.lockedTarget = nil
    aimState.lockTime = 0
    aimState.currentMult = 0
end

local function isTargetValid(part, hum)
    if not part or not part.Parent then return false end
    if not part:IsDescendantOf(Workspace) then return false end
    if not hum or hum.Health <= 0 then return false end
    return true
end

local function getTarget()
    local now = tick()
    local myRoot = getRoot()

    if targetCache.target and (now - targetCache.time) < 0.08 then
        local hum = targetCache.target.Parent and targetCache.target.Parent:FindFirstChildOfClass("Humanoid")
        if isTargetValid(targetCache.target, hum) then
            if not myRoot or (targetCache.target.Position - myRoot.Position).Magnitude <= Config.Aimbot.MaxDistance then
                return targetCache.target
            end
        end
        targetCache.target = nil
    end

    local mousePos = UIS:GetMouseLocation()
    local best, bestDist = nil, Config.Aimbot.FOV

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr == LP or not plr.Character then continue end
        local part = plr.Character:FindFirstChild(Config.Aimbot.Part)
        local hum = plr.Character:FindFirstChildOfClass("Humanoid")
        if not isTargetValid(part, hum) then continue end
        if myRoot and (part.Position - myRoot.Position).Magnitude > Config.Aimbot.MaxDistance then continue end
        local screenPos, onScreen = Camera:WorldToViewportPoint(part.Position)
        if not onScreen then continue end
        local dist = (Vector2.new(screenPos.X, screenPos.Y) - mousePos).Magnitude
        if dist < bestDist then bestDist = dist best = part end
    end

    targetCache.target = best
    targetCache.time = now
    return best
end

RunService.RenderStepped:Connect(function(dt)
    if not CORE_ACTIVE then return end
    if Stealth.Active or not Config.Aimbot.Enabled then
        resetAimState()
        return
    end
    if not HAS_MOUSE then return end
    if aimState.lockedTarget then
        local hum = aimState.lockedTarget.Parent and aimState.lockedTarget.Parent:FindFirstChildOfClass("Humanoid")
        if not isTargetValid(aimState.lockedTarget, hum) then resetAimState() end
    end
    local target = getTarget()
    if not target then resetAimState() return end
    if aimState.lockedTarget ~= target then
        aimState.lockedTarget = target
        aimState.lockTime = tick()
        aimState.currentMult = 0
    end
    local screenPos = Camera:WorldToViewportPoint(target.Position)
    local mousePos = UIS:GetMouseLocation()
    local delta = Vector2.new(screenPos.X, screenPos.Y) - mousePos
    local pixelDist = delta.Magnitude
    if pixelDist < Config.Aimbot.Deadzone then
        aimState.currentMult = aimState.currentMult * 0.8
        return
    end
    local timeSinceLock = tick() - aimState.lockTime
    local easeIn = math.clamp(timeSinceLock / 0.20, 0, 1)
    local easeOut = math.clamp(pixelDist / 80, 0.25, 1)
    local targetMult = easeIn * easeOut
    aimState.currentMult = aimState.currentMult + (targetMult - aimState.currentMult) * math.clamp(dt * 8, 0, 1)
    local totalStep = delta * Config.Aimbot.Smoothness * aimState.currentMult
    local subSteps = math.max(1, Config.Aimbot.SubSteps)
    local subStep = totalStep / subSteps
    for i = 1, subSteps do
        local ok = pcall(mousemoverel, subStep.X, subStep.Y)
        if not ok then break end
    end
end)

local highlights = {}
local espFrame = 0

RunService.Heartbeat:Connect(function()
    if not CORE_ACTIVE then
        for plr, h in pairs(highlights) do
            if h and h.Parent then h:Destroy() end
            highlights[plr] = nil
        end
        return
    end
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
        if Config.ESP.Enabled and plr.Character then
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
            h.FillColor = Config.ESP.FillColor
            h.OutlineColor = Config.ESP.OutlineColor
            h.FillTransparency = Config.ESP.FillTransparency
            h.OutlineTransparency = 0
        else
            if highlights[plr] then highlights[plr]:Destroy() highlights[plr] = nil end
        end
    end
end)

local espBoxes = {}

local function getBoxCorners(part)
    local cf = part.CFrame
    local size = part.Size
    local topCF = cf * CFrame.new(0, size.Y / 2, 0)
    local bottomCF = cf * CFrame.new(0, -size.Y / 2, 0)
    local offsets = {
        Vector3.new(-size.X/2, 0, -size.Z/2),
        Vector3.new(size.X/2, 0, -size.Z/2),
        Vector3.new(size.X/2, 0, size.Z/2),
        Vector3.new(-size.X/2, 0, size.Z/2),
    }
    local top, bottom = {}, {}
    for i, off in ipairs(offsets) do
        top[i] = Camera:WorldToViewportPoint((topCF * CFrame.new(off)).Position)
        bottom[i] = Camera:WorldToViewportPoint((bottomCF * CFrame.new(off)).Position)
    end
    return top, bottom
end

if HAS_DRAWING then
    RunService.RenderStepped:Connect(function()
        if not CORE_ACTIVE then return end
        if Stealth.Active or not Config.ESPBox.Enabled then
            for _, b in pairs(espBoxes) do
                if b.box then b.box.Visible = false end
                if b.healthBg then b.healthBg.Visible = false end
                if b.healthFill then b.healthFill.Visible = false end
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
                    if espBoxes[plr].healthBg then espBoxes[plr].healthBg.Visible = false end
                    if espBoxes[plr].healthFill then espBoxes[plr].healthFill.Visible = false end
                    if espBoxes[plr].name then espBoxes[plr].name.Visible = false end
                end
                continue
            end

            local top, bottom = getBoxCorners(hrp)
            local minX, maxX, minY, maxY = math.huge, -math.huge, math.huge, -math.huge
            local anyVisible = false
            for i = 1, 4 do
                local t, ton = top[i]
                local b, bon = bottom[i]
                if ton or bon then anyVisible = true end
                local xs = {t.X, b.X}
                local ys = {t.Y, b.Y}
                for _, x in ipairs(xs) do
                    if x < minX then minX = x end
                    if x > maxX then maxX = x end
                end
                for _, y in ipairs(ys) do
                    if y < minY then minY = y end
                    if y > maxY then maxY = y end
                end
            end

            if not espBoxes[plr] then
                local b = {}
                b.box = Drawing.new("Square")
                b.box.Color = Config.ESPBox.Color
                b.box.Filled = false
                b.box.Thickness = Config.ESPBox.Thickness
                b.healthBg = Drawing.new("Square")
                b.healthBg.Color = Color3.fromRGB(0, 0, 0)
                b.healthBg.Filled = true
                b.healthBg.Transparency = 0.7
                b.healthFill = Drawing.new("Square")
                b.healthFill.Color = Color3.fromRGB(0, 255, 0)
                b.healthFill.Filled = true
                b.healthFill.Transparency = 1
                b.name = Drawing.new("Text")
                b.name.Size = 13
                b.name.Color = Color3.fromRGB(255, 255, 255)
                b.name.Outline = true
                b.name.Center = true
                espBoxes[plr] = b
            end

            local b = espBoxes[plr]
            local boxW = math.max(maxX - minX, 2)
            local boxH = math.max(maxY - minY, 2)

            if anyVisible and boxW < 2000 and boxH < 2000 then
                b.box.Position = Vector2.new(minX, minY)
                b.box.Size = Vector2.new(boxW, boxH)
                b.box.Visible = true

                if Config.ESPBox.ShowHealth then
                    local hp = math.clamp(hum.Health / hum.MaxHealth, 0, 1)
                    local barW = 3
                    local barX = minX - barW - 3
                    b.healthBg.Position = Vector2.new(barX, minY)
                    b.healthBg.Size = Vector2.new(barW, boxH)
                    b.healthBg.Visible = true
                    b.healthFill.Position = Vector2.new(barX, minY + boxH * (1 - hp))
                    b.healthFill.Size = Vector2.new(barW, boxH * hp)
                    b.healthFill.Color = Color3.fromRGB(255 * (1 - hp), 255 * hp, 0)
                    b.healthFill.Visible = true
                else
                    b.healthBg.Visible = false
                    b.healthFill.Visible = false
                end

                if Config.ESPBox.ShowName then
                    b.name.Position = Vector2.new(minX + boxW / 2, minY - 18)
                    b.name.Text = plr.Name
                    b.name.Visible = true
                else
                    b.name.Visible = false
                end
            else
                b.box.Visible = false
                b.healthBg.Visible = false
                b.healthFill.Visible = false
                b.name.Visible = false
            end
        end
    end)
end

local tracers = {}

if HAS_DRAWING then
    RunService.RenderStepped:Connect(function()
        if not CORE_ACTIVE then return end
        if Stealth.Active or not Config.Tracers.Enabled then
            for _, l in pairs(tracers) do if l then l.Visible = false end end
            return
        end
        local vp = getViewport()
        local thickness = aspectCompensate(Config.Tracers.Thickness)
        local fromX, fromY
        if Config.Tracers.Style == "Top" then
            fromX, fromY = vp.X / 2, 0
        elseif Config.Tracers.Style == "Bottom" then
            fromX, fromY = vp.X / 2, vp.Y
        else
            fromX, fromY = vp.X / 2, vp.Y / 2
        end
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr == LP or not plr.Character then continue end
            local root = plr.Character:FindFirstChild("HumanoidRootPart")
            if not root then continue end
            if not tracers[plr] then
                local line = Drawing.new("Line")
                line.Color = Config.Tracers.Color
                line.Transparency = 0.9
                tracers[plr] = line
            end
            local line = tracers[plr]
            local screenPos, onScreen = Camera:WorldToViewportPoint(root.Position)
            if onScreen then
                line.From = Vector2.new(fromX, fromY)
                line.To = Vector2.new(screenPos.X, screenPos.Y)
                line.Thickness = thickness
                line.Visible = true
            else
                line.Visible = false
            end
        end
    end)
end

local fovCircle = nil
if HAS_DRAWING then
    fovCircle = Drawing.new("Circle")
    fovCircle.Thickness = 1
    fovCircle.Color = Color3.fromRGB(255, 255, 255)
    fovCircle.Transparency = 0.7
    fovCircle.NumSides = 64
    fovCircle.Radius = Config.Aimbot.FOV
    fovCircle.Visible = false
end

RunService.RenderStepped:Connect(function()
    if not fovCircle then return end
    if not CORE_ACTIVE then fovCircle.Visible = false return end
    if Stealth.Active or not (Config.Aimbot.ShowFOV and Config.Aimbot.Enabled) then
        fovCircle.Visible = false
        return
    end
    fovCircle.Position = UIS:GetMouseLocation()
    fovCircle.Radius = aspectCompensate(Config.Aimbot.FOV)
    fovCircle.Visible = true
end)

local function doFling(targetChar)
    if not CORE_ACTIVE then return end
    if not targetChar then return end
    local hrp = targetChar:FindFirstChild("HumanoidRootPart")
    local hum = targetChar:FindFirstChildOfClass("Humanoid")
    if not hrp or not hum then return end
    local myRoot = getRoot()
    if not myRoot then return end
    local dir = (hrp.Position - myRoot.Position)
    if dir.Magnitude < 0.1 then dir = Vector3.new(0, 1, 0) end
    dir = dir.Unit
    local bv = Instance.new("BodyVelocity")
    bv.Velocity = dir * Config.Fling.Power + Vector3.new(0, 60, 0)
    bv.MaxForce = Vector3.new(1e6, 1e6, 1e6)
    bv.Parent = hrp
    task.delay(0.15, function()
        if bv and bv.Parent then bv:Destroy() end
    end)
end

RunService.Heartbeat:Connect(function()
    if not CORE_ACTIVE then return end
    if Stealth.Active or not Config.Fling.Enabled then return end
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

local function applyMovement()
    if not CORE_ACTIVE then return end
    local hum = getHumanoid()
    if not hum then return end
    if Config.Movement.Apply then
        hum.WalkSpeed = Config.Movement.WalkSpeed
        hum.JumpPower = Config.Movement.JumpPower
    else
        hum.WalkSpeed = 16
        hum.JumpPower = 50
    end
end

LP.CharacterAdded:Connect(function()
    task.wait(0.5)
    applyMovement()
end)

UIS.JumpRequest:Connect(function()
    if not CORE_ACTIVE then return end
    if Stealth.Active or not Config.InfiniteJump.Enabled then return end
    local hum = getHumanoid()
    if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
end)

RunService.Heartbeat:Connect(function()
    if not CORE_ACTIVE then return end
    if Stealth.Active or not Config.BunnyHop.Enabled then return end
    local hum = getHumanoid()
    if not hum then return end
    if hum.FloorMaterial ~= Enum.Material.Air then
        hum:ChangeState(Enum.HumanoidStateType.Jumping)
    end
end)

local strafeDir = 1
local lastStrafeSwitch = 0

RunService.Heartbeat:Connect(function()
    if not CORE_ACTIVE then return end
    if Stealth.Active or not Config.AutoStrafe.Enabled then return end
    local hum = getHumanoid()
    if not hum then return end
    if hum.FloorMaterial ~= Enum.Material.Air then return end
    local now = tick()
    if now - lastStrafeSwitch < 0.15 then return end
    lastStrafeSwitch = now
    strafeDir = -strafeDir
    pcall(function()
        local vu = game:GetService("VirtualUser")
        vu:CaptureController()
        if strafeDir > 0 then
            vu:KeyDown(0x44)
            task.delay(0.1, function() vu:KeyUp(0x44) end)
        else
            vu:KeyDown(0x41)
            task.delay(0.1, function() vu:KeyUp(0x41) end)
        end
    end)
end)

task.spawn(function()
    while true do
        task.wait(Config.AntiAFK.Interval)
        if Config.AntiAFK.Enabled and not Stealth.Active and CORE_ACTIVE then
            pcall(function()
                local vu = game:GetService("VirtualUser")
                vu:CaptureController()
                vu:ClickButton1(Vector2.new(math.random(100, 800), math.random(100, 600)))
            end)
        end
    end
end)

local menuBg, menuBorder, menuTitle, menuSubTitle
local menuShadow, menuShadowSoft
local menuAccent1, menuAccent2, menuAccent3
local menuCollapse
local hoverBg
local menuRows = {}
local sectionLabels = {}
local watermark = nil
local fpsText, pingText, playerListText = nil, nil, nil

local function hideAllVisuals()
    if menuBg then menuBg.Visible = false end
    if menuBorder then menuBorder.Visible = false end
    if menuTitle then menuTitle.Visible = false end
    if menuSubTitle then menuSubTitle.Visible = false end
    if menuShadow then menuShadow.Visible = false end
    if menuShadowSoft then menuShadowSoft.Visible = false end
    if menuAccent1 then menuAccent1.Visible = false end
    if menuAccent2 then menuAccent2.Visible = false end
    if menuAccent3 then menuAccent3.Visible = false end
    if menuCollapse then menuCollapse.Visible = false end
    if hoverBg then hoverBg.Visible = false end
    for _, row in pairs(menuRows) do
        if row.label then row.label.Visible = false end
        if row.value then row.value.Visible = false end
        if row.sliderBg then row.sliderBg.Visible = false end
        if row.sliderFill then row.sliderFill.Visible = false end
        if row.sliderHandle then row.sliderHandle.Visible = false end
    end
    for _, sec in pairs(sectionLabels) do if sec then sec.Visible = false end end
    if fovCircle then fovCircle.Visible = false end
    for _, l in pairs(tracers) do if l then l.Visible = false end end
    for _, b in pairs(espBoxes) do
        if b.box then b.box.Visible = false end
        if b.healthBg then b.healthBg.Visible = false end
        if b.healthFill then b.healthFill.Visible = false end
        if b.name then b.name.Visible = false end
    end
    for plr, h in pairs(highlights) do
        if h and h.Parent then h:Destroy() end
        highlights[plr] = nil
    end
    if watermark then watermark.Visible = false end
    if fpsText then fpsText.Visible = false end
    if pingText then pingText.Visible = false end
    if playerListText then playerListText.Visible = false end
end

local function saveState()
    SavedState = {
        Fly = Config.Fly.Enabled, Noclip = Config.Noclip.Enabled,
        Aimbot = Config.Aimbot.Enabled, ESP = Config.ESP.Enabled,
        ESPBox = Config.ESPBox.Enabled, Tracers = Config.Tracers.Enabled,
        InfiniteJump = Config.InfiniteJump.Enabled, Fling = Config.Fling.Enabled,
        BunnyHop = Config.BunnyHop.Enabled, AutoStrafe = Config.AutoStrafe.Enabled,
        MovementApply = Config.Movement.Apply, MenuVisible = Config.MenuVisible,
        WatermarkVisible = Config.WatermarkVisible,
    }
end

local function restoreState()
    if not SavedState then return end
    Config.Fly.Enabled = SavedState.Fly
    Config.Noclip.Enabled = SavedState.Noclip
    Config.Aimbot.Enabled = SavedState.Aimbot
    Config.ESP.Enabled = SavedState.ESP
    Config.ESPBox.Enabled = SavedState.ESPBox
    Config.Tracers.Enabled = SavedState.Tracers
    Config.InfiniteJump.Enabled = SavedState.InfiniteJump
    Config.Fling.Enabled = SavedState.Fling
    Config.BunnyHop.Enabled = SavedState.BunnyHop
    Config.AutoStrafe.Enabled = SavedState.AutoStrafe
    Config.Movement.Apply = SavedState.MovementApply
    Config.MenuVisible = SavedState.MenuVisible
    Config.WatermarkVisible = SavedState.WatermarkVisible
    SavedState = nil
end

local function panicFull()
    saveState()
    Config.Fly.Enabled = false stopFly()
    Config.Noclip.Enabled = false
    Config.Aimbot.Enabled = false
    Config.ESP.Enabled = false
    Config.ESPBox.Enabled = false
    Config.Tracers.Enabled = false
    Config.InfiniteJump.Enabled = false
    Config.Fling.Enabled = false
    Config.BunnyHop.Enabled = false
    Config.AutoStrafe.Enabled = false
    Config.Movement.Apply = false
    local hum = getHumanoid()
    if hum then hum.WalkSpeed = 16 hum.JumpPower = 50 end
    hideAllVisuals()
    Stealth.Active = true
    Stealth.ReturnPending = false
end

local function stealthReturn()
    if not Stealth.Active then return end
    Stealth.Active = false
    Stealth.ReturnPending = false
    restoreState()
end

local function handlePanicKey()
    local now = tick()
    if not Stealth.Active then
        panicFull() Stealth.LastPanicTime = now return
    end
    if Stealth.ReturnPending and (now - Stealth.LastPanicTime) <= Stealth.ConfirmWindow then
        stealthReturn()
    else
        Stealth.ReturnPending = true
        Stealth.LastPanicTime = now
    end
end

local function isModeratorName(name)
    local lower = name:lower()
    for _, kw in ipairs(Stealth.ModeratorKeywords) do
        if lower:find(kw:lower(), 1, true) then return true end
    end
    return false
end

Players.PlayerAdded:Connect(function(plr)
    if not Stealth.AutoPanicEnabled then return end
    if isModeratorName(plr.Name) or isModeratorName(plr.DisplayName) then
        if not Stealth.Active then panicFull() end
    end
end)

for _, plr in ipairs(Players:GetPlayers()) do
    if plr ~= LP and isModeratorName(plr.Name) then
        if not Stealth.Active then panicFull() end
        break
    end
end

UIS.InputBegan:Connect(function(input, processed)
    if processed then return end
    if input.KeyCode == Enum.KeyCode.P then handlePanicKey() return end
    if Stealth.Active then return end
    if input.KeyCode == Config.Fly.Key then
        Config.Fly.Enabled = not Config.Fly.Enabled
        if not Config.Fly.Enabled then stopFly() end
    elseif input.KeyCode == Config.Noclip.Key then
        Config.Noclip.Enabled = not Config.Noclip.Enabled
    elseif input.KeyCode == Config.Aimbot.Key then
        Config.Aimbot.Enabled = not Config.Aimbot.Enabled
        if not Config.Aimbot.Enabled then resetAimState() end
    elseif input.KeyCode == Config.InfiniteJump.Key then
        Config.InfiniteJump.Enabled = not Config.InfiniteJump.Enabled
    elseif input.KeyCode == Config.Fling.Key then
        Config.Fling.Enabled = not Config.Fling.Enabled
    elseif input.KeyCode == Config.ESPBox.Key then
        Config.ESPBox.Enabled = not Config.ESPBox.Enabled
    elseif input.KeyCode == Config.BunnyHop.Key then
        Config.BunnyHop.Enabled = not Config.BunnyHop.Enabled
    elseif input.KeyCode == Config.AutoStrafe.Key then
        Config.AutoStrafe.Enabled = not Config.AutoStrafe.Enabled
    elseif input.KeyCode == Enum.KeyCode.H then
        Config.MenuVisible = not Config.MenuVisible
    end
end)

local Menu = {
    x = 20, y = 20, width = 320, titleH = 40, sectionH = 22, rowH = 28,
    collapsed = false,
    sections = {
        { title = "Movement", startIdx = 1,  endIdx = 4  },
        { title = "Aimbot",   startIdx = 5,  endIdx = 12 },
        { title = "Visuals",  startIdx = 13, endIdx = 16 },
        { title = "Fling",    startIdx = 17, endIdx = 19 },
        { title = "Misc",     startIdx = 20, endIdx = 26 },
        { title = "Stealth",  startIdx = 27, endIdx = 28 },
        { title = "Extra",    startIdx = 29, endIdx = 35 },
    },
    items = {
        { type = "toggle", label = "Fly (F)",        get = function() return Config.Fly.Enabled end,    toggle = function() Config.Fly.Enabled = not Config.Fly.Enabled end },
        { type = "slider", label = "Fly Speed",      get = function() return Config.Fly.Speed end,      set = function(v) Config.Fly.Speed = v end,    min = 10,  max = 300, step = 5 },
        { type = "slider", label = "Fly Accel",      get = function() return Config.Fly.Acceleration end, set = function(v) Config.Fly.Acceleration = v end, min = 0.02, max = 0.5, step = 0.01 },
        { type = "toggle", label = "Noclip (V)",     get = function() return Config.Noclip.Enabled end, toggle = function() Config.Noclip.Enabled = not Config.Noclip.Enabled end },
        { type = "toggle", label = "Aimbot (U)",     get = function() return Config.Aimbot.Enabled end, toggle = function() Config.Aimbot.Enabled = not Config.Aimbot.Enabled end },
        { type = "slider", label = "Aim Smooth",     get = function() return Config.Aimbot.Smoothness end, set = function(v) Config.Aimbot.Smoothness = v end, min = 0.02, max = 0.5, step = 0.01 },
        { type = "slider", label = "Aim FOV",        get = function() return Config.Aimbot.FOV end,     set = function(v) Config.Aimbot.FOV = v end,   min = 20, max = 400, step = 10 },
        { type = "slider", label = "Aim Substeps",   get = function() return Config.Aimbot.SubSteps end, set = function(v) Config.Aimbot.SubSteps = math.floor(v) end, min = 1, max = 10, step = 1 },
        { type = "slider", label = "Aim Deadzone",   get = function() return Config.Aimbot.Deadzone end, set = function(v) Config.Aimbot.Deadzone = v end, min = 0, max = 20, step = 1 },
        { type = "slider", label = "Aim MaxDist",    get = function() return Config.Aimbot.MaxDistance end, set = function(v) Config.Aimbot.MaxDistance = v end, min = 50, max = 1000, step = 25 },
        { type = "toggle", label = "Aimbot FOV",     get = function() return Config.Aimbot.ShowFOV end, toggle = function() Config.Aimbot.ShowFOV = not Config.Aimbot.ShowFOV end },
        { type = "toggle", label = "Infinite Jump",  get = function() return Config.InfiniteJump.Enabled end, toggle = function() Config.InfiniteJump.Enabled = not Config.InfiniteJump.Enabled end },
        { type = "toggle", label = "ESP",            get = function() return Config.ESP.Enabled end,    toggle = function() Config.ESP.Enabled = not Config.ESP.Enabled end },
        { type = "toggle", label = "Tracers",        get = function() return Config.Tracers.Enabled end, toggle = function() Config.Tracers.Enabled = not Config.Tracers.Enabled end },
        { type = "slider", label = "Tracer Width",   get = function() return Config.Tracers.Thickness end, set = function(v) Config.Tracers.Thickness = v end, min = 1, max = 6, step = 0.5 },
        { type = "cycle",  label = "Tracer Style",   get = function() return Config.Tracers.Style end, cycle = function()
            local order = {"Top", "Bottom", "Center"}
            local idx = 1
            for i, v in ipairs(order) do if v == Config.Tracers.Style then idx = i break end end
            Config.Tracers.Style = order[(idx % #order) + 1]
        end },
        { type = "toggle", label = "Walk Fling (G)", get = function() return Config.Fling.Enabled end,   toggle = function() Config.Fling.Enabled = not Config.Fling.Enabled end },
        { type = "slider", label = "Fling Power",    get = function() return Config.Fling.Power end,    set = function(v) Config.Fling.Power = v end,  min = 50, max = 1000, step = 25 },
        { type = "toggle", label = "Fling Touch",    get = function() return Config.Fling.Enabled end,   toggle = function() Config.Fling.Enabled = not Config.Fling.Enabled end },
        { type = "toggle", label = "Anti-AFK",       get = function() return Config.AntiAFK.Enabled end, toggle = function() Config.AntiAFK.Enabled = not Config.AntiAFK.Enabled end },
        { type = "toggle", label = "Show FPS",       get = function() return Config.ShowFPS end,        toggle = function() Config.ShowFPS = not Config.ShowFPS end },
        { type = "toggle", label = "Show Ping",      get = function() return Config.ShowPing end,       toggle = function() Config.ShowPing = not Config.ShowPing end },
        { type = "toggle", label = "Show Players",   get = function() return Config.ShowPlayerList end, toggle = function() Config.ShowPlayerList = not Config.ShowPlayerList end },
        { type = "toggle", label = "Watermark",      get = function() return Config.WatermarkVisible end, toggle = function() Config.WatermarkVisible = not Config.WatermarkVisible end },
        { type = "toggle", label = "Hide on Tab",    get = function() return Config.HideOnTab end,       toggle = function() Config.HideOnTab = not Config.HideOnTab end },
        { type = "cycle",  label = "ESP Color",      get = function() return tostring(Config.ESP.Preset or 1) end, cycle = function()
            Config.ESP.Preset = (Config.ESP.Preset or 1) % #ESP_COLORS + 1
            Config.ESP.FillColor = ESP_COLORS[Config.ESP.Preset]
        end },
        { type = "toggle", label = "Auto-Panic Mod", get = function() return Stealth.AutoPanicEnabled end, toggle = function() Stealth.AutoPanicEnabled = not Stealth.AutoPanicEnabled end },
        { type = "toggle", label = "Movement Apply", get = function() return Config.Movement.Apply end, toggle = function() Config.Movement.Apply = not Config.Movement.Apply end },
        { type = "slider", label = "WalkSpeed",      get = function() return Config.Movement.WalkSpeed end, set = function(v) Config.Movement.WalkSpeed = v end, min = 8, max = 200, step = 1 },
        { type = "slider", label = "JumpPower",      get = function() return Config.Movement.JumpPower end, set = function(v) Config.Movement.JumpPower = v end, min = 50, max = 500, step = 5 },
        { type = "toggle", label = "ESP Box (B)",    get = function() return Config.ESPBox.Enabled end, toggle = function() Config.ESPBox.Enabled = not Config.ESPBox.Enabled end },
        { type = "toggle", label = "Box Health",     get = function() return Config.ESPBox.ShowHealth end, toggle = function() Config.ESPBox.ShowHealth = not Config.ESPBox.ShowHealth end },
        { type = "toggle", label = "Box Name",       get = function() return Config.ESPBox.ShowName end, toggle = function() Config.ESPBox.ShowName = not Config.ESPBox.ShowName end },
        { type = "slider", label = "Box Thickness",  get = function() return Config.ESPBox.Thickness end, set = function(v) Config.ESPBox.Thickness = v end, min = 1, max = 4, step = 0.5 },
        { type = "toggle", label = "Bunny Hop (N)",  get = function() return Config.BunnyHop.Enabled end, toggle = function() Config.BunnyHop.Enabled = not Config.BunnyHop.Enabled end },
        { type = "toggle", label = "Auto Strafe (M)", get = function() return Config.AutoStrafe.Enabled end, toggle = function() Config.AutoStrafe.Enabled = not Config.AutoStrafe.Enabled end },
    },
    aimKeys = { "Aim Smooth", "Aim FOV", "Aim Substeps", "Aim Deadzone", "Aim MaxDist", "Aimbot FOV", "Aimbot (U)" },
}

local function createMenu()
    if not HAS_DRAWING then return end
    menuShadowSoft = Drawing.new("Square")
    menuShadowSoft.Color = Color3.fromRGB(0, 0, 0)
    menuShadowSoft.Filled = true
    menuShadowSoft.Transparency = 0.35
    menuShadow = Drawing.new("Square")
    menuShadow.Color = Color3.fromRGB(0, 0, 0)
    menuShadow.Filled = true
    menuShadow.Transparency = 0.65
    menuBg = Drawing.new("Square")
    menuBg.Color = Color3.fromRGB(18, 18, 24)
    menuBg.Filled = true
    menuBg.Transparency = 0.94
    menuAccent1 = Drawing.new("Square")
    menuAccent1.Color = Color3.fromRGB(90, 60, 220)
    menuAccent1.Filled = true
    menuAccent1.Transparency = 1
    menuAccent2 = Drawing.new("Square")
    menuAccent2.Color = Color3.fromRGB(140, 90, 255)
    menuAccent2.Filled = true
    menuAccent2.Transparency = 1
    menuAccent3 = Drawing.new("Square")
    menuAccent3.Color = Color3.fromRGB(180, 130, 255)
    menuAccent3.Filled = true
    menuAccent3.Transparency = 1
    menuBorder = Drawing.new("Square")
    menuBorder.Color = Color3.fromRGB(70, 70, 95)
    menuBorder.Filled = false
    menuBorder.Thickness = 1
    menuTitle = Drawing.new("Text")
    menuTitle.Text = GUI_NAME
    menuTitle.Color = Color3.fromRGB(255, 255, 255)
    menuTitle.Size = 20
    menuTitle.Center = false
    menuTitle.Outline = true
    menuSubTitle = Drawing.new("Text")
    menuSubTitle.Text = AUTHOR
    menuSubTitle.Color = Color3.fromRGB(150, 150, 170)
    menuSubTitle.Size = 11
    menuSubTitle.Center = false
    menuSubTitle.Outline = true
    menuCollapse = Drawing.new("Text")
    menuCollapse.Text = "−"
    menuCollapse.Color = Color3.fromRGB(200, 200, 220)
    menuCollapse.Size = 18
    menuCollapse.Center = false
    menuCollapse.Outline = true
    hoverBg = Drawing.new("Square")
    hoverBg.Color = Color3.fromRGB(60, 55, 90)
    hoverBg.Filled = true
    hoverBg.Transparency = 0.55
    for i, item in ipairs(Menu.items) do
        local row = {}
        row.label = Drawing.new("Text")
        row.label.Size = 13
        row.label.Color = Color3.fromRGB(220, 220, 230)
        row.label.Center = false
        row.label.Outline = true
        row.value = Drawing.new("Text")
        row.value.Size = 13
        row.value.Color = Color3.fromRGB(0, 255, 150)
        row.value.Center = false
        row.value.Outline = true
        if item.type == "slider" then
            row.sliderBg = Drawing.new("Square")
            row.sliderBg.Color = Color3.fromRGB(45, 45, 55)
            row.sliderBg.Filled = true
            row.sliderBg.Transparency = 0.9
            row.sliderFill = Drawing.new("Square")
            row.sliderFill.Color = Color3.fromRGB(120, 80, 255)
            row.sliderFill.Filled = true
            row.sliderFill.Transparency = 0.85
            row.sliderHandle = Drawing.new("Square")
            row.sliderHandle.Color = Color3.fromRGB(255, 255, 255)
            row.sliderHandle.Filled = true
            row.sliderHandle.Transparency = 1
        end
        menuRows[i] = row
    end
    for i, _ in ipairs(Menu.sections) do
        local s = Drawing.new("Text")
        s.Size = 11
        s.Color = Color3.fromRGB(140, 140, 170)
        s.Center = false
        s.Outline = true
        sectionLabels[i] = s
    end
end

if HAS_DRAWING then
    pcall(createMenu)
end

local function getRowY(index)
    local y = Menu.y + Menu.titleH
    for _, sec in ipairs(Menu.sections) do
        y += Menu.sectionH
        for i = sec.startIdx, sec.endIdx do
            if i == index then return y end
            y += Menu.rowH
        end
    end
    return y
end

local function getMenuHeight()
    if Menu.collapsed then return Menu.titleH end
    local total = Menu.titleH
    for _, sec in ipairs(Menu.sections) do
        total += Menu.sectionH
        total += (sec.endIdx - sec.startIdx + 1) * Menu.rowH
    end
    total += 10
    return total
end

if HAS_DRAWING then
    local guiFrame = 0
    RunService.RenderStepped:Connect(function()
        if not menuBg then return end
        if Stealth.Active or not Config.MenuVisible or (Config.HideOnTab and UIS:GetFocusedTextBox()) then
            hideAllVisuals()
            return
        end
        guiFrame += 1
        if guiFrame % 2 ~= 0 then return end
        local totalH = getMenuHeight()
        local w = aspectCompensate(Menu.width)
        menuShadowSoft.Position = Vector2.new(Menu.x + 2, Menu.y + 2)
        menuShadowSoft.Size = Vector2.new(w, totalH)
        menuShadowSoft.Visible = true
        menuShadow.Position = Vector2.new(Menu.x + 4, Menu.y + 4)
        menuShadow.Size = Vector2.new(w, totalH)
        menuShadow.Visible = true
        menuBg.Position = Vector2.new(Menu.x, Menu.y)
        menuBg.Size = Vector2.new(w, totalH)
        menuBg.Visible = true
        menuAccent1.Position = Vector2.new(Menu.x, Menu.y)
        menuAccent1.Size = Vector2.new(w, 3)
        menuAccent1.Visible = true
        menuAccent2.Position = Vector2.new(Menu.x, Menu.y)
        menuAccent2.Size = Vector2.new(w * 0.7, 3)
        menuAccent2.Visible = true
        menuAccent3.Position = Vector2.new(Menu.x, Menu.y)
        menuAccent3.Size = Vector2.new(w * 0.35, 3)
        menuAccent3.Visible = true
        menuBorder.Position = Vector2.new(Menu.x, Menu.y)
        menuBorder.Size = Vector2.new(w, totalH)
        menuBorder.Visible = true
        menuTitle.Position = Vector2.new(Menu.x + 12, Menu.y + 6)
        menuTitle.Visible = true
        menuSubTitle.Position = Vector2.new(Menu.x + 12, Menu.y + 26)
        menuSubTitle.Visible = true
        menuCollapse.Position = Vector2.new(Menu.x + w - 24, Menu.y + 10)
        menuCollapse.Text = Menu.collapsed and "+" or "−"
        menuCollapse.Visible = true
        if Menu.collapsed then
            for i, row in ipairs(menuRows) do
                row.label.Visible = false
                row.value.Visible = false
                if row.sliderBg then
                    row.sliderBg.Visible = false
                    row.sliderFill.Visible = false
                    row.sliderHandle.Visible = false
                end
            end
            for i, sec in ipairs(sectionLabels) do sec.Visible = false end
            hoverBg.Visible = false
            return
        end
        local y = Menu.y + Menu.titleH
        for si, sec in ipairs(Menu.sections) do
            sectionLabels[si].Position = Vector2.new(Menu.x + 12, y + 3)
            sectionLabels[si].Text = "▸ " .. sec.title
            sectionLabels[si].Visible = true
            y += Menu.sectionH
            for i = sec.startIdx, sec.endIdx do
                local item = Menu.items[i]
                local row = menuRows[i]
                row.label.Position = Vector2.new(Menu.x + 14, y + 6)
                row.label.Text = item.label
                row.label.Visible = true
                if item.type == "toggle" then
                    local val = item.get()
                    row.value.Position = Vector2.new(Menu.x + w - 44, y + 6)
                    row.value.Text = val and "[X]" or "[  ]"
                    row.value.Color = val and Color3.fromRGB(0, 255, 150) or Color3.fromRGB(120, 120, 130)
                    row.value.Visible = true
                elseif item.type == "slider" then
                    local val = item.get()
                    local t = math.clamp((val - item.min) / (item.max - item.min), 0, 1)
                    local barX = Menu.x + 14
                    local barY = y + 22
                    local barW = w - 28
                    local barH = 4
                    row.sliderBg.Position = Vector2.new(barX, barY)
                    row.sliderBg.Size = Vector2.new(barW, barH)
                    row.sliderBg.Visible = true
                    row.sliderFill.Position = Vector2.new(barX, barY)
                    row.sliderFill.Size = Vector2.new(barW * t, barH)
                    row.sliderFill.Visible = true
                    row.sliderHandle.Position = Vector2.new(barX + barW * t - 3, barY - 3)
                    row.sliderHandle.Size = Vector2.new(6, 10)
                    row.sliderHandle.Visible = true
                    row.value.Position = Vector2.new(Menu.x + w - 80, y + 6)
                    local valStr = (item.step < 1) and string.format("%.2f", val) or tostring(math.floor(val))
                    row.value.Text = valStr
                    row.value.Color = Color3.fromRGB(0, 255, 150)
                    row.value.Visible = true
                elseif item.type == "cycle" then
                    row.value.Position = Vector2.new(Menu.x + w - 110, y + 6)
                    row.value.Text = "◂ " .. tostring(item.get()) .. " ▸"
                    row.value.Color = Color3.fromRGB(255, 200, 100)
                    row.value.Visible = true
                end
                y += Menu.rowH
            end
        end
        local mouse = UIS:GetMouseLocation()
        hoverBg.Visible = false
        if mouse.X >= Menu.x and mouse.X <= Menu.x + w and mouse.Y >= Menu.y + Menu.titleH and mouse.Y <= Menu.y + totalH then
            for i, item in ipairs(Menu.items) do
                local ry = getRowY(i)
                if mouse.Y >= ry and mouse.Y <= ry + Menu.rowH then
                    hoverBg.Position = Vector2.new(Menu.x + 4, ry)
                    hoverBg.Size = Vector2.new(w - 8, Menu.rowH)
                    hoverBg.Visible = true
                    break
                end
            end
        end
    end)
end

local function pointInRect(p, x, y, w, h)
    return p.X >= x and p.X <= x + w and p.Y >= y and p.Y <= y + h
end

local function updateSliderFromMouse(item, mouse)
    local w = aspectCompensate(Menu.width)
    local barX = Menu.x + 14
    local barW = w - 28
    local t = math.clamp((mouse.X - barX) / barW, 0, 1)
    local val = item.min + (item.max - item.min) * t
    val = math.floor((val + item.step / 2) / item.step) * item.step
    val = math.clamp(val, item.min, item.max)
    item.set(val)
end

local function isAimSetting(label)
    for _, k in ipairs(Menu.aimKeys) do
        if k == label then return true end
    end
    return false
end

local draggingSlider = nil

if HAS_DRAWING then
    UIS.InputBegan:Connect(function(input, processed)
        if processed then return end
        if Stealth.Active then return end
        if not Config.MenuVisible then return end
        if input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
        local mouse = UIS:GetMouseLocation()
        local w = aspectCompensate(Menu.width)
        if pointInRect(mouse, Menu.x + w - 28, Menu.y + 6, 24, 24) then
            Menu.collapsed = not Menu.collapsed
            return
        end
        if Menu.collapsed then return end
        for i, item in ipairs(Menu.items) do
            local y = getRowY(i)
            if pointInRect(mouse, Menu.x, y, w, Menu.rowH) then
                if item.type == "toggle" then
                    item.toggle()
                    if isAimSetting(item.label) then resetAimState() end
                elseif item.type == "slider" then
                    updateSliderFromMouse(item, mouse)
                    draggingSlider = item
                    if isAimSetting(item.label) then resetAimState() end
                elseif item.type == "cycle" then
                    item.cycle()
                end
                return
            end
        end
    end)

    UIS.InputChanged:Connect(function(input, processed)
        if processed then return end
        if Stealth.Active then return end
        if not draggingSlider then return end
        if input.UserInputType ~= Enum.UserInputType.MouseMovement then return end
        updateSliderFromMouse(draggingSlider, UIS:GetMouseLocation())
        if isAimSetting(draggingSlider.label) then resetAimState() end
    end)

    UIS.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            draggingSlider = nil
        end
    end)
end

if HAS_DRAWING then
    watermark = Drawing.new("Text")
    watermark.Text = AUTHOR .. " | P=Panic P+P=Return"
    watermark.Size = 14
    watermark.Color = Color3.fromRGB(255, 255, 255)
    watermark.Outline = true
    watermark.Position = Vector2.new(10, 10)
    watermark.Visible = true
    fpsText = Drawing.new("Text")
    fpsText.Size = 13
    fpsText.Color = Color3.fromRGB(200, 200, 220)
    fpsText.Outline = true
    fpsText.Visible = true
    pingText = Drawing.new("Text")
    pingText.Size = 13
    pingText.Color = Color3.fromRGB(200, 200, 220)
    pingText.Outline = true
    pingText.Visible = true
    playerListText = Drawing.new("Text")
    playerListText.Size = 12
    playerListText.Color = Color3.fromRGB(200, 200, 220)
    playerListText.Outline = true
    playerListText.Visible = true
end

local statFrame = 0
local lastFpsTime = tick()
local fpsCount = 0

RunService.RenderStepped:Connect(function()
    if not watermark then return end
    statFrame += 1
    fpsCount += 1
    if statFrame % 15 ~= 0 then return end
    local vp = getViewport()
    local scale = aspectCompensate(1)
    if Stealth.Active or not Config.WatermarkVisible then
        watermark.Visible = false
    else
        watermark.Position = Vector2.new(10 * scale, vp.Y - 30 * scale)
        watermark.Visible = true
    end
    if fpsText then
        if Stealth.Active or not Config.ShowFPS then
            fpsText.Visible = false
        else
            local now = tick()
            local dt = now - lastFpsTime
            local fps = dt > 0 and fpsCount / dt or 0
            lastFpsTime = now
            fpsCount = 0
            fpsText.Position = Vector2.new(10 * scale, 10 * scale)
            fpsText.Text = "FPS: " .. tostring(math.floor(fps))
            fpsText.Visible = true
        end
    end
    if pingText then
        if Stealth.Active or not Config.ShowPing then
            pingText.Visible = false
        else
            local ping = 0
            pcall(function()
                ping = Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
            end)
            pingText.Position = Vector2.new(10 * scale, 28 * scale)
            pingText.Text = "Ping: " .. tostring(math.floor(ping)) .. " ms"
            pingText.Visible = true
        end
    end
    if playerListText then
        if Stealth.Active or not Config.ShowPlayerList then
            playerListText.Visible = false
        else
            local lines = {}
            for _, plr in ipairs(Players:GetPlayers()) do
                local hum = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
                local hp = hum and math.floor(hum.Health) or 0
                table.insert(lines, plr.Name .. " [" .. tostring(hp) .. "]")
            end
            playerListText.Position = Vector2.new(vp.X - 200 * scale, 10 * scale)
            playerListText.Text = table.concat(lines, "\n")
            playerListText.Visible = true
        end
    end
end)

print("[" .. AUTHOR .. "] loaded")
