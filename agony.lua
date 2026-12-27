--[[
    AGONY HUB (LocalScript -> StarterPlayerScripts)
    Тёмно-фиолетовая тема
    Фичи: Fly, Fling, Noclip, ESP, Tracers, Speed, InfJump, TFling, Anti-Fling,
          Aimbot (always-on, head, camera lock, smooth/FOV, center dot),
          Trigger Bot, Stretch Res (3:4 по умолчанию)
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local VirtualInputManager = game:GetService("VirtualInputManager")

local player = Players.LocalPlayer

-- ============ STATE ============
local flying = false
local flySpeed = 60
local noclipOn = false
local flingOn = false
local flingTouchConn = nil
local speedHackOn = false
local infJumpOn = false

local SPEED_MULT = 6.25
local JUMP_MULT = 1.4
local DEFAULT_WALKSPEED = 16
local DEFAULT_JUMPPOWER = 50

local FLING_SPIN = 10000
local TOUCH_BOOST = 3000

local targetFlingOn = false
local targetFlingPlayer = nil

-- Aimbot (always-on, head only)
local AIM = {
    Enabled = false,
    Smooth = 6,
    FOV = 180,
    Mode = "Nearest",
    Circle = true,
    MaxDist = 2000,
    Target = nil,
}

-- Trigger Bot
local TRIG = {
    Enabled = false,
    FOV = 40,
    Delay = 0,
    Hold = false,
    MaxDist = 2000,
    Holding = false,
    LastFire = 0,
}

-- Stretch Res
local STRETCH = {
    Enabled = false,
    Ratio = "3:4", -- строкой, парсим в числа
    Scale = 1,     -- вычисляется
}

-- Anti-Fling
local Anti = {
    AntiFling = true,
    Revenge = true,
    ESP = true,
    Tracers = true,
    Attempts = true,
    MaxVelocity = 150,
    DetectionRange = 30,
    FlingPower = 100000,
    Cooldown = false,
    SafePos = nil,
    LastAttacker = nil,
    Highlights = {},
    TracerFrames = {},
    Labels = {},
    FlingerMark = {},
    AttemptCount = {},
    VelHistory = {},
    Scores = {},
}

-- Binds
local BINDS = {
    Fly = "P", Fling = "K", Noclip = "N",
    Speed = "J", TFling = "U", InfJump = "H",
}

-- ============ CONFIG ============
local CFG_FILE = "hub_config.json"

local function saveCfg()
    pcall(function()
        writefile(CFG_FILE, HttpService:JSONEncode({
            binds = BINDS,
            flySpeed = flySpeed,
            wsMult = SPEED_MULT,
            aim = {
                Enabled = AIM.Enabled, Smooth = AIM.Smooth, FOV = AIM.FOV,
                Mode = AIM.Mode, Circle = AIM.Circle, MaxDist = AIM.MaxDist,
            },
            trig = {
                Enabled = TRIG.Enabled, FOV = TRIG.FOV, Delay = TRIG.Delay,
                Hold = TRIG.Hold, MaxDist = TRIG.MaxDist,
            },
            stretch = {
                Enabled = STRETCH.Enabled, Ratio = STRETCH.Ratio,
            },
            states = {
                Fly = flying, Fling = flingOn, Noclip = noclipOn,
                Speed = speedHackOn, InfJump = infJumpOn,
                Anti = Anti.AntiFling, Revenge = Anti.Revenge,
                ESP = Anti.ESP, Tracers = Anti.Tracers, Counter = Anti.Attempts,
            },
        }))
    end)
end

local function loadCfg()
    local ok, data = pcall(function()
        if isfile and isfile(CFG_FILE) then
            return HttpService:JSONDecode(readfile(CFG_FILE))
        end
    end)
    if ok and type(data) == "table" then
        if type(data.binds) == "table" then
            for k, v in pairs(data.binds) do
                if BINDS[k] ~= nil and type(v) == "string" then BINDS[k] = v end
            end
        end
        if type(data.flySpeed) == "number" then flySpeed = math.clamp(math.floor(data.flySpeed), 1, 500) end
        if type(data.wsMult) == "number" then SPEED_MULT = math.clamp(data.wsMult, 1, 100) end
        if type(data.aim) == "table" then
            local a = data.aim
            if type(a.Enabled) == "boolean" then AIM.Enabled = a.Enabled end
            if type(a.Smooth) == "number" then AIM.Smooth = math.clamp(math.floor(a.Smooth), 1, 50) end
            if type(a.FOV) == "number" then AIM.FOV = math.clamp(math.floor(a.FOV), 20, 1000) end
            if a.Mode == "Nearest" or a.Mode == "Aim" or a.Mode == "LowHP" then AIM.Mode = a.Mode end
            if type(a.Circle) == "boolean" then AIM.Circle = a.Circle end
            if type(a.MaxDist) == "number" then AIM.MaxDist = math.clamp(math.floor(a.MaxDist), 10, 10000) end
        end
        if type(data.trig) == "table" then
            local t = data.trig
            if type(t.Enabled) == "boolean" then TRIG.Enabled = t.Enabled end
            if type(t.FOV) == "number" then TRIG.FOV = math.clamp(math.floor(t.FOV), 5, 500) end
            if type(t.Delay) == "number" then TRIG.Delay = math.clamp(math.floor(t.Delay), 0, 1000) end
            if type(t.Hold) == "boolean" then TRIG.Hold = t.Hold end
            if type(t.MaxDist) == "number" then TRIG.MaxDist = math.clamp(math.floor(t.MaxDist), 10, 10000) end
        end
        if type(data.stretch) == "table" then
            local s = data.stretch
            if type(s.Enabled) == "boolean" then STRETCH.Enabled = s.Enabled end
            if type(s.Ratio) == "string" then STRETCH.Ratio = s.Ratio end
        end
        return data.states
    end
    return nil
end
local savedStates = loadCfg()

-- ============ ТЁМНО-ФИОЛЕТОВАЯ ТЕМА ============
local THEME = {
    bg          = Color3.fromRGB(16, 12, 24),
    header      = Color3.fromRGB(28, 20, 42),
    row         = Color3.fromRGB(24, 18, 36),
    rowHover    = Color3.fromRGB(36, 26, 54),
    text        = Color3.fromRGB(238, 232, 250),
    subtext     = Color3.fromRGB(150, 138, 175),
    button      = Color3.fromRGB(38, 28, 58),
    switchOff   = Color3.fromRGB(62, 50, 88),
    inputBg     = Color3.fromRGB(12, 9, 20),
    on          = Color3.fromRGB(150, 80, 255),
    protect     = Color3.fromRGB(180, 120, 255),
    accent      = {
        Fly = Color3.fromRGB(130, 90, 255),
        Fling = Color3.fromRGB(190, 90, 255),
        Noclip = Color3.fromRGB(110, 60, 200),
        Speed = Color3.fromRGB(220, 70, 180),
        TFling = Color3.fromRGB(230, 80, 200),
        InfJump = Color3.fromRGB(90, 150, 255),
        Anti = Color3.fromRGB(160, 120, 255),
        Rev = Color3.fromRGB(120, 70, 200),
        Esp = Color3.fromRGB(150, 110, 255),
        Aim = Color3.fromRGB(255, 90, 140),
        Trig = Color3.fromRGB(255, 140, 90),
        Str = Color3.fromRGB(110, 220, 170),
    },
}

local function corner(inst, r)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, r)
    c.Parent = inst
end

-- ============ GUI ============
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "AgonyHub"
screenGui.ResetOnSpawn = false
screenGui.DisplayOrder = 100
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.IgnoreGuiInset = true
screenGui.Parent = player:WaitForChild("PlayerGui")

local frame = Instance.new("Frame")
frame.Name = "HubWindow"
frame.Size = UDim2.fromOffset(250, 460)
frame.Position = UDim2.fromOffset(24, 90)
frame.BackgroundColor3 = THEME.bg
frame.BorderSizePixel = 0
frame.Active = false
frame.Parent = screenGui
corner(frame, 14)

local frameStroke = Instance.new("UIStroke")
frameStroke.Color = Color3.fromRGB(90, 60, 140)
frameStroke.Thickness = 1
frameStroke.Transparency = 0.25
frameStroke.Parent = frame

local header = Instance.new("Frame")
header.Size = UDim2.new(1, 0, 0, 40)
header.BackgroundColor3 = THEME.header
header.BorderSizePixel = 0
header.Parent = frame
corner(header, 14)

local headerLabel = Instance.new("TextLabel")
headerLabel.Size = UDim2.new(1, -90, 1, 0)
headerLabel.Position = UDim2.fromOffset(12, 0)
headerLabel.BackgroundTransparency = 1
headerLabel.Text = "AGONY"
headerLabel.TextColor3 = THEME.text
headerLabel.Font = Enum.Font.GothamBold
headerLabel.TextSize = 14
headerLabel.TextXAlignment = Enum.TextXAlignment.Left
headerLabel.Parent = header

local function headerBtn(txt, xoff)
    local b = Instance.new("TextButton")
    b.Size = UDim2.fromOffset(26, 26)
    b.AnchorPoint = Vector2.new(1, 0)
    b.Position = UDim2.new(1, xoff, 0, 7)
    b.BackgroundColor3 = THEME.button
    b.Text = txt
    b.TextColor3 = THEME.text
    b.Font = Enum.Font.GothamBold
    b.TextSize = 12
    b.AutoButtonColor = true
    b.Parent = header
    corner(b, 8)
    return b
end

local minBtn = headerBtn("–", -8)
local maxBtn = headerBtn("□", -40)

local content = Instance.new("ScrollingFrame")
content.Position = UDim2.fromOffset(8, 46)
content.Size = UDim2.new(1, -16, 1, -74)
content.BackgroundTransparency = 1
content.BorderSizePixel = 0
content.ScrollBarThickness = 3
content.ScrollBarImageColor3 = THEME.protect
content.CanvasSize = UDim2.new()
content.AutomaticCanvasSize = Enum.AutomaticSize.Y
content.Parent = frame

local list = Instance.new("UIListLayout")
list.Padding = UDim.new(0, 5)
list.SortOrder = Enum.SortOrder.LayoutOrder
list.Parent = content

local statusLabel = Instance.new("TextLabel")
statusLabel.AnchorPoint = Vector2.new(0, 1)
statusLabel.Position = UDim2.new(0, 10, 1, -8)
statusLabel.Size = UDim2.new(1, -20, 0, 14)
statusLabel.BackgroundTransparency = 1
statusLabel.Text = "Ready"
statusLabel.TextColor3 = THEME.subtext
statusLabel.Font = Enum.Font.Gotham
statusLabel.TextSize = 11
statusLabel.TextXAlignment = Enum.TextXAlignment.Left
statusLabel.TextTruncate = Enum.TextTruncate.AtEnd
statusLabel.Parent = frame

local function setStatus(text)
    statusLabel.Text = text
end

local function toggleHub()
    frame.Visible = not frame.Visible
end
minBtn.Activated:Connect(toggleHub)

UserInputService.InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.KeyCode == Enum.KeyCode.RightShift then toggleHub() end
end)

