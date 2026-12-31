local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Workspace = workspace
local Stats = game:GetService("Stats")
local SPLASH_IMAGE_ID = "rbxassetid://139187815037037"
local LP = Players.LocalPlayer
local Camera = Workspace.CurrentCamera
local AUTHOR = "made levychess"
local GUI_NAME = "doza"
local CORE_ACTIVE = true

local SPLASH_DURATION = 2.5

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
    ESP = { Enabled = true, FillColor = Color3.fromRGB(0, 255, 200), OutlineColor = Color3.fromRGB(255, 255, 255), FillTransparency = 0.6, Preset = 1 },
    ESPBox = { Enabled = false, Key = Enum.KeyCode.B, Color = Color3.fromRGB(0, 255, 200), Thickness = 1, ShowHealth = true, ShowName = true },
    Tracers = { Enabled = true, Color = Color3.fromRGB(255, 100, 100), Thickness = 2, Style = "Top" },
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
    Color3.fromRGB(0, 255, 200),
    Color3.fromRGB(255, 80, 80),
    Color3.fromRGB(80, 160, 255),
    Color3.fromRGB(255, 255, 80),
    Color3.fromRGB(255, 80, 255),
}

local splashGui = nil

local function showSplash()
    pcall(function()
        local parent = game:GetService("CoreGui")
        if not parent then parent = LP:WaitForChild("PlayerGui") end
        splashGui = Instance.new("ScreenGui")
        splashGui.Name = "dozaSplash"
        splashGui.IgnoreGuiInset = true
        splashGui.DisplayOrder = 999999
        splashGui.Parent = parent
        local frame = Instance.new("Frame")
        frame.Size = UDim2.new(0, 260, 0, 300)
        frame.AnchorPoint = Vector2.new(0.5, 0.5)
        frame.Position = UDim2.new(0.5, 0, 0.5, 0)
        frame.BackgroundColor3 = Color3.fromRGB(14, 18, 26)
        frame.BackgroundTransparency = 0.15
        frame.BorderSizePixel = 0
        frame.Parent = splashGui
        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 16)
        corner.Parent = frame
        local stroke = Instance.new("UIStroke")
        stroke.Color = Color3.fromRGB(0, 255, 200)
        stroke.Thickness = 1.5
        stroke.Transparency = 0.2
        stroke.Parent = frame
        local img = Instance.new("ImageLabel")
        img.Size = UDim2.new(1, -24, 1, -60)
        img.Position = UDim2.new(0, 12, 0, 12)
        img.BackgroundTransparency = 1
        img.Image = SPLASH_IMAGE_ID
        img.ScaleType = Enum.ScaleType.Fit
        img.Parent = frame
        local label = Instance.new("TextLabel")
        label.Size = UDim2.new(1, 0, 0, 30)
        label.Position = UDim2.new(0, 0, 1, -40)
        label.BackgroundTransparency = 1
        label.Text = "doza"
        label.TextColor3 = Color3.fromRGB(0, 255, 200)
        label.Font = Enum.Font.GothamBold
        label.TextSize = 18
        label.Parent = frame
        task.delay(SPLASH_DURATION, function()
            if splashGui then
                splashGui:Destroy()
                splashGui = nil
            end
        end)
    end)
end

showSplash()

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
                b.name.Size = 12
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
                    b.name.Position = Vector2.new(minX + boxW / 2, minY - 16)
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
    fovCircle.Color = Color3.fromRGB(0, 255, 200)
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
    if isModeratorName(plr.Name) or isModerator