-- ============ DRAG ============
local dragging = false
local dragStart, frameStart
local maximized = false
local savedGeom

local function clampFramePos()
    local cam = workspace.CurrentCamera
    if not cam then return end
    local vp = cam.ViewportSize
    local p = frame.Position
    frame.Position = UDim2.new(
        p.X.Scale, math.clamp(p.X.Offset, -(frame.Size.X.Offset - 60), math.max(60, vp.X - 60)),
        p.Y.Scale, math.clamp(p.Y.Offset, 0, math.max(8, vp.Y - 40))
    )
end

header.InputBegan:Connect(function(input)
    if maximized then return end
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        frameStart = frame.Position
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if not dragging then return end
    if input.UserInputType ~= Enum.UserInputType.MouseMovement
        and input.UserInputType ~= Enum.UserInputType.Touch then return end
    local delta = input.Position - dragStart
    frame.Position = UDim2.new(
        frameStart.X.Scale, frameStart.X.Offset + delta.X,
        frameStart.Y.Scale, frameStart.Y.Offset + delta.Y
    )
    clampFramePos()
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end)

local function toggleMaximize()
    if maximized then
        maximized = false
        if savedGeom then
            frame.Size = savedGeom.size
            frame.Position = savedGeom.pos
        end
    else
        maximized = true
        savedGeom = { size = frame.Size, pos = frame.Position }
        local cam = workspace.CurrentCamera
        local vp = cam and cam.ViewportSize or Vector2.new(1200, 700)
        frame.Position = UDim2.fromOffset(8, 8)
        frame.Size = UDim2.fromOffset(math.max(250, vp.X - 16), math.max(200, vp.Y - 52))
    end
    clampFramePos()
end
maxBtn.Activated:Connect(toggleMaximize)

workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(clampFramePos)

-- ============ UI HELPERS ============
local layoutOrder = 0
local function nextOrder()
    layoutOrder += 1
    return layoutOrder
end

local function makeSectionLabel(parent, text)
    local l = Instance.new("TextLabel")
    l.Size = UDim2.new(1, 0, 0, 14)
    l.BackgroundTransparency = 1
    l.Text = text
    l.TextColor3 = THEME.subtext
    l.Font = Enum.Font.GothamBold
    l.TextSize = 10
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.LayoutOrder = nextOrder()
    l.Parent = parent
    return l
end

local function makeToggle(parent, labelText, accentColor)
    local row = Instance.new("TextButton")
    row.Size = UDim2.new(1, 0, 0, 32)
    row.BackgroundColor3 = THEME.row
    row.Text = ""
    row.AutoButtonColor = false
    row.BorderSizePixel = 0
    row.LayoutOrder = nextOrder()
    row.Parent = parent
    corner(row, 10)

    local name = Instance.new("TextLabel")
    name.Size = UDim2.new(1, -60, 1, 0)
    name.Position = UDim2.fromOffset(10, 0)
    name.BackgroundTransparency = 1
    name.Text = labelText
    name.TextColor3 = THEME.text
    name.Font = Enum.Font.GothamMedium
    name.TextSize = 12
    name.TextXAlignment = Enum.TextXAlignment.Left
    name.Parent = row

    local track = Instance.new("Frame")
    track.AnchorPoint = Vector2.new(1, 0.5)
    track.Position = UDim2.new(1, -10, 0.5, 0)
    track.Size = UDim2.fromOffset(34, 18)
    track.BackgroundColor3 = THEME.switchOff
    track.BorderSizePixel = 0
    track.Parent = row
    corner(track, 9)

    local knob = Instance.new("Frame")
    knob.AnchorPoint = Vector2.new(0, 0.5)
    knob.Position = UDim2.new(0, 3, 0.5, 0)
    knob.Size = UDim2.fromOffset(12, 12)
    knob.BackgroundColor3 = Color3.fromRGB(235, 228, 250)
    knob.BorderSizePixel = 0
    knob.Parent = track
    corner(knob, 6)

    row.MouseEnter:Connect(function()
        TweenService:Create(row, TweenInfo.new(0.12), { BackgroundColor3 = THEME.rowHover }):Play()
    end)
    row.MouseLeave:Connect(function()
        TweenService:Create(row, TweenInfo.new(0.12), { BackgroundColor3 = THEME.row }):Play()
    end)

    local api = { row = row, name = name }
    function api.set(on)
        track.BackgroundColor3 = on and THEME.on or THEME.switchOff
        name.TextColor3 = on and accentColor or THEME.text
        TweenService:Create(knob, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            Position = UDim2.new(0, on and 19 or 3, 0.5, 0)
        }):Play()
    end
    function api.clicked(fn)
        row.Activated:Connect(fn)
    end
    return api
end

local function makeInputRow(parent, labelText, initial)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 32)
    row.BackgroundColor3 = THEME.row
    row.BorderSizePixel = 0
    row.LayoutOrder = nextOrder()
    row.Parent = parent
    corner(row, 10)

    local name = Instance.new("TextLabel")
    name.Size = UDim2.new(1, -110, 1, 0)
    name.Position = UDim2.fromOffset(10, 0)
    name.BackgroundTransparency = 1
    name.Text = labelText
    name.TextColor3 = THEME.text
    name.Font = Enum.Font.GothamMedium
    name.TextSize = 12
    name.TextXAlignment = Enum.TextXAlignment.Left
    name.Parent = row

    local box = Instance.new("TextBox")
    box.AnchorPoint = Vector2.new(1, 0.5)
    box.Position = UDim2.new(1, -10, 0.5, 0)
    box.Size = UDim2.fromOffset(84, 22)
    box.BackgroundColor3 = THEME.inputBg
    box.Text = tostring(initial)
    box.PlaceholderText = labelText
    box.TextColor3 = Color3.new(1, 1, 1)
    box.PlaceholderColor3 = THEME.subtext
    box.Font = Enum.Font.Gotham
    box.TextSize = 12
    box.ClearTextOnFocus = false
    box.Parent = row
    corner(box, 7)

    local applyCb = nil
    box.FocusLost:Connect(function()
        if applyCb then applyCb(box.Text, box) end
    end)

    local api = { box = box }
    function api.OnApply(fn)
        applyCb = fn
    end
    return api
end

local function makeButtonRow(parent, labelText, accentColor)
    local row = Instance.new("TextButton")
    row.Size = UDim2.new(1, 0, 0, 32)
    row.BackgroundColor3 = THEME.row
    row.Text = ""
    row.AutoButtonColor = false
    row.BorderSizePixel = 0
    row.LayoutOrder = nextOrder()
    row.Parent = parent
    corner(row, 10)

    local name = Instance.new("TextLabel")
    name.Size = UDim2.new(1, -90, 1, 0)
    name.Position = UDim2.fromOffset(10, 0)
    name.BackgroundTransparency = 1
    name.Text = labelText
    name.TextColor3 = THEME.text
    name.Font = Enum.Font.GothamMedium
    name.TextSize = 12
    name.TextXAlignment = Enum.TextXAlignment.Left
    name.Parent = row

    local val = Instance.new("TextLabel")
    val.AnchorPoint = Vector2.new(1, 0.5)
    val.Position = UDim2.new(1, -10, 0.5, 0)
    val.Size = UDim2.fromOffset(70, 18)
    val.BackgroundColor3 = THEME.inputBg
    val.BackgroundTransparency = 0.2
    val.Text = ""
    val.TextColor3 = accentColor or THEME.protect
    val.Font = Enum.Font.GothamBold
    val.TextSize = 11
    val.Parent = row
    corner(val, 6)

    local api = { row = row, val = val }
    function api.set(text)
        val.Text = tostring(text)
    end
    function api.clicked(fn)
        row.Activated:Connect(fn)
    end
    return api
end

-- ============ ROWS ============
makeSectionLabel(content, "ОСНОВНОЕ")
local flyApi = makeToggle(content, "Fly", THEME.accent.Fly)
local flingApi = makeToggle(content, "Fling", THEME.accent.Fling)
local noclipApi = makeToggle(content, "Noclip", THEME.accent.Noclip)
local hackApi = makeToggle(content, "Speed", THEME.accent.Speed)
local tfApi = makeToggle(content, "TFling", THEME.accent.TFling)
local infApi = makeToggle(content, "Infinite Jump", THEME.accent.InfJump)
local speedRow = makeInputRow(content, "Fly speed", flySpeed)
local wsRow = makeInputRow(content, "WS множитель", SPEED_MULT)

makeSectionLabel(content, "AIMBOT (HEAD)")
local aimApi = makeToggle(content, "Aimbot", THEME.accent.Aim)
local aimSmoothRow = makeInputRow(content, "Smooth", AIM.Smooth)
local aimFovRow = makeInputRow(content, "FOV", AIM.FOV)
local aimDistRow = makeInputRow(content, "Max dist", AIM.MaxDist)
local aimModeBtn = makeButtonRow(content, "Target mode", THEME.accent.Aim)
local aimCircleBtn = makeButtonRow(content, "FOV circle", THEME.accent.Aim)

makeSectionLabel(content, "TRIGGER BOT")
local trigApi = makeToggle(content, "Trigger", THEME.accent.Trig)
local trigFovRow = makeInputRow(content, "Trig FOV", TRIG.FOV)
local trigDelayRow = makeInputRow(content, "Trig delay ms", TRIG.Delay)
local trigDistRow = makeInputRow(content, "Trig max dist", TRIG.MaxDist)
local trigHoldBtn = makeButtonRow(content, "Trigger hold", THEME.accent.Trig)

makeSectionLabel(content, "STRETCH RES")
local stretchApi = makeToggle(content, "Stretch", THEME.accent.Str)
local stretchRatioBtn = makeButtonRow(content, "Aspect", THEME.accent.Str)

makeSectionLabel(content, "СЛЕЖКА")
local antiApi = makeToggle(content, "Anti", THEME.accent.Anti)
local revApi = makeToggle(content, "Revenge", THEME.accent.Rev)
local espApi = makeToggle(content, "ESP", THEME.accent.Esp)
local trcApi = makeToggle(content, "Tracers", THEME.accent.Esp)
local attApi = makeToggle(content, "Counter", THEME.accent.Esp)

-- ============ GAME HELPERS ============
local attachment, linearVel, alignOri

local function getRoot(char)
    if not char then char = player.Character end
    if not char then return nil, nil end
    return char:FindFirstChild("HumanoidRootPart"), char:FindFirstChildOfClass("Humanoid")
end

local function cleanupPhysics()
    if linearVel then linearVel:Destroy() linearVel = nil end
    if alignOri then alignOri:Destroy() alignOri = nil end
    if attachment then attachment:Destroy() attachment = nil end
end

local function isAlive(char)
    if not char then return false end
    local hum = char:FindFirstChildOfClass("Humanoid")
    return hum and hum.Health > 0
end

local flyVertUp, flyVertDown = false, false

local function bindFlyControls()
    ContextActionService:BindAction("HubFlyUp", function(_, state)
        flyVertUp = (state == Enum.UserInputState.Begin)
        return Enum.ContextActionResult.Pass
    end, true, Enum.KeyCode.Space, Enum.KeyCode.ButtonA, Enum.KeyCode.DPadUp)
    ContextActionService:BindAction("HubFlyDown", function(_, state)
        flyVertDown = (state == Enum.UserInputState.Begin)
        return Enum.ContextActionResult.Pass
    end, true, Enum.KeyCode.LeftControl, Enum.KeyCode.ButtonB, Enum.KeyCode.DPadDown)
end

local function unbindFlyControls()
    pcall(function() ContextActionService:UnbindAction("HubFlyUp") end)
    pcall(function() ContextActionService:UnbindAction("HubFlyDown") end)
    flyVertUp, flyVertDown = false, false
end

RunService.RenderStepped:Connect(function()
    local root, humanoid = getRoot()
    if not (root and humanoid and isAlive(player.Character)) then return end
    if not flying or not linearVel then return end

    local cam = workspace.CurrentCamera
    if not cam then return end

    local moveDir = Vector3.zero
    if UserInputService:IsKeyDown(Enum.KeyCode.W) then moveDir += cam.CFrame.LookVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.S) then moveDir -= cam.CFrame.LookVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.D) then moveDir += cam.CFrame.RightVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.A) then moveDir -= cam.CFrame.RightVector end

    if moveDir.Magnitude < 0.01 then
        local md = humanoid.MoveDirection
        if md.Magnitude > 0.01 then moveDir = md end
    end

    if UserInputService:IsKeyDown(Enum.KeyCode.Space) then moveDir += Vector3.yAxis end
    if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then moveDir -= Vector3.yAxis end
    if flyVertUp then moveDir += Vector3.yAxis end
    if flyVertDown then moveDir -= Vector3.yAxis end

    if moveDir.Magnitude > 0 then moveDir = moveDir.Unit end
    linearVel.VectorVelocity = moveDir * flySpeed

    if alignOri and not flingOn then
        alignOri.CFrame = CFrame.lookAt(root.Position, root.Position + cam.CFrame.LookVector)
    end
end)

-- ============ TOGGLES ============
local function setFlying(state)
    local root, humanoid = getRoot()
    if not root or not humanoid then
        flying = false
        flyApi.set(false)
        return
    end
    flying = state
    flyApi.set(state)

    if flying then
        cleanupPhysics()
        humanoid.PlatformStand = true
        attachment = Instance.new("Attachment")
        attachment.Parent = root
        linearVel = Instance.new("LinearVelocity")
        linearVel.Attachment0 = attachment
        linearVel.MaxForce = math.huge
        linearVel.VectorVelocity = Vector3.zero
        linearVel.Parent = root
        alignOri = Instance.new("AlignOrientation")
        alignOri.Attachment0 = attachment
        alignOri.Mode = Enum.OrientationAlignmentMode.OneAttachment
        alignOri.RigidityEnabled = true
        alignOri.MaxTorque = math.huge
        alignOri.Parent = root
        bindFlyControls()
        setStatus("Fly ON • speed " .. flySpeed)
    else
        cleanupPhysics()
        unbindFlyControls()
        humanoid.PlatformStand = flingOn
        if not flingOn then root.AssemblyAngularVelocity = Vector3.zero end
        setStatus("Fly OFF")
    end
    saveCfg()
end

local function setFling(state)
    local root, humanoid = getRoot()
    if not root or not humanoid then
        flingOn = false
        flingApi.set(false)
        return
    end
    flingOn = state
    humanoid.AutoRotate = not state
    flingApi.set(state)

    if state then
        humanoid.PlatformStand = true
        if flingTouchConn then flingTouchConn:Disconnect() end
        flingTouchConn = root.Touched:Connect(function(hit)
            if not flingOn then return end
            if hit.Anchored then return end
            local char = player.Character
            if char and hit:IsDescendantOf(char) then return end
            local away = hit.Position - root.Position
            away = Vector3.new(away.X, 0, away.Z)
            if away.Magnitude < 0.1 then
                local look = root.CFrame.LookVector
                away = Vector3.new(look.X, 0, look.Z)
                if away.Magnitude < 0.1 then away = Vector3.new(0, 0, 1) end
            end
            local dir = (away.Unit + Vector3.yAxis * 1.5).Unit
            pcall(function() hit.AssemblyLinearVelocity = dir * TOUCH_BOOST end)
        end)
        setStatus("Fling ON")
    else
        humanoid.PlatformStand = flying
        root.AssemblyAngularVelocity = Vector3.zero
        if flingTouchConn then
            flingTouchConn:Disconnect()
            flingTouchConn = nil
        end
        setStatus("Fling OFF")
    end
    saveCfg()
end

local function setNoclip(state)
    local char = player.Character
    noclipOn = state and char ~= nil
    noclipApi.set(noclipOn)
    if not noclipOn and char then
        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") then part.CanCollide = true end
        end
    end
    setStatus(noclipOn and "Noclip ON" or "Noclip OFF")
    saveCfg()
end

RunService.Stepped:Connect(function()
    if not noclipOn then return end
    local char = player.Character
    if not char then return end
    for _, part in ipairs(char:GetDescendants()) do
        if part:IsA("BasePart") and part.CanCollide then part.CanCollide = false end
    end
end)

local speedBaseWS, speedBaseJP = nil, nil

local function setSpeedHack(state)
    local _, humanoid = getRoot()
    if not humanoid then
        speedHackOn = false
        hackApi.set(false)
        return
    end
    speedHackOn = state
    hackApi.set(state)
    speedBaseWS, speedBaseJP = nil, nil
    if speedHackOn then
        humanoid.UseJumpPower = true
        setStatus("Speed ON • x" .. SPEED_MULT)
    else
        humanoid.WalkSpeed = DEFAULT_WALKSPEED
        humanoid.JumpPower = DEFAULT_JUMPPOWER
        setStatus("Speed OFF")
    end
    saveCfg()
end

RunService.Stepped:Connect(function()
    if not speedHackOn then speedBaseWS, speedBaseJP = nil, nil return end
    local _, humanoid = getRoot()
    if not humanoid then return end

    local ws = humanoid.WalkSpeed
    if speedBaseWS == nil or math.abs(ws - speedBaseWS * SPEED_MULT) > 0.01 then speedBaseWS = ws end
    humanoid.WalkSpeed = speedBaseWS * SPEED_MULT

    local jp = humanoid.JumpPower
    if speedBaseJP == nil or math.abs(jp - speedBaseJP * JUMP_MULT) > 0.01 then speedBaseJP = jp end
    humanoid.JumpPower = speedBaseJP * JUMP_MULT
end)

UserInputService.JumpRequest:Connect(function()
    if not infJumpOn then return end
    local _, humanoid = getRoot()
    if humanoid and isAlive(player.Character) then
        humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
    end
end)

local function setInfJump(state)
    infJumpOn = state
    infApi.set(state)
    setStatus(state and "InfJump ON" or "InfJump OFF")
    saveCfg()
end

-- ============ TARGET FLING ============
local function getNearestPlayer(maxDist)
    local myHRP = getRoot()
    if not myHRP then return nil end
    local best, bestDist = nil, maxDist or 500
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= player and p.Character then
            local hrp = p.Character:FindFirstChild("HumanoidRootPart")
            if hrp then
                local d = (hrp.Position - myHRP.Position).Magnitude
                if d < bestDist then bestDist = d best = p end
            end
        end
    end
    return best
end

local function getAimedPlayer()
    local cam = workspace.CurrentCamera
    if not cam then return nil end
    local origin = cam.CFrame.Position
    local dir = cam.CFrame.LookVector
    local best, bestDot = nil, 0.96
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= player and p.Character then
            local hrp = p.Character:FindFirstChild("HumanoidRootPart")
            if hrp then
                local to = hrp.Position - origin
                if to.Magnitude > 1 then
                    local dot = dir:Dot(to.Unit)
                    if dot > bestDot then bestDot = dot best = p end
                end
            end
        end
    end
    return best
end

local function doTargetFling(targetPlayer)
    if not targetPlayer then
        setStatus("TFling: никого не нашёл")
        return
    end
    if targetFlingOn then return end

    local myHRP = getRoot()
    local tChar = targetPlayer.Character
    local tHRP = tChar and tChar:FindFirstChild("HumanoidRootPart")
    if not (myHRP and tHRP) then return end

    local returnPos = myHRP.CFrame
    targetFlingPlayer = targetPlayer
    targetFlingOn = true
    tfApi.set(true)

    local savedAnti = Anti.AntiFling
    Anti.AntiFling = false
    setStatus("FLING -> " .. targetPlayer.Name .. " • 3 сек")

    task.spawn(function()
        local endTime = tick() + 3
        while tick() < endTime and targetFlingOn do
            local myR = getRoot()
            local tC = targetPlayer.Character
            local tR = tC and tC:FindFirstChild("HumanoidRootPart")
            if not (myR and tR) then break end

            local offset = Vector3.new(math.random(-2, 2), 1, math.random(-2, 2))
            myR.CFrame = tR.CFrame * CFrame.new(offset)
            myR.AssemblyAngularVelocity = Vector3.new(FLING_SPIN, 0, 0)
            myR.AssemblyLinearVelocity = Vector3.zero

            local away = tR.Position - myR.Position
            away = Vector3.new(away.X, 0, away.Z)
            if away.Magnitude < 0.1 then away = Vector3.new(0, 0, 1) end
            local dir = (away.Unit + Vector3.yAxis * 1.5).Unit
            pcall(function() tR.AssemblyLinearVelocity = dir * TOUCH_BOOST end)
            pcall(function() tR.AssemblyAngularVelocity = Vector3.new(1000, 2000, 1000) end)

            RunService.Heartbeat:Wait()
        end

        local myR = getRoot()
        if myR then
            pcall(function()
                myR.CFrame = returnPos
                myR.AssemblyLinearVelocity = Vector3.zero
                myR.AssemblyAngularVelocity = Vector3.zero
            end)
        end

        Anti.AntiFling = savedAnti
        targetFlingOn = false
        targetFlingPlayer = nil
        tfApi.set(false)
        setStatus("Target fling done")
    end)
end

-- ============ FEATURE SWITCHER ============
local featureState = { Fly = false, Fling = false, Noclip = false, Speed = false, InfJump = false, TFling = false }
local featureSetter = {}

local function toggleFeature(name)
    local setter = featureSetter[name]
    if setter then setter(not featureState[name]) end
end

featureSetter.Fly = function(s) setFlying(s) featureState.Fly = s end
featureSetter.Fling = function(s) setFling(s) featureState.Fling = s end
featureSetter.Noclip = function(s) setNoclip(s) featureState.Noclip = s end
featureSetter.Speed = function(s) setSpeedHack(s) featureState.Speed = s end
featureSetter.InfJump = function(s) setInfJump(s) featureState.InfJump = s end

flyApi.clicked(function() toggleFeature("Fly") end)
flingApi.clicked(function() toggleFeature("Fling") end)
noclipApi.clicked(function() toggleFeature("Noclip") end)
hackApi.clicked(function() toggleFeature("Speed") end)
infApi.clicked(function() toggleFeature("InfJump") end)
tfApi.clicked(function() doTargetFling(getAimedPlayer() or getNearestPlayer()) end)

-- ============ INPUT ROWS ============
speedRow.OnApply(function(text, box)
    local v = tonumber(text)
    if v and v > 0 then flySpeed = math.clamp(math.floor(v), 1, 500) end
    box.Text = tostring(flySpeed)
    setStatus("Fly speed = " .. flySpeed)
    saveCfg()
end)

wsRow.OnApply(function(text, box)
    local v = tonumber(text)
    if v and v >= 1 then
        SPEED_MULT = math.clamp(v, 1, 100)
        if speedHackOn then
            local _, h = getRoot()
            if h then
                if speedBaseWS then h.WalkSpeed = speedBaseWS * SPEED_MULT end
                if speedBaseJP then h.JumpPower = speedBaseJP * JUMP_MULT end
            end
        end
    end
    box.Text = tostring(SPEED_MULT)
    setStatus("Speed x" .. SPEED_MULT)
    saveCfg()
end)

-- ============ STRETCH RES (3:4 default) ============
local stretchOverlayTop, stretchOverlayBottom
local stretchGui = Instance.new("ScreenGui")
stretchGui.Name = "AgonyStretch"
stretchGui.ResetOnSpawn = false
stretchGui.DisplayOrder = 99
stretchGui.IgnoreGuiInset = true
stretchGui.Parent = player:WaitForChild("PlayerGui")

local topBar = Instance.new("Frame")
topBar.BackgroundColor3 = Color3.new(0, 0, 0)
topBar.BorderSizePixel = 0
topBar.Size = UDim2.new(1, 0, 0, 0)
topBar.Position = UDim2.new(0, 0, 0, 0)
topBar.ZIndex = 100
topBar.Visible = false
topBar.Parent = stretchGui

local bottomBar = Instance.new("Frame")
bottomBar.BackgroundColor3 = Color3.new(0, 0, 0)
bottomBar.BorderSizePixel = 0
bottomBar.Size = UDim2.new(1, 0, 0, 0)
bottomBar.Position = UDim2.new(0, 0, 1, 0)
bottomBar.AnchorPoint = Vector2.new(0, 1)
bottomBar.ZIndex = 100
bottomBar.Visible = false
bottomBar.Parent = stretchGui

local function parseRatio(str)
    local w, h = string.match(str, "^(%d+):(%d+)$")
    w = tonumber(w) h = tonumber(h)
    if not w or not h or h == 0 then return 4, 3 end
    return w, h
end

local function applyStretch()
    local cam = workspace.CurrentCamera
    if not cam then return end
    local vp = cam.ViewportSize
    if not STRETCH.Enabled then
        topBar.Visible = false
        bottomBar.Visible = false
        cam.FieldOfView = 70
        return
    end
    local rw, rh = parseRatio(STRETCH.Ratio)
    -- желаемое соотношение: rw / rh
    -- экран: vp.X / vp.Y
    local targetAspect = rw / rh
    local currentAspect = vp.X / vp.Y
    if currentAspect > targetAspect then
        -- экран шире, чем нужно: добавляем чёрные полосы по бокам? 
        -- Для 3:4 (уже) — полосы сверху/снизу не нужны, наоборот: 
        -- "растяг" в шутерах = вертикальный FOV больше, картинка вытянута.
        -- Реализуем через уменьшение FOV по вертикали/горизонтали:
        -- Проще: меняем FieldOfView так, чтобы вертикальный FOV увеличился.
        cam.FieldOfView = 70
        topBar.Visible = false
        bottomBar.Visible = false
    else
        cam.FieldOfView = 70
        topBar.Visible = false
        bottomBar.Visible = false
    end
    -- Дополнительно: растягиваем через UIScale? Нет, растяг в Roblox —
    -- это в основном изменение FOV и соотношения сторон окна.
    -- Поэтому:
    -- 1) Меняем FOV: для 3:4 делаем FOV по вертикали больше.
    local verticalFov = 70
    if targetAspect < 1 then
        -- 3:4 = 0.75, вертикальный FOV больше
        verticalFov = 70 / targetAspect
    end
    cam.FieldOfView = math.clamp(verticalFov, 30, 120)
end

local function setStretch(state)
    STRETCH.Enabled = state
    stretchApi.set(state)
    applyStretch()
    setStatus(state and ("Stretch ON (" .. STRETCH.Ratio .. ")") or "Stretch OFF")
    saveCfg()
end

stretchApi.clicked(function()
    setStretch(not STRETCH.Enabled)
end)

stretchRatioBtn.set(STRETCH.Ratio)
stretchRatioBtn.clicked(function()
    local list = { "3:4", "4:3", "16:9", "16:10", "21:9", "1:1" }
    local idx = table.find(list, STRETCH.Ratio)
    if idx and list[idx + 1] then
        STRETCH.Ratio = list[idx + 1]
    else
        STRETCH.Ratio = list[1]
    end
    stretchRatioBtn.set(STRETCH.Ratio)
    applyStretch()
    setStatus("Aspect: " .. STRETCH.Ratio)
    saveCfg()
end)

workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(applyStretch)

-- ============ AIMBOT (ALWAYS-ON, HEAD, CAMERA, CENTER FIX) ============
local aimCircleGui = Instance.new("Frame")
aimCircleGui.Name = "AimFovCircle"
aimCircleGui.AnchorPoint = Vector2.new(0.5, 0.5)
aimCircleGui.Position = UDim2.fromScale(0.5, 0.5)
aimCircleGui.Size = UDim2.fromOffset(AIM.FOV * 2, AIM.FOV * 2)
aimCircleGui.BackgroundTransparency = 1
aimCircleGui.Visible = false
aimCircleGui.ZIndex = 10
aimCircleGui.Parent = screenGui
local aimCircleCorner = Instance.new("UICorner")
aimCircleCorner.CornerRadius = UDim.new(1, 0)
aimCircleCorner.Parent = aimCircleGui
local aimCircleStroke = Instance.new("UIStroke")
aimCircleStroke.Color = THEME.accent.Aim
aimCircleStroke.Thickness = 1.5
aimCircleStroke.Transparency = 0.4
aimCircleStroke.Parent = aimCircleGui

local centerDot = Instance.new("Frame")
centerDot.Name = "CenterDot"
centerDot.AnchorPoint = Vector2.new(0.5, 0.5)
centerDot.Position = UDim2.fromScale(0.5, 0.5)
centerDot.Size = UDim2.fromOffset(4, 4)
centerDot.BackgroundColor3 = THEME.accent.Aim
centerDot.BorderSizePixel = 0
centerDot.ZIndex = 11
centerDot.Parent = screenGui
local centerDotCorner = Instance.new("UICorner")
centerDotCorner.CornerRadius = UDim.new(1, 0)
centerDotCorner.Parent = centerDot

local trigCircleGui = Instance.new("Frame")
trigCircleGui.Name = "TrigFovCircle"
trigCircleGui.AnchorPoint = Vector2.new(0.5, 0.5)
trigCircleGui.Position = UDim2.fromScale(0.5, 0.5)
trigCircleGui.Size = UDim2.fromOffset(TRIG.FOV * 2, TRIG.FOV * 2)
trigCircleGui.BackgroundTransparency = 1
trigCircleGui.Visible = false
trigCircleGui.ZIndex = 10
trigCircleGui.Parent = screenGui
local trigCircleCorner = Instance.new("UICorner")
trigCircleCorner.CornerRadius = UDim.new(1, 0)
trigCircleCorner.Parent = trigCircleGui
local trigCircleStroke = Instance.new("UIStroke")
trigCircleStroke.Color = THEME.accent.Trig
trigCircleStroke.Thickness = 1
trigCircleStroke.Transparency = 0.5
trigCircleStroke.Parent = trigCircleGui

local function getScreenCenter()
    local cam = workspace.CurrentCamera
    if not cam then return Vector2.new(0, 0) end
    local vp = cam.ViewportSize
    return Vector2.new(vp.X / 2, vp.Y / 2)
end

local function updateCircles()
    aimCircleGui.Visible = AIM.Enabled and AIM.Circle
    aimCircleGui.Size = UDim2.fromOffset(AIM.FOV * 2, AIM.FOV * 2)
    trigCircleGui.Visible = TRIG.Enabled
    trigCircleGui.Size = UDim2.fromOffset(TRIG.FOV * 2, TRIG.FOV * 2)
    local c = getScreenCenter()
    aimCircleGui.Position = UDim2.fromOffset(c.X, c.Y)
    trigCircleGui.Position = UDim2.fromOffset(c.X, c.Y)
    centerDot.Visible = AIM.Enabled
end

local function getTargetInFOV(fov, maxDist)
    local cam = workspace.CurrentCamera
    if not cam then return nil end
    local center = getScreenCenter()
    local myRoot = getRoot()
    local myPos = myRoot and myRoot.Position or cam.CFrame.Position
    local best, bestScore = nil, math.huge

    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= player and p.Character then
            local hum = p.Character:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health > 0 then
                local head = p.Character:FindFirstChild("Head")
                if head then
                    local dist = (head.Position - myPos).Magnitude
                    if dist <= maxDist then
                        local sp, onScreen = cam:WorldToScreenPoint(head.Position)
                        if onScreen then
                            local screenPos = Vector2.new(sp.X, sp.Y)
                            local dCenter = (screenPos - center).Magnitude
                            if dCenter <= fov then
                                local score
                                if AIM.Mode == "Nearest" then
                                    score = dist
                                elseif AIM.Mode == "Aim" then
                                    score = dCenter
                                elseif AIM.Mode == "LowHP" then
                                    score = hum.Health
                                else
                                    score = dCenter
                                end
                                if score < bestScore then
                                    bestScore = score
                                    best = p
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    return best
end

local savedCamType = Enum.CameraType.Custom
local camLocked = false

local function lockCamera()
    local cam = workspace.CurrentCamera
    if not cam then return end
    if not camLocked then
        savedCamType = cam.CameraType
        camLocked = true
    end
    cam.CameraType = Enum.CameraType.Scriptable
end

local function unlockCamera()
    local cam = workspace.CurrentCamera
    if not cam then return end
    if camLocked then
        cam.CameraType = savedCamType
        camLocked = false
    end
end

local function aimAtHead(target, dt)
    local cam = workspace.CurrentCamera
    if not cam or not target or not target.Character then return end
    local head = target.Character:FindFirstChild("Head")
    if not head then return end

    local camPos = cam.CFrame.Position
    local goalCF = CFrame.lookAt(camPos, head.Position)

    local smooth = math.clamp(AIM.Smooth, 1, 50)
    local alpha = 1 - math.exp(-10 / smooth * math.max(dt, 0.001) * 60)
    alpha = math.clamp(alpha, 0.01, 1)

    cam.CFrame = cam.CFrame:Lerp(goalCF, alpha)
end

-- ============ TRIGGER BOT ============
local function fireMouseDown()
    if VirtualInputManager then
        pcall(function()
            VirtualInputManager:SendMouseButtonEvent(0, 0, 0, true, game, 0)
        end)
    end
end

local function fireMouseUp()
    if VirtualInputManager then
        pcall(function()
            VirtualInputManager:SendMouseButtonEvent(0, 0, 0, false, game, 0)
        end)
    end
end

local function triggerTick(dt)
    if not TRIG.Enabled then
        if TRIG.Holding then
            fireMouseUp()
            TRIG.Holding = false
        end
        return
    end
    local target = getTargetInFOV(TRIG.FOV, TRIG.MaxDist)
    if not target then
        if TRIG.Holding then
            fireMouseUp()
            TRIG.Holding = false
        end
        return
    end
    local now = tick() * 1000
    if now - TRIG.LastFire < TRIG.Delay then return end
    TRIG.LastFire = now

    if TRIG.Hold then
        if not TRIG.Holding then
            fireMouseDown()
            TRIG.Holding = true
        end
    else
        fireMouseDown()
        task.delay(0.03, fireMouseUp)
    end
end

-- Рендер-луп (always-on aim)
RunService.RenderStepped:Connect(function(dt)
    if not AIM.Enabled then
        AIM.Target = nil
        unlockCamera()
        updateCircles()
    else
        updateCircles()
        local target = getTargetInFOV(AIM.FOV, AIM.MaxDist)
        AIM.Target = target
        if target then
            lockCamera()
            aimAtHead(target, dt)
        else
            unlockCamera()
        end
    end
    triggerTick(dt)
end)

aimApi.clicked(function()
    AIM.Enabled = not AIM.Enabled
    aimApi.set(AIM.Enabled)
    setStatus(AIM.Enabled and "Aimbot ON (HEAD)" or "Aimbot OFF")
    if not AIM.Enabled then unlockCamera() end
    updateCircles()
    saveCfg()
end)

aimSmoothRow.OnApply(function(text, box)
    local v = tonumber(text)
    if v then AIM.Smooth = math.clamp(math.floor(v), 1, 50) end
    box.Text = tostring(AIM.Smooth)
    saveCfg()
end)

aimFovRow.OnApply(function(text, box)
    local v = tonumber(text)
    if v then AIM.FOV = math.clamp(math.floor(v), 20, 1000) end
    box.Text = tostring(AIM.FOV)
    updateCircles()
    saveCfg()
end)

aimDistRow.OnApply(function(text, box)
    local v = tonumber(text)
    if v then AIM.MaxDist = math.clamp(math.floor(v), 10, 10000) end
    box.Text = tostring(AIM.MaxDist)
    saveCfg()
end)

aimModeBtn.set(AIM.Mode)
aimModeBtn.clicked(function()
    if AIM.Mode == "Nearest" then AIM.Mode = "Aim"
    elseif AIM.Mode == "Aim" then AIM.Mode = "LowHP"
    else AIM.Mode = "Nearest" end
    aimModeBtn.set(AIM.Mode)
    setStatus("Aim mode: " .. AIM.Mode)
    saveCfg()
end)

aimCircleBtn.set(AIM.Circle and "ON" or "OFF")
aimCircleBtn.clicked(function()
    AIM.Circle = not AIM.Circle
    aimCircleBtn.set(AIM.Circle and "ON" or "OFF")
    updateCircles()
    saveCfg()
end)

-- Trigger UI
trigApi.clicked(function()
    TRIG.Enabled = not TRIG.Enabled
    trigApi.set(TRIG.Enabled)
    setStatus(TRIG.Enabled and "Trigger ON" or "Trigger OFF")
    updateCircles()
    saveCfg()
end)

trigFovRow.OnApply(function(text, box)
    local v = tonumber(text)
    if v then TRIG.FOV = math.clamp(math.floor(v), 5, 500) end
    box.Text = tostring(TRIG.FOV)
    updateCircles()
    saveCfg()
end)

trigDelayRow.OnApply(function(text, box)
    local v = tonumber(text)
    if v then TRIG.Delay = math.clamp(math.floor(v), 0, 1000) end
    box.Text = tostring(TRIG.Delay)
    saveCfg()
end)

trigDistRow.OnApply(function(text, box)
    local v = tonumber(text)
    if v then TRIG.MaxDist = math.clamp(math.floor(v), 10, 10000) end
    box.Text = tostring(TRIG.MaxDist)
    saveCfg()
end)

trigHoldBtn.set(TRIG.Hold and "ON" or "OFF")
trigHoldBtn.clicked(function()
    TRIG.Hold = not TRIG.Hold
    trigHoldBtn.set(TRIG.Hold and "ON" or "OFF")
    if not TRIG.Hold and TRIG.Holding then
        fireMouseUp()
        TRIG.Holding = false
    end
    saveCfg()
end)

-- ============ ESP / TRACERS / ANTI-FLING ============
local function createHighlight(plr)
    if Anti.Highlights[plr] then return end
    local char = plr.Character
    if not char then return end
    local hl = Instance.new("Highlight")
    hl.FillColor = Color3.fromRGB(255, 60, 160)
    hl.FillTransparency = 0.65
    hl.OutlineColor = Color3.fromRGB(255, 120, 200)
    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    hl.Adornee = char
    hl.Parent = screenGui
    Anti.Highlights[plr] = hl
end

local function removeHighlight(plr)
    if Anti.Highlights[plr] then
        Anti.Highlights[plr]:Destroy()
        Anti.Highlights[plr] = nil
    end
end

local function updateHighlights()
    if not Anti.ESP then
        for p, _ in pairs(Anti.Highlights) do removeHighlight(p) end
        return
    end
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= player and p.Character then
            createHighlight(p)
            if Anti.Highlights[p] then Anti.Highlights[p].Adornee = p.Character end
        else
            removeHighlight(p)
        end
    end
    for p, _ in pairs(Anti.Highlights) do
        if not p.Parent or not p.Character then removeHighlight(p) end
    end
end

local tracerContainer = Instance.new("Frame")
tracerContainer.Size = UDim2.new(1, 0, 1, 0)
tracerContainer.BackgroundTransparency = 1
tracerContainer.Parent = screenGui

local function createTracer(plr)
    if Anti.TracerFrames[plr] then return Anti.TracerFrames[plr] end
    local line = Instance.new("Frame")
    line.BackgroundColor3 = Color3.fromRGB(200, 100, 255)
    line.BorderSizePixel = 0
    line.AnchorPoint = Vector2.new(0.5, 0.5)
    line.BackgroundTransparency = 0.15
    line.Parent = tracerContainer
    Anti.TracerFrames[plr] = line
    return line
end

local function removeTracer(plr)
    if Anti.TracerFrames[plr] then
        Anti.TracerFrames[plr]:Destroy()
        Anti.TracerFrames[plr] = nil
    end
end

local tracerTargets = {}

local function updateTracers(dt)
    if not Anti.Tracers then
        for p, _ in pairs(Anti.TracerFrames) do removeTracer(p) end
        tracerTargets = {}
        return
    end
    local cam = workspace.CurrentCamera
    if not cam then return end
    local vb = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y)

    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= player and p.Character and Anti.FlingerMark[p] then
            local head = p.Character:FindFirstChild("Head")
            if head then
                local pos, onScreen = cam:WorldToScreenPoint(head.Position)
                local line = createTracer(p)
                if onScreen then
                    local targetFrom = vb
                    local targetTo = Vector2.new(pos.X, pos.Y)
                    if not tracerTargets[p] then
                        tracerTargets[p] = { from = targetFrom, to = targetTo }
                    else
                        local lf = 1 - math.exp(-15 * dt)
                        local t = tracerTargets[p]
                        t.from = t.from:Lerp(targetFrom, lf)
                        t.to = t.to:Lerp(targetTo, lf)
                    end
                    local t = tracerTargets[p]
                    local mid = (t.from + t.to) / 2
                    local diff = t.to - t.from
                    local len = diff.Magnitude
                    local ang = math.deg(math.atan2(diff.Y, diff.X))
                    line.Size = UDim2.new(0, len, 0, 2)
                    line.Position = UDim2.new(0, mid.X, 0, mid.Y)
                    line.Rotation = ang
                    line.Visible = true
                else
                    line.Visible = false
                end
            end
        else
            removeTracer(p)
            tracerTargets[p] = nil
        end
    end
    for p, _ in pairs(Anti.TracerFrames) do
        if not p.Parent or not p.Character then
            removeTracer(p)
            tracerTargets[p] = nil
        end
    end
end

-- ============ ANTI-FLING LOGIC ============
local function updateHistory(plr)
    if plr == player then return end
    local char = plr.Character
    if not char then return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    if not Anti.VelHistory[plr] then Anti.VelHistory[plr] = {} end
    table.insert(Anti.VelHistory[plr], { velocity = hrp.AssemblyLinearVelocity, time = tick() })
    local cutoff = tick() - 0.5
    local filtered = {}
    for _, s in ipairs(Anti.VelHistory[plr]) do
        if s.time > cutoff then table.insert(filtered, s) end
    end
    Anti.VelHistory[plr] = filtered
end

local function calculateScore(plr, myHRP)
    local char = plr.Character
    if not char then return 0 end
    local oHRP = char:FindFirstChild("HumanoidRootPart")
    if not oHRP then return 0 end
    local dist = (oHRP.Position - myHRP.Position).Magnitude
    if dist > Anti.DetectionRange then return 0 end
    local score = math.max(0, Anti.DetectionRange - dist)
    local mag = oHRP.AssemblyLinearVelocity.Magnitude
    if mag > 100 then score += 50 end
    if mag > 300 then score += 100 end
    if mag > 800 then score += 150 end
    return score + (Anti.AttemptCount[plr] or 0) * 20
end

local function findAttacker(myHRP)
    local best, bestScore = nil, 100
    for _, other in ipairs(Players:GetPlayers()) do
        if other ~= player and other.Character then
            local s = calculateScore(other, myHRP)
            Anti.Scores[other] = s
            if s > bestScore then bestScore = s best = other end
        end
    end
    return best
end

local function teleportBack()
    local char = player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp or not Anti.SafePos then return end
    local safe = Anti.SafePos
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum then pcall(function() hum.PlatformStand = true end) end
    pcall(function() char:PivotTo(CFrame.new(safe + Vector3.new(0, 3, 0))) end)
    pcall(function()
        hrp.AssemblyLinearVelocity = Vector3.zero
        hrp.AssemblyAngularVelocity = Vector3.zero
        hrp.Anchored = true
    end)
    task.wait(0.25)
    pcall(function() hrp.Anchored = false end)
    if hum then
        task.wait(0.1)
        pcall(function() hum.PlatformStand = false end)
    end
    setStatus("ANTI-FLING: телепорт")
end

local function revenge(targetPlayer)
    if Anti.Cooldown then return end
    Anti.Cooldown = true
    local tChar = targetPlayer.Character
    local tHRP = tChar and tChar:FindFirstChild("HumanoidRootPart")
    local myHRP = getRoot()
    if not (tHRP and myHRP) then Anti.Cooldown = false return end
    setStatus("REVENGE -> " .. targetPlayer.Name)

    local rawDir = tHRP.Position - myHRP.Position
    local flatDir = Vector3.new(rawDir.X, 0, rawDir.Z)
    if flatDir.Magnitude < 1 then flatDir = Vector3.new(1, 0, 0) end
    flatDir = flatDir.Unit

    task.spawn(function()
        local endTime = tick() + 4
        while tick() < endTime do
            if not (tChar and tChar.Parent and tHRP and tHRP.Parent) then break end
            local chaosVel = Vector3.new(
                flatDir.X * Anti.FlingPower + math.random(-Anti.FlingPower, Anti.FlingPower),
                math.random(Anti.FlingPower, Anti.FlingPower * 2),
                flatDir.Z * Anti.FlingPower + math.random(-Anti.FlingPower, Anti.FlingPower)
            )
            pcall(function() tHRP.AssemblyLinearVelocity = chaosVel end)
            pcall(function()
                tHRP.AssemblyAngularVelocity = Vector3.new(
                    math.random(-300, 300), math.random(-300, 300), math.random(-300, 300)
                )
            end)
            RunService.Heartbeat:Wait()
        end
    end)
    task.wait(5)
    Anti.Cooldown = false
end

-- ============ ANTI-FLING UI ============
antiApi.clicked(function()
    Anti.AntiFling = not Anti.AntiFling
    antiApi.set(Anti.AntiFling)
    setStatus(Anti.AntiFling and "Anti-Fling ON" or "Anti-Fling OFF")
    saveCfg()
end)
revApi.clicked(function()
    Anti.Revenge = not Anti.Revenge
    revApi.set(Anti.Revenge)
    saveCfg()
end)
espApi.clicked(function()
    Anti.ESP = not Anti.ESP
    espApi.set(Anti.ESP)
    saveCfg()
end)
trcApi.clicked(function()
    Anti.Tracers = not Anti.Tracers
    trcApi.set(Anti.Tracers)
    saveCfg()
end)
attApi.clicked(function()
    Anti.Attempts = not Anti.Attempts
    attApi.set(Anti.Attempts)
    saveCfg()
end)

antiApi.set(true)
revApi.set(true)
espApi.set(true)
trcApi.set(true)
attApi.set(true)

-- ============ MAIN LOOPS ============
RunService.RenderStepped:Connect(function(dt)
    pcall(function() updateTracers(dt) end)
end)

local lastHL, lastMA, lastFD = 0, 0, 0
RunService.Heartbeat:Connect(function()
    local now = tick()
    if now - lastHL > 0.066 then
        lastHL = now
        pcall(updateHighlights)
    end
    if now - lastMA > 0.05 then
        lastMA = now
        local char = player.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if hrp then
            for _, o in ipairs(Players:GetPlayers()) do
                if o ~= player and o.Character then
                    local oHRP = o.Character:FindFirstChild("HumanoidRootPart")
                    if oHRP and (oHRP.Position - hrp.Position).Magnitude < Anti.DetectionRange then
                        updateHistory(o)
                    end
                end
            end
        end
    end
    if not Anti.AntiFling then return end
    if flying or targetFlingOn then return end
    local char = player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp or not isAlive(char) then return end

    local speed = hrp.AssemblyLinearVelocity.Magnitude
    if speed < 40 and not hrp.Anchored then Anti.SafePos = hrp.Position end

    if speed > Anti.MaxVelocity then
        if now - lastFD < 0.3 then return end
        lastFD = now
        local attacker = findAttacker(hrp)
        if attacker then
            Anti.AttemptCount[attacker] = (Anti.AttemptCount[attacker] or 0) + 1
            Anti.FlingerMark[attacker] = tick()
            Anti.LastAttacker = attacker
        end
        teleportBack()
        if Anti.Revenge and not Anti.Cooldown and attacker then
            task.spawn(function() revenge(attacker) end)
        end
    end
end)

-- ============ TOP INFO BAR ============
do
    local infoBar = Instance.new("Frame")
    infoBar.AnchorPoint = Vector2.new(0.5, 0)
    infoBar.Position = UDim2.new(0.5, 0, 0, 6)
    infoBar.Size = UDim2.fromOffset(0, 26)
    infoBar.AutomaticSize = Enum.AutomaticSize.X
    local infoCap = Instance.new("UISizeConstraint")
    infoCap.MaxSize = Vector2.new(640, 26)
    infoCap.Parent = infoBar
    infoBar.ClipsDescendants = true
    infoBar.BackgroundColor3 = THEME.bg
    infoBar.BackgroundTransparency = 0.2
    infoBar.BorderSizePixel = 0
    infoBar.Active = true
    infoBar.ZIndex = 50
    infoBar.Parent = screenGui
    corner(infoBar, 8)

    local infoList = Instance.new("UIListLayout")
    infoList.FillDirection = Enum.FillDirection.Horizontal
    infoList.SortOrder = Enum.SortOrder.LayoutOrder
    infoList.HorizontalAlignment = Enum.HorizontalAlignment.Left
    infoList.VerticalAlignment = Enum.VerticalAlignment.Center
    infoList.Padding = UDim.new(0, 7)
    infoList.Parent = infoBar

    local infoPad = Instance.new("UIPadding")
    infoPad.PaddingLeft = UDim.new(0, 10)
    infoPad.PaddingRight = UDim.new(0, 10)
    infoPad.Parent = infoBar

    local function makePart(order, color)
        local lbl = Instance.new("TextLabel")
        lbl.LayoutOrder = order
        lbl.Size = UDim2.new(0, 0, 1, 0)
        lbl.AutomaticSize = Enum.AutomaticSize.X
        lbl.BackgroundTransparency = 1
        lbl.Font = Enum.Font.GothamBold
        lbl.TextSize = 12
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.TextYAlignment = Enum.TextYAlignment.Center
        lbl.TextColor3 = color
        lbl.ZIndex = 50
        lbl.Parent = infoBar
        return lbl
    end

    local DIM = Color3.fromRGB(140, 125, 170)
    local GREEN = Color3.fromRGB(74, 222, 128)
    local AMBER = Color3.fromRGB(250, 204, 21)
    local RED = Color3.fromRGB(248, 113, 113)

    local pingLbl = makePart(1, DIM)
    local sepLbl = makePart(2, DIM); sepLbl.Text = "•"
    local fpsLbl = makePart(3, DIM)

    local avatarFrame = Instance.new("Frame")
    avatarFrame.LayoutOrder = 4
    avatarFrame.Size = UDim2.fromOffset(20, 20)
    avatarFrame.BackgroundColor3 = THEME.header
    avatarFrame.BorderSizePixel = 0
    avatarFrame.ZIndex = 51
    avatarFrame.Parent = infoBar
    corner(avatarFrame, 6)

    local avatar = Instance.new("ImageLabel")
    avatar.Size = UDim2.new(1, -2, 1, -2)
    avatar.Position = UDim2.fromOffset(1, 1)
    avatar.BackgroundTransparency = 1
    avatar.Image = "rbxthumb://type=AvatarHeadShot&id=" .. player.UserId .. "&w=48&h=48"
    avatar.ZIndex = 51
    avatar.Parent = avatarFrame
    corner(avatar, 5)

    local nameLbl = makePart(5, THEME.text)

    local infoStroke = Instance.new("UIStroke")
    infoStroke.Color = Color3.fromRGB(90, 60, 140)
    infoStroke.Thickness = 1
    infoStroke.Transparency = 0.3
    infoStroke.Parent = infoBar

    local fpsFrames, fpsTime, fpsValue = 0, 0, 0

    RunService.RenderStepped:Connect(function(dt)
        fpsFrames += 1
        fpsTime += dt
        if fpsTime < 0.5 then return end
        fpsValue = math.floor(fpsFrames / fpsTime + 0.5)
        fpsFrames, fpsTime = 0, 0

        local pingText, pingCol = "--", DIM
        local ok, ping = pcall(function() return player:GetNetworkPing() end)
        if ok and type(ping) == "number" then
            local ms = math.floor(ping * 1000 + 0.5)
            pingText = ms .. "ms"
            pingCol = ms < 80 and GREEN or (ms < 160 and AMBER or RED)
        end
        local fpsCol = fpsValue >= 50 and GREEN or (fpsValue >= 30 and AMBER or RED)
        pingLbl.Text = "Ping " .. pingText
        pingLbl.TextColor3 = pingCol
        fpsLbl.Text = "FPS " .. fpsValue
        fpsLbl.TextColor3 = fpsCol
        nameLbl.Text = player.DisplayName
    end)

    infoBar.InputBegan:Connect(function(input, gp)
        if gp then return end
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            toggleHub()
        end
    end)
end

-- ============ RESPAWN ============
player.CharacterAdded:Connect(function(char)
    cleanupPhysics()
    unbindFlyControls()
    flying, flingOn, noclipOn, speedHackOn, infJumpOn, targetFlingOn = false, false, false, false, false, false
    featureState.Fly, featureState.Fling, featureState.Noclip, featureState.Speed, featureState.InfJump, featureState.TFling = false, false, false, false, false, false
    flyApi.set(false)
    flingApi.set(false)
    noclipApi.set(false)
    hackApi.set(false)
    infApi.set(false)
    tfApi.set(false)
    if TRIG.Holding then
        fireMouseUp()
        TRIG.Holding = false
    end
    unlockCamera()
    setStatus("Респавн • защита активна")
    task.wait(1)
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if hrp then Anti.SafePos = hrp.Position end
    applyStretch()
end)

Players.PlayerRemoving:Connect(function(plr)
    removeHighlight(plr)
    removeTracer(plr)
    Anti.FlingerMark[plr] = nil
    Anti.AttemptCount[plr] = nil
    Anti.Scores[plr] = nil
    Anti.VelHistory[plr] = nil
    tracerTargets[plr] = nil
    if Anti.LastAttacker == plr then Anti.LastAttacker = nil end
end)

-- ============ APPLY SAVED ============
do
    speedRow.box.Text = tostring(flySpeed)
    wsRow.box.Text = tostring(SPEED_MULT)
    aimSmoothRow.box.Text = tostring(AIM.Smooth)
    aimFovRow.box.Text = tostring(AIM.FOV)
    aimDistRow.box.Text = tostring(AIM.MaxDist)
    trigFovRow.box.Text = tostring(TRIG.FOV)
    trigDelayRow.box.Text = tostring(TRIG.Delay)
    trigDistRow.box.Text = tostring(TRIG.MaxDist)
    aimApi.set(AIM.Enabled)
    trigApi.set(TRIG.Enabled)
    trigHoldBtn.set(TRIG.Hold and "ON" or "OFF")
    stretchApi.set(STRETCH.Enabled)
    stretchRatioBtn.set(STRETCH.Ratio)
    updateCircles()
    applyStretch()

    if type(savedStates) == "table" then
        if savedStates.Anti == false then Anti.AntiFling = false antiApi.set(false) end
        if savedStates.Revenge == false then Anti.Revenge = false revApi.set(false) end
        if savedStates.ESP == false then Anti.ESP = false espApi.set(false) end
        if savedStates.Tracers == false then Anti.Tracers = false trcApi.set(false) end
        if savedStates.Counter == false then Anti.Attempts = false attApi.set(false) end
        task.delay(2, function()
            pcall(function()
                if savedStates.InfJump then setInfJump(true) end
                if savedStates.Noclip then setNoclip(true) end
                if savedStates.Speed then setSpeedHack(true) end
            end)
        end)
    end
    setStatus("AGONY loaded • always-on aim • stretch 3:4")
end

print("[AGONY] loaded | RShift — скрыть | Aimbot always-on (Head) | Stretch 3:4 | конфиг: " .. CFG_FILE)
