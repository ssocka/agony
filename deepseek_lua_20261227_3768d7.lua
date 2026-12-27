--[[
    AGONY HUB v16 (LocalScript -> StarterPlayerScripts)
    + Наводка на NPC (модели с Humanoid в workspace)
    Auto Reload убран, Trigger Bot на месте
    Silent Aim + красная обводка + LOS + Auto Shoot ПКМ->ЛКМ
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local ContextActionService = game:GetService("ContextActionService")
local VirtualInputManager = game:GetService("VirtualInputManager")

local player = Players.LocalPlayer

-- ============ STATE ============
local flying = false
local flySpeed = 60
local noclipOn = false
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

-- Aimbot
local aimbotOn = false
local AIMBOT_KEY = Enum.KeyCode.U
local AIMBOT_FOV = 180
local AIMBOT_SMOOTH = 0.1
local AIMBOT_MAX_DIST = 1000
local aimbotTarget = nil
local AIMBOT_IGNORE = {
    ["andrey98877"] = true,
}
local RIVALS_HEAD = "HitboxHead"
local RIVALS_BODY = "HitboxBody"
local SHOW_FOV_CIRCLE = true

-- NPC
local AIM_AT_NPC = true
local NPC_CACHE = {}
local NPC_SCAN_INTERVAL = 1.0
local npcScanTimer = 0

-- Silent Aim
local silentAimOn = false
local SILENT_KEY = Enum.KeyCode.Y
local SILENT_FOV = 250
local SILENT_MAX_DIST = 1500
local silentTarget = nil
local silentHighlight = nil
local silentHookStatus = "not installed"

-- Trigger Bot
local triggerBotOn = false
local TRIGGER_KEY = Enum.KeyCode.G
local TRIGGER_DELAY = 0.06
local triggerTimer = 0
local triggerTarget = nil

-- Авто-стрельба
local AUTO_SHOOT = true
local AUTO_SHOOT_AIM_BUTTON = Enum.UserInputType.MouseButton2
local AUTO_SHOOT_FIRE_BUTTON = Enum.UserInputType.MouseButton1
local AUTO_SHOOT_DELAY = 0.08
local AUTO_SHOOT_CHECK_LOS = true
local AUTO_SHOOT_LOS_FROM_CAMERA = true
local autoShootStage = 0
local autoShootTimer = 0
local autoShootTarget = nil

-- Tornado
local tornadoOn = false
local tornadoParts = {}
local tornadoOrigin = nil
local tornadoRadius = 25
local tornadoHeight = 50
local tornadoSpeed = 2.2
local tornadoSpin = 120
local tornadoMaxParts = 80
local tornadoGrounded = {}

-- Anti-Fling
local Anti = {
    AntiFling = true,
    ESP = true,
    Tracers = true,
    MaxVelocity = 150,
    DetectionRange = 30,
    Cooldown = false,
    SafePos = nil,
    LastAttacker = nil,
    Highlights = {},
    TracerFrames = {},
    FlingerMark = {},
    VelHistory = {},
    Scores = {},
}

-- Binds
local BINDS = {
    Fly = "P", Noclip = "N", Speed = "J",
    TFling = "U", InfJump = "H", Tornado = "T",
}

-- ============ CONFIG ============
local CFG_FILE = "agony_config.json"

local function saveCfg()
    pcall(function()
        local ignore = {}
        for k, v in pairs(AIMBOT_IGNORE) do
            if v then ignore[#ignore + 1] = k end
        end
        writefile(CFG_FILE, HttpService:JSONEncode({
            binds = BINDS,
            flySpeed = flySpeed,
            wsMult = SPEED_MULT,
            aimbot = {
                fov = AIMBOT_FOV,
                smooth = AIMBOT_SMOOTH,
                maxDist = AIMBOT_MAX_DIST,
                ignore = ignore,
                showCircle = SHOW_FOV_CIRCLE,
                aimAtNPC = AIM_AT_NPC,
                autoShoot = AUTO_SHOOT,
                autoAimButton = AUTO_SHOOT_AIM_BUTTON.Name,
                autoFireButton = AUTO_SHOOT_FIRE_BUTTON.Name,
                autoDelay = AUTO_SHOOT_DELAY,
                autoLOS = AUTO_SHOOT_CHECK_LOS,
                autoLOSCamera = AUTO_SHOOT_LOS_FROM_CAMERA,
            },
            silent = {
                fov = SILENT_FOV,
                maxDist = SILENT_MAX_DIST,
            },
            trigger = {
                delay = TRIGGER_DELAY,
            },
            tornado = {
                radius = tornadoRadius,
                height = tornadoHeight,
                speed = tornadoSpeed,
                spin = tornadoSpin,
                maxParts = tornadoMaxParts,
            },
            states = {
                Fly = flying, Noclip = noclipOn,
                Speed = speedHackOn, InfJump = infJumpOn,
                Tornado = tornadoOn, Aimbot = aimbotOn,
                SilentAim = silentAimOn, TriggerBot = triggerBotOn,
                Anti = Anti.AntiFling, ESP = Anti.ESP, Tracers = Anti.Tracers,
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
        if type(data.aimbot) == "table" then
            local a = data.aimbot
            if type(a.fov) == "number" then AIMBOT_FOV = math.clamp(a.fov, 20, 400) end
            if type(a.smooth) == "number" then AIMBOT_SMOOTH = math.clamp(a.smooth, 0.05, 1) end
            if type(a.maxDist) == "number" then AIMBOT_MAX_DIST = math.clamp(a.maxDist, 50, 2000) end
            if type(a.showCircle) == "boolean" then SHOW_FOV_CIRCLE = a.showCircle end
            if type(a.aimAtNPC) == "boolean" then AIM_AT_NPC = a.aimAtNPC end
            if type(a.autoShoot) == "boolean" then AUTO_SHOOT = a.autoShoot end
            if type(a.autoDelay) == "number" then AUTO_SHOOT_DELAY = math.clamp(a.autoDelay, 0.01, 1) end
            if type(a.autoLOS) == "boolean" then AUTO_SHOOT_CHECK_LOS = a.autoLOS end
            if type(a.autoLOSCamera) == "boolean" then AUTO_SHOOT_LOS_FROM_CAMERA = a.autoLOSCamera end
            if type(a.autoAimButton) == "string" then
                for _, ut in ipairs(Enum.UserInputType:GetEnumItems()) do
                    if ut.Name == a.autoAimButton then AUTO_SHOOT_AIM_BUTTON = ut break end
                end
            end
            if type(a.autoFireButton) == "string" then
                for _, ut in ipairs(Enum.UserInputType:GetEnumItems()) do
                    if ut.Name == a.autoFireButton then AUTO_SHOOT_FIRE_BUTTON = ut break end
                end
            end
            if type(a.ignore) == "table" then
                AIMBOT_IGNORE = {}
                for _, name in ipairs(a.ignore) do
                    if type(name) == "string" then AIMBOT_IGNORE[name] = true end
                end
            end
        end
        if type(data.silent) == "table" then
            local s = data.silent
            if type(s.fov) == "number" then SILENT_FOV = math.clamp(s.fov, 20, 400) end
            if type(s.maxDist) == "number" then SILENT_MAX_DIST = math.clamp(s.maxDist, 50, 2000) end
        end
        if type(data.trigger) == "table" then
            if type(data.trigger.delay) == "number" then TRIGGER_DELAY = math.clamp(data.trigger.delay, 0.01, 1) end
        end
        if type(data.tornado) == "table" then
            local t = data.tornado
            if type(t.radius) == "number" then tornadoRadius = math.clamp(t.radius, 5, 80) end
            if type(t.height) == "number" then tornadoHeight = math.clamp(t.height, 10, 150) end
            if type(t.speed) == "number" then tornadoSpeed = math.clamp(t.speed, 0.2, 8) end
            if type(t.spin) == "number" then tornadoSpin = math.clamp(t.spin, 20, 600) end
            if type(t.maxParts) == "number" then tornadoMaxParts = math.clamp(math.floor(t.maxParts), 10, 200) end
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
        Noclip = Color3.fromRGB(110, 60, 200),
        Speed = Color3.fromRGB(220, 70, 180),
        TFling = Color3.fromRGB(230, 80, 200),
        InfJump = Color3.fromRGB(90, 150, 255),
        Anti = Color3.fromRGB(160, 120, 255),
        Esp = Color3.fromRGB(150, 110, 255),
        Tornado = Color3.fromRGB(170, 100, 255),
        Aimbot = Color3.fromRGB(255, 100, 100),
        Silent = Color3.fromRGB(255, 40, 40),
        Trigger = Color3.fromRGB(255, 160, 60),
    },
}

local BLACK = Color3.fromRGB(0, 0, 0)
local RED = Color3.fromRGB(255, 40, 40)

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
screenGui.Parent = player:WaitForChild("PlayerGui")

local frame = Instance.new("Frame")
frame.Size = UDim2.fromOffset(260, 660)
frame.Position = UDim2.fromOffset(24, 40)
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
headerLabel.TextSize = 15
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
        frame.Size = UDim2.fromOffset(math.max(260, vp.X - 16), math.max(200, vp.Y - 52))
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
    function api.OnApply(fn) applyCb = fn end
    return api
end

local function makeButtonPicker(parent, labelText, currentType, onSelect)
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
    name.Size = UDim2.new(1, -120, 1, 0)
    name.Position = UDim2.fromOffset(10, 0)
    name.BackgroundTransparency = 1
    name.Text = labelText
    name.TextColor3 = THEME.text
    name.Font = Enum.Font.GothamMedium
    name.TextSize = 12
    name.TextXAlignment = Enum.TextXAlignment.Left
    name.Parent = row

    local btn = Instance.new("TextButton")
    btn.AnchorPoint = Vector2.new(1, 0.5)
    btn.Position = UDim2.new(1, -10, 0.5, 0)
    btn.Size = UDim2.fromOffset(100, 22)
    btn.BackgroundColor3 = THEME.inputBg
    btn.Text = currentType.Name
    btn.TextColor3 = Color3.fromRGB(210, 216, 226)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 11
    btn.AutoButtonColor = true
    btn.Parent = row
    corner(btn, 7)

    local options = {
        Enum.UserInputType.MouseButton1,
        Enum.UserInputType.MouseButton2,
        Enum.UserInputType.MouseButton3,
    }
    local idx = 1
    for i, o in ipairs(options) do
        if o == currentType then idx = i break end
    end

    btn.Activated:Connect(function()
        idx = idx % #options + 1
        btn.Text = options[idx].Name
        onSelect(options[idx])
        saveCfg()
    end)

    local api = { btn = btn, options = options }
    function api.set(t)
        for i, o in ipairs(options) do
            if o == t then idx = i break end
        end
        btn.Text = t.Name
    end
    return api
end

-- ============ ROWS ============
makeSectionLabel(content, "ОСНОВНОЕ")
local flyApi = makeToggle(content, "Fly", THEME.accent.Fly)
local noclipApi = makeToggle(content, "Noclip", THEME.accent.Noclip)
local hackApi = makeToggle(content, "Speed", THEME.accent.Speed)
local tfApi = makeToggle(content, "TFling", THEME.accent.TFling)
local infApi = makeToggle(content, "Infinite Jump", THEME.accent.InfJump)
local speedRow = makeInputRow(content, "Fly speed", flySpeed)
local wsRow = makeInputRow(content, "WS множитель", SPEED_MULT)

makeSectionLabel(content, "АИМБОТ (RIVALS, клавиша U)")
local aimApi = makeToggle(content, "Aimbot", THEME.accent.Aimbot)
local aimFovRow = makeInputRow(content, "FOV", AIMBOT_FOV)
local aimSmoothRow = makeInputRow(content, "Smooth", AIMBOT_SMOOTH)
local aimDistRow = makeInputRow(content, "Макс дист", AIMBOT_MAX_DIST)
local aimCircleApi = makeToggle(content, "Показать круг", THEME.accent.Aimbot)
local aimNpcApi = makeToggle(content, "Аим на NPC", THEME.accent.Aimbot)

makeSectionLabel(content, "SILENT AIM (клавиша Y)")
local silentApi = makeToggle(content, "Silent Aim", THEME.accent.Silent)
local silentFovRow = makeInputRow(content, "Silent FOV", SILENT_FOV)
local silentDistRow = makeInputRow(content, "Silent дист", SILENT_MAX_DIST)

makeSectionLabel(content, "TRIGGER BOT (клавиша G)")
local triggerApi = makeToggle(content, "Trigger Bot", THEME.accent.Trigger)
local triggerDelayRow = makeInputRow(content, "Trigger задержка", TRIGGER_DELAY)

makeSectionLabel(content, "АВТО-СТРЕЛЬБА (ПКМ -> ЛКМ)")
local autoShootApi = makeToggle(content, "Auto Shoot", THEME.accent.Aimbot)
local autoLosApi = makeToggle(content, "Проверка LOS", THEME.accent.Aimbot)
local autoLosCamApi = makeToggle(content, "LOS от камеры", THEME.accent.Aimbot)
local autoDelayRow = makeInputRow(content, "Задержка", AUTO_SHOOT_DELAY)

local autoAimBtnPicker = makeButtonPicker(content, "Кнопка прицела", AUTO_SHOOT_AIM_BUTTON, function(t)
    AUTO_SHOOT_AIM_BUTTON = t
    setStatus("Прицел -> " .. t.Name)
end)
local autoFireBtnPicker = makeButtonPicker(content, "Кнопка выстрела", AUTO_SHOOT_FIRE_BUTTON, function(t)
    AUTO_SHOOT_FIRE_BUTTON = t
    setStatus("Выстрел -> " .. t.Name)
end)

local ignoreLabel = Instance.new("TextLabel")
ignoreLabel.Size = UDim2.new(1, 0, 0, 14)
ignoreLabel.BackgroundTransparency = 1
ignoreLabel.Text = "ИГНОР-ЛИСТ (ник/имя NPC через запятую)"
ignoreLabel.TextColor3 = THEME.subtext
ignoreLabel.Font = Enum.Font.GothamBold
ignoreLabel.TextSize = 10
ignoreLabel.TextXAlignment = Enum.TextXAlignment.Left
ignoreLabel.LayoutOrder = nextOrder()
ignoreLabel.Parent = content

local ignoreRow = Instance.new("Frame")
ignoreRow.Size = UDim2.new(1, 0, 0, 32)
ignoreRow.BackgroundColor3 = THEME.row
ignoreRow.BorderSizePixel = 0
ignoreRow.LayoutOrder = nextOrder()
ignoreRow.Parent = content
corner(ignoreRow, 10)

local ignoreBox = Instance.new("TextBox")
ignoreBox.AnchorPoint = Vector2.new(1, 0.5)
ignoreBox.Position = UDim2.new(1, -10, 0.5, 0)
ignoreBox.Size = UDim2.new(1, -20, 0, 22)
ignoreBox.BackgroundColor3 = THEME.inputBg
ignoreBox.Text = ""
ignoreBox.PlaceholderText = "andrey98877"
ignoreBox.TextColor3 = Color3.new(1, 1, 1)
ignoreBox.PlaceholderColor3 = THEME.subtext
ignoreBox.Font = Enum.Font.Gotham
ignoreBox.TextSize = 11
ignoreBox.ClearTextOnFocus = false
ignoreBox.Parent = ignoreRow
corner(ignoreBox, 7)

local function refreshIgnoreBox()
    local names = {}
    for name, on in pairs(AIMBOT_IGNORE) do
        if on then names[#names + 1] = name end
    end
    table.sort(names)
    ignoreBox.Text = table.concat(names, ",")
end

ignoreBox.FocusLost:Connect(function()
    AIMBOT_IGNORE = {}
    for name in string.gmatch(ignoreBox.Text, "[^,%s]+") do
        if #name > 0 then AIMBOT_IGNORE[name] = true end
    end
    refreshIgnoreBox()
    setStatus("Игнор-лист обновлён")
    saveCfg()
end)

makeSectionLabel(content, "СЛЕЖКА")
local antiApi = makeToggle(content, "Anti", THEME.accent.Anti)
local espApi = makeToggle(content, "ESP", THEME.accent.Esp)
local trcApi = makeToggle(content, "Tracers", THEME.accent.Esp)

makeSectionLabel(content, "ТОРНАДО (реальные блоки)")
local tornadoApi = makeToggle(content, "Tornado", THEME.accent.Tornado)
local trRadRow = makeInputRow(content, "Радиус", tornadoRadius)
local trHeightRow = makeInputRow(content, "Высота", tornadoHeight)
local trSpeedRow = makeInputRow(content, "Скорость", tornadoSpeed)
local trSpinRow = makeInputRow(content, "Вращение", tornadoSpin)
local trCountRow = makeInputRow(content, "Макс блоков", tornadoMaxParts)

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

-- ============ NPC СКАНЕР ============
-- Ищем модели с Humanoid в workspace (NPC, боты, мобы).
-- Кэш обновляется раз в NPC_SCAN_INTERVAL сек.
local function scanNPCs()
    local list = {}
    for _, desc in ipairs(workspace:GetDescendants()) do
        if desc:IsA("Model") then
            local hum = desc:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health > 0 then
                -- не персонаж игрока
                if desc ~= player.Character and not desc:IsDescendantOf(player.Character) then
                    local head = desc:FindFirstChild(RIVALS_HEAD)
                        or desc:FindFirstChild("Head")
                        or desc:FindFirstChild("HumanoidRootPart")
                    if head then
                        table.insert(list, { model = desc, part = head, name = desc.Name })
                    end
                end
            end
        end
    end
    return list
end

-- ============ FOV CIRCLE ============
local fovCircle = nil
local fovCircleMode = "none"

local function initFovCircle()
    if fovCircle then return end
    if Drawing then
        local ok, obj = pcall(function() return Drawing.new("Circle") end)
        if ok and obj then
            fovCircle = obj
            fovCircleMode = "drawing"
            fovCircle.Thickness = 2
            fovCircle.NumSides = 64
            fovCircle.Filled = false
            fovCircle.Transparency = 1
            fovCircle.Visible = false
            return
        end
    end
    local ok, f = pcall(function()
        local fr = Instance.new("Frame")
        fr.Name = "FovCircle"
        fr.BackgroundTransparency = 1
        fr.BorderSizePixel = 0
        fr.AnchorPoint = Vector2.new(0.5, 0.5)
        fr.Parent = screenGui
        local stroke = Instance.new("UIStroke")
        stroke.Thickness = 2
        stroke.Color = Color3.fromRGB(255, 0, 0)
        stroke.Parent = fr
        local cc = Instance.new("UICorner")
        cc.CornerRadius = UDim.new(1, 0)
        cc.Parent = fr
        return fr
    end)
    if ok and f then
        fovCircle = f
        fovCircleMode = "frame"
        fovCircle.Visible = false
    end
end

local function updateFovCircle()
    if not fovCircle then return end
    local cam = workspace.CurrentCamera
    if not cam then return end
    local vp = cam.ViewportSize
    local center = Vector2.new(vp.X / 2, vp.Y / 2)
    local radius = (AIMBOT_FOV / 2) * (vp.Y / 90)
    local visible = aimbotOn and SHOW_FOV_CIRCLE

    if fovCircleMode == "drawing" then
        fovCircle.Position = center
        fovCircle.Radius = radius
        fovCircle.Visible = visible
        local hue = (tick() * 0.3) % 1
        fovCircle.Color = Color3.fromHSV(hue, 1, 1)
    elseif fovCircleMode == "frame" then
        fovCircle.Visible = visible
        fovCircle.Size = UDim2.fromOffset(radius * 2, radius * 2)
        fovCircle.Position = UDim2.new(0.5, 0, 0.5, 0)
        local stroke = fovCircle:FindFirstChildOfClass("UIStroke")
        if stroke then
            local hue = (tick() * 0.3) % 1
            stroke.Color = Color3.fromHSV(hue, 1, 1)
        end
    end
end

initFovCircle()
RunService.RenderStepped:Connect(updateFovCircle)

-- ============ AIMBOT v5 (ИГРОКИ + NPC, 3D-УГОЛ) ============
local function getRivalsTarget()
    local cam = workspace.CurrentCamera
    if not cam then return nil end
    local camCF = cam.CFrame
    local camPos = camCF.Position
    local camLook = camCF.LookVector
    local myRoot = getRoot()
    if not myRoot then return nil end

    local halfFov = math.clamp(AIMBOT_FOV / 2, 1, 180)
    local fovCos = math.cos(math.rad(halfFov))

    local best, bestDot = nil, fovCos
    local bestDist = AIMBOT_MAX_DIST

    -- 1. Игроки
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= player and p.Character then
            if not AIMBOT_IGNORE[p.Name] and not AIMBOT_IGNORE[p.DisplayName] then
                local hum = p.Character:FindFirstChildOfClass("Humanoid")
                if hum and hum.Health > 0 then
                    local part = p.Character:FindFirstChild(RIVALS_HEAD)
                        or p.Character:FindFirstChild("Head")
                        or p.Character:FindFirstChild("HumanoidRootPart")
                    if part then
                        local to = part.Position - camPos
                        local dist = to.Magnitude
                        if dist > 0.5 and dist <= bestDist then
                            local dot = camLook:Dot(to.Unit)
                            if dot > bestDot then
                                bestDot = dot
                                best = part
                            end
                        end
                    end
                end
            end
        end
    end

    -- 2. NPC (если включено)
    if AIM_AT_NPC then
        for _, npc in ipairs(NPC_CACHE) do
            local model = npc.model
            if model and model.Parent then
                local hum = model:FindFirstChildOfClass("Humanoid")
                if hum and hum.Health > 0 then
                    if not AIMBOT_IGNORE[model.Name] then
                        local part = model:FindFirstChild(RIVALS_HEAD)
                            or model:FindFirstChild("Head")
                            or model:FindFirstChild("HumanoidRootPart")
                        if part then
                            local to = part.Position - camPos
                            local dist = to.Magnitude
                            if dist > 0.5 and dist <= bestDist then
                                local dot = camLook:Dot(to.Unit)
                                if dot > bestDot then
                                    bestDot = dot
                                    best = part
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

local function moveMouseTo(target)
    local cam = workspace.CurrentCamera
    if not cam or not target then return end

    local camCF = cam.CFrame
    local camPos = camCF.Position
    local camLook = camCF.LookVector
    local camRight = camCF.RightVector
    local camUp = camCF.UpVector

    local to = target.Position - camPos
    if to.Magnitude < 0.5 then return end
    local toDir = to.Unit

    local dotRight = camLook:Dot(toDir)
    local right = camRight:Dot(toDir)
    local up = camUp:Dot(toDir)

    local deltaX, deltaY
    if dotRight > 0 then
        local screenPos, onScreen = cam:WorldToViewportPoint(target.Position)
        if onScreen and screenPos.Z > 0 then
            local center = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2)
            local d = Vector2.new(screenPos.X, screenPos.Y) - center
            deltaX, deltaY = d.X, d.Y
        else
            deltaX = right * 500
            deltaY = -up * 500
        end
    else
        deltaX = right * 800
        deltaY = -up * 800
    end

    local maxStep = 60
    local mag = math.sqrt(deltaX * deltaX + deltaY * deltaY)
    if mag > maxStep then
        local k = maxStep / mag
        deltaX = deltaX * k
        deltaY = deltaY * k
    end

    local gain = math.clamp(AIMBOT_SMOOTH * 1.5, 0.1, 1)
    deltaX = deltaX * gain
    deltaY = deltaY * gain

    pcall(function()
        mousemoverel(deltaX, deltaY)
    end)
end

-- ============ SILENT AIM ============
local function getSilentTarget()
    local cam = workspace.CurrentCamera
    if not cam then return nil end
    local camCF = cam.CFrame
    local camPos = camCF.Position
    local camLook = camCF.LookVector
    local myRoot = getRoot()
    if not myRoot then return nil end

    local halfFov = math.clamp(SILENT_FOV / 2, 1, 180)
    local fovCos = math.cos(math.rad(halfFov))

    local best, bestDot = nil, fovCos
    local bestDist = SILENT_MAX_DIST

    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= player and p.Character then
            if not AIMBOT_IGNORE[p.Name] and not AIMBOT_IGNORE[p.DisplayName] then
                local hum = p.Character:FindFirstChildOfClass("Humanoid")
                if hum and hum.Health > 0 then
                    local part = p.Character:FindFirstChild(RIVALS_HEAD)
                        or p.Character:FindFirstChild("Head")
                        or p.Character:FindFirstChild("HumanoidRootPart")
                    if part then
                        local to = part.Position - camPos
                        local dist = to.Magnitude
                        if dist > 0.5 and dist <= bestDist then
                            local dot = camLook:Dot(to.Unit)
                            if dot > bestDot then
                                bestDot = dot
                                best = part
                            end
                        end
                    end
                end
            end
        end
    end

    if AIM_AT_NPC then
        for _, npc in ipairs(NPC_CACHE) do
            local model = npc.model
            if model and model.Parent then
                local hum = model:FindFirstChildOfClass("Humanoid")
                if hum and hum.Health > 0 then
                    if not AIMBOT_IGNORE[model.Name] then
                        local part = model:FindFirstChild(RIVALS_HEAD)
                            or model:FindFirstChild("Head")
                            or model:FindFirstChild("HumanoidRootPart")
                        if part then
                            local to = part.Position - camPos
                            local dist = to.Magnitude
                            if dist > 0.5 and dist <= bestDist then
                                local dot = camLook:Dot(to.Unit)
                                if dot > bestDot then
                                    bestDot = dot
                                    best = part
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

local silentHookInstalled = false
local oldNamecall = nil

local function installSilentHook()
    if silentHookInstalled then return true end
    if type(hookmetamethod) ~= "function" then
        silentHookStatus = "blocked"
        return false
    end
    local ok, err = pcall(function()
        oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
            if silentAimOn and silentTarget then
                local method = getnamecallmethod and getnamecallmethod() or ""
                if method == "Raycast" or method == "FindPartOnRay" then
                    local args = { ... }
                    if #args >= 1 then
                        local targetPos = silentTarget.Position
                        if typeof(args[1]) == "Ray" then
                            args[1] = Ray.new(args[1].Origin, (targetPos - args[1].Origin).Unit * args[1].Direction.Magnitude)
                        elseif typeof(args[1]) == "Vector3" then
                            args[1] = targetPos
                        end
                    end
                    return oldNamecall(self, unpack(args))
                end
            end
            return oldNamecall(self, ...)
        end)
    end)
    if ok then
        silentHookInstalled = true
        silentHookStatus = "ready"
        return true
    else
        silentHookStatus = "blocked"
        return false
    end
end

local function setSilentAim(state)
    silentAimOn = state
    silentApi.set(state)
    if state then
        if not silentHookInstalled then
            installSilentHook()
        end
        if silentHookStatus == "ready" then
            setStatus("Silent Aim ON (Y) • хук активен")
        elseif silentHookStatus == "blocked" then
            setStatus("Silent Aim: hooks:BLOCKED (Xeno не даёт хук)")
        else
            setStatus("Silent Aim ON (Y) • хук не установлен")
        end
    else
        setStatus("Silent Aim OFF")
    end
    saveCfg()
end

local function updateSilentHighlight()
    if not silentAimOn or not silentTarget then
        if silentHighlight then
            silentHighlight:Destroy()
            silentHighlight = nil
        end
        return
    end
    local targetChar = silentTarget.Parent
    if not targetChar then return end
    if not silentHighlight then
        silentHighlight = Instance.new("Highlight")
        silentHighlight.FillColor = RED
        silentHighlight.FillTransparency = 0.7
        silentHighlight.OutlineColor = RED
        silentHighlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        silentHighlight.Parent = screenGui
    end
    silentHighlight.Adornee = targetChar
end

-- ============ LOS ============
local function hasLineOfSight(target)
    if not target then return false end
    local cam = workspace.CurrentCamera
    local myRoot = getRoot()
    if not cam or not myRoot then return false end

    local origin
    if AUTO_SHOOT_LOS_FROM_CAMERA then
        origin = cam.CFrame.Position
    else
        origin = myRoot.Position + Vector3.new(0, 1.5, 0)
    end

    local dir = target.Position - origin
    local dist = dir.Magnitude
    if dist < 1 then return true end

    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    local excl = { player.Character }
    params.FilterDescendantsInstances = excl
    params.IgnoreWater = true

    local result = workspace:Raycast(origin, dir.Unit * dist, params)
    if not result then return true end

    local hit = result.Instance
    if hit == target or hit:IsDescendantOf(target.Parent) then return true end
    local targetChar = target.Parent
    if targetChar and hit:IsDescendantOf(targetChar) then return true end
    return false
end

-- ============ АВТО-СТРЕЛЬБА ============
local function pressMouseButton(ut, down)
    if down then
        if ut == Enum.UserInputType.MouseButton1 then
            if mouse1down then pcall(mouse1down) else pcall(function() mouse1click() end) end
        elseif ut == Enum.UserInputType.MouseButton2 then
            if mouse2down then pcall(mouse2down) else pcall(function() mouse2click() end) end
        elseif ut == Enum.UserInputType.MouseButton3 then
            if mouse3down then pcall(mouse3down) else pcall(function() mouse3click() end) end
        end
    else
        if ut == Enum.UserInputType.MouseButton1 then
            if mouse1up then pcall(mouse1up) end
        elseif ut == Enum.UserInputType.MouseButton2 then
            if mouse2up then pcall(mouse2up) end
        elseif ut == Enum.UserInputType.MouseButton3 then
            if mouse3up then pcall(mouse3up) end
        end
    end
end

local function resetAutoShoot()
    autoShootStage = 0
    autoShootTimer = 0
    autoShootTarget = nil
end

-- ============ MAIN RENDER LOOP ============
RunService.RenderStepped:Connect(function(dt)
    -- 0. NPC сканер
    npcScanTimer += dt
    if npcScanTimer >= NPC_SCAN_INTERVAL then
        npcScanTimer = 0
        pcall(function() NPC_CACHE = scanNPCs() end)
    end

    -- 1. AIMBOT
    if aimbotOn then
        local target = getRivalsTarget()
        if target then
            aimbotTarget = target
            moveMouseTo(target)
        else
            aimbotTarget = nil
        end
    else
        aimbotTarget = nil
    end

    -- 2. SILENT AIM
    if silentAimOn then
        silentTarget = getSilentTarget()
        updateSilentHighlight()
    else
        silentTarget = nil
        updateSilentHighlight()
    end

    -- 3. TRIGGER BOT
    if triggerBotOn then
        local cam = workspace.CurrentCamera
        if cam then
            local center = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2)
            local target = getRivalsTarget()
            if target then
                local screenPos, onScreen = cam:WorldToViewportPoint(target.Position)
                if onScreen and screenPos.Z > 0 then
                    local dist2D = (Vector2.new(screenPos.X, screenPos.Y) - center).Magnitude
                    if dist2D < 8 and hasLineOfSight(target) then
                        triggerTimer += dt
                        if triggerTimer >= TRIGGER_DELAY then
                            triggerTimer = 0
                            pressMouseButton(Enum.UserInputType.MouseButton1, true)
                            task.delay(0.03, function()
                                pressMouseButton(Enum.UserInputType.MouseButton1, false)
                            end)
                        end
                    else
                        triggerTimer = 0
                    end
                end
            else
                triggerTimer = 0
            end
        end
    else
        triggerTimer = 0
    end

    -- 4. AUTO SHOOT (ПКМ -> ЛКМ)
    if aimbotOn and AUTO_SHOOT and aimbotTarget then
        if AUTO_SHOOT_CHECK_LOS then
            if not hasLineOfSight(aimbotTarget) then
                if autoShootStage >= 1 then pressMouseButton(AUTO_SHOOT_AIM_BUTTON, false) end
                if autoShootStage >= 2 then pressMouseButton(AUTO_SHOOT_FIRE_BUTTON, false) end
                resetAutoShoot()
                return
            end
        end

        if autoShootStage == 0 then
            local cam = workspace.CurrentCamera
            if cam then
                local center = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2)
                local screenPos, onScreen = cam:WorldToViewportPoint(aimbotTarget.Position)
                if onScreen and screenPos.Z > 0 then
                    local dist2D = (Vector2.new(screenPos.X, screenPos.Y) - center).Magnitude
                    if dist2D < 5 then
                        pressMouseButton(AUTO_SHOOT_AIM_BUTTON, true)
                        autoShootStage = 1
                        autoShootTimer = 0
                        autoShootTarget = aimbotTarget
                    end
                end
            end
        elseif autoShootStage == 1 then
            autoShootTimer += dt
            if autoShootTimer >= AUTO_SHOOT_DELAY then
                pressMouseButton(AUTO_SHOOT_AIM_BUTTON, false)
                pressMouseButton(AUTO_SHOOT_FIRE_BUTTON, true)
                autoShootStage = 2
                autoShootTimer = 0
            end
        elseif autoShootStage == 2 then
            autoShootTimer += dt
            if autoShootTimer >= 0.05 then
                pressMouseButton(AUTO_SHOOT_FIRE_BUTTON, false)
                autoShootStage = 0
                autoShootTimer = 0
                autoShootTarget = nil
            end
        end
    else
        if autoShootStage ~= 0 then
            if autoShootStage >= 1 then pressMouseButton(AUTO_SHOOT_AIM_BUTTON, false) end
            if autoShootStage >= 2 then pressMouseButton(AUTO_SHOOT_FIRE_BUTTON, false) end
            resetAutoShoot()
        end
    end
end)

-- ============ FLY ANIMATION ============
local flyAnimSaved = nil
local flyAnimActive = false

local function getMotor(char, name)
    local root = char:FindFirstChild("HumanoidRootPart")
    if not root then return nil end
    local m = root:FindFirstChild(name)
    if m and m:IsA("Motor6D") then return m end
    local torso = char:FindFirstChild("Torso") or char:FindFirstChild("UpperTorso")
    if torso then
        local m2 = torso:FindFirstChild(name)
        if m2 and m2:IsA("Motor6D") then return m2 end
    end
    return nil
end

local function saveFlyAnim(char)
    if flyAnimSaved then return end
    flyAnimSaved = {}
    local names = {
        "Right Shoulder", "Left Shoulder", "Right Hip", "Left Hip", "Neck",
        "RightUpperArm", "LeftUpperArm", "RightUpperLeg", "LeftUpperLeg",
        "Waist", "Root",
    }
    for _, n in ipairs(names) do
        local m = getMotor(char, n)
        if m then
            flyAnimSaved[n] = { motor = m, c0 = m.C0, c1 = m.C1 }
        end
    end
end

local function restoreFlyAnim()
    if not flyAnimSaved then return end
    for _, data in pairs(flyAnimSaved) do
        if data.motor and data.motor.Parent then
            pcall(function()
                data.motor.C0 = data.c0
                data.motor.C1 = data.c1
            end)
        end
    end
    flyAnimSaved = nil
    flyAnimActive = false
end

local function applyFlyAnim(char)
    if not char then return end
    saveFlyAnim(char)
    if not flyAnimSaved then return end

    local function setMotor(name, cf)
        local data = flyAnimSaved[name]
        if data and data.motor and data.motor.Parent then
            pcall(function() data.motor.C0 = cf end)
        end
    end

    setMotor("Right Shoulder", CFrame.new(0, 0, 0) * CFrame.Angles(math.rad(-10), 0, math.rad(-80)))
    setMotor("Left Shoulder",  CFrame.new(0, 0, 0) * CFrame.Angles(math.rad(-10), 0, math.rad(80)))
    setMotor("RightUpperArm",  CFrame.new(0, 0, 0) * CFrame.Angles(math.rad(-10), 0, math.rad(-80)))
    setMotor("LeftUpperArm",   CFrame.new(0, 0, 0) * CFrame.Angles(math.rad(-10), 0, math.rad(80)))

    setMotor("Right Hip", CFrame.new(0, 0, 0) * CFrame.Angles(0, 0, math.rad(-4)))
    setMotor("Left Hip",  CFrame.new(0, 0, 0) * CFrame.Angles(0, 0, math.rad(4)))
    setMotor("RightUpperLeg", CFrame.new(0, 0, 0) * CFrame.Angles(0, 0, math.rad(-4)))
    setMotor("LeftUpperLeg",  CFrame.new(0, 0, 0) * CFrame.Angles(0, 0, math.rad(4)))

    setMotor("Neck", CFrame.new(0, 0, 0) * CFrame.Angles(math.rad(10), 0, 0))
    setMotor("Waist", CFrame.new(0, 0, 0) * CFrame.Angles(math.rad(-5), 0, 0))

    flyAnimActive = true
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

    if alignOri then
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
        applyFlyAnim(player.Character)
        setStatus("Fly ON • speed " .. flySpeed)
    else
        cleanupPhysics()
        unbindFlyControls()
        restoreFlyAnim()
        humanoid.PlatformStand = false
        root.AssemblyAngularVelocity = Vector3.zero
        setStatus("Fly OFF")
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

-- ============ TORNADO ============
local function isTornadoPartSafe(part)
    if not part or not part.Parent or not part:IsA("BasePart") then return false end
    if part.Anchored then return false end
    local char = player.Character
    if char and part:IsDescendantOf(char) then return false end
    if part.Parent:FindFirstChildOfClass("Humanoid") then return false end
    if part.Name:lower() == "handle" then return false end
    return true
end

local function isPartGrounded(part)
    local cache = tornadoGrounded[part]
    local now = tick()
    if cache and (now - cache.t) < 0.25 then return cache.v end
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    local excl = { part }
    local char = player.Character
    if char then table.insert(excl, char) end
    params.FilterDescendantsInstances = excl
    local result = workspace:Raycast(part.Position, Vector3.new(0, -(part.Size.Y / 2 + 0.6), 0), params)
    local val = (result ~= nil)
    tornadoGrounded[part] = { v = val, t = now }
    return val
end

local function clearPartMovers(part)
    for _, v in ipairs(part:GetDescendants()) do
        if v:IsA("BodyAngularVelocity") or v:IsA("BodyForce") or v:IsA("BodyGyro") or
           v:IsA("BodyPosition") or v:IsA("BodyThrust") or v:IsA("BodyVelocity") or
           v:IsA("RocketPropulsion") or v:IsA("Attachment") or v:IsA("AlignPosition") or
           v:IsA("Torque") then
            pcall(function() v:Destroy() end)
        end
    end
end

local function destroyTornado()
    for _, t in ipairs(tornadoParts) do
        local p = t.part
        if p and p.Parent then
            pcall(function()
                p.CanCollide = t.oldCanCollide
                p.Anchored = t.oldAnchored
                p.AssemblyLinearVelocity = Vector3.zero
                p.AssemblyAngularVelocity = Vector3.zero
                p.Color = t.oldColor
            end)
        end
    end
    tornadoParts = {}
    tornadoOrigin = nil
    table.clear(tornadoGrounded)
end

local function addTornadoPart(part)
    if #tornadoParts >= tornadoMaxParts then return end
    if not isTornadoPartSafe(part) then return end
    for _, t in ipairs(tornadoParts) do
        if t.part == part then return end
    end

    table.insert(tornadoParts, {
        part = part,
        angle = math.random() * math.pi * 2,
        radius = tornadoRadius * (0.4 + math.random() * 0.6),
        height = math.random() * tornadoHeight,
        spin = tornadoSpin * (0.5 + math.random() * 0.5),
        speed = tornadoSpeed * (0.7 + math.random() * 0.6),
        oldCanCollide = part.CanCollide,
        oldAnchored = part.Anchored,
        oldColor = part.Color,
    })
    clearPartMovers(part)
    part.CanCollide = false
    part.Color = BLACK
    part.Material = Enum.Material.SmoothPlastic
end

local function startTornado()
    local root = getRoot()
    if not root then
        setStatus("Tornado: нет персонажа")
        return
    end
    tornadoOrigin = root.Position - Vector3.new(0, 2, 0)
    for _, v in ipairs(workspace:GetDescendants()) do
        if #tornadoParts >= tornadoMaxParts then break end
        if v:IsA("BasePart") then addTornadoPart(v) end
    end
    setStatus("Tornado ON • " .. #tornadoParts .. " блоков")
end

local function setTornado(state)
    tornadoOn = state
    tornadoApi.set(state)
    if tornadoOn then
        startTornado()
    else
        destroyTornado()
        setStatus("Tornado OFF")
    end
    saveCfg()
end

workspace.DescendantAdded:Connect(function(child)
    if tornadoOn and child:IsA("BasePart") then addTornadoPart(child) end
end)

RunService.Heartbeat:Connect(function(dt)
    if not tornadoOn then return end
    local root = getRoot()
    if not root then return end

    tornadoOrigin = tornadoOrigin and tornadoOrigin:Lerp(root.Position - Vector3.new(0, 2, 0), math.min(1, dt * 6))
        or (root.Position - Vector3.new(0, 2, 0))

    for _, t in ipairs(tornadoParts) do
        local p = t.part
        if p and p.Parent and not p.Anchored then
            if not isPartGrounded(p) then
                t.angle += math.rad(t.spin) * dt * 0.6
                local r = t.radius + math.sin(tick() * 1.5 + t.angle) * 1.5
                local h = t.height + math.sin(tick() * 2 + t.angle) * 1.2
                local targetPos = tornadoOrigin + Vector3.new(
                    math.cos(t.angle) * r, h, math.sin(t.angle) * r
                )
                local delta = targetPos - p.Position
                p.AssemblyLinearVelocity = delta * (8 * t.speed)
                p.AssemblyAngularVelocity = Vector3.new(t.spin * 0.01, t.spin * 0.02, t.spin * 0.01)
            end
        end
    end
end)

-- ============ FEATURE SWITCHER ============
local featureState = {
    Fly = false, Noclip = false, Speed = false, InfJump = false,
    TFling = false, Tornado = false, Aimbot = false,
    SilentAim = false, TriggerBot = false,
}
local featureSetter = {}

local function toggleFeature(name)
    local setter = featureSetter[name]
    if setter then setter(not featureState[name]) end
end

featureSetter.Fly = function(s) setFlying(s) featureState.Fly = s end
featureSetter.Noclip = function(s) setNoclip(s) featureState.Noclip = s end
featureSetter.Speed = function(s) setSpeedHack(s) featureState.Speed = s end
featureSetter.InfJump = function(s) setInfJump(s) featureState.InfJump = s end
featureSetter.Tornado = function(s) setTornado(s) featureState.Tornado = s end
featureSetter.Aimbot = function(s)
    aimbotOn = s
    featureState.Aimbot = s
    aimApi.set(s)
    setStatus(s and "Aimbot ON (U) • FOV " .. AIMBOT_FOV or "Aimbot OFF")
    saveCfg()
end
featureSetter.SilentAim = function(s)
    featureState.SilentAim = s
    setSilentAim(s)
end
featureSetter.TriggerBot = function(s)
    triggerBotOn = s
    featureState.TriggerBot = s
    triggerApi.set(s)
    setStatus(s and "Trigger Bot ON (G)" or "Trigger Bot OFF")
    saveCfg()
end

flyApi.clicked(function() toggleFeature("Fly") end)
noclipApi.clicked(function() toggleFeature("Noclip") end)
hackApi.clicked(function() toggleFeature("Speed") end)
infApi.clicked(function() toggleFeature("InfJump") end)
tfApi.clicked(function() doTargetFling(getAimedPlayer() or getNearestPlayer()) end)
tornadoApi.clicked(function() toggleFeature("Tornado") end)
aimApi.clicked(function() toggleFeature("Aimbot") end)
silentApi.clicked(function() toggleFeature("SilentAim") end)
triggerApi.clicked(function() toggleFeature("TriggerBot") end)

aimCircleApi.clicked(function()
    SHOW_FOV_CIRCLE = not SHOW_FOV_CIRCLE
    aimCircleApi.set(SHOW_FOV_CIRCLE)
    setStatus(SHOW_FOV_CIRCLE and "Круг FOV ON" or "Круг FOV OFF")
    saveCfg()
end)

aimNpcApi.clicked(function()
    AIM_AT_NPC = not AIM_AT_NPC
    aimNpcApi.set(AIM_AT_NPC)
    setStatus(AIM_AT_NPC and "Аим на NPC ON" or "Аим на NPC OFF")
    saveCfg()
end)

autoShootApi.clicked(function()
    AUTO_SHOOT = not AUTO_SHOOT
    autoShootApi.set(AUTO_SHOOT)
    setStatus(AUTO_SHOOT and "Auto Shoot ON" or "Auto Shoot OFF")
    saveCfg()
end)

autoLosApi.clicked(function()
    AUTO_SHOOT_CHECK_LOS = not AUTO_SHOOT_CHECK_LOS
    autoLosApi.set(AUTO_SHOOT_CHECK_LOS)
    setStatus(AUTO_SHOOT_CHECK_LOS and "Проверка LOS ON" or "Проверка LOS OFF")
    saveCfg()
end)

autoLosCamApi.clicked(function()
    AUTO_SHOOT_LOS_FROM_CAMERA = not AUTO_SHOOT_LOS_FROM_CAMERA
    autoLosCamApi.set(AUTO_SHOOT_LOS_FROM_CAMERA)
    setStatus(AUTO_SHOOT_LOS_FROM_CAMERA and "LOS от камеры" or "LOS от персонажа")
    saveCfg()
end)

-- ============ KEYBINDS ============
UserInputService.InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.KeyCode == AIMBOT_KEY then toggleFeature("Aimbot") end
    if input.KeyCode == SILENT_KEY then toggleFeature("SilentAim") end
    if input.KeyCode == TRIGGER_KEY then toggleFeature("TriggerBot") end
end)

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

aimFovRow.OnApply(function(text, box)
    local v = tonumber(text)
    if v and v >= 20 then AIMBOT_FOV = math.clamp(math.floor(v), 20, 400) end
    box.Text = tostring(AIMBOT_FOV)
    saveCfg()
end)

aimSmoothRow.OnApply(function(text, box)
    local v = tonumber(text)
    if v and v >= 0.05 then AIMBOT_SMOOTH = math.clamp(v, 0.05, 1) end
    box.Text = tostring(AIMBOT_SMOOTH)
    saveCfg()
end)

aimDistRow.OnApply(function(text, box)
    local v = tonumber(text)
    if v and v >= 50 then AIMBOT_MAX_DIST = math.clamp(math.floor(v), 50, 2000) end
    box.Text = tostring(AIMBOT_MAX_DIST)
    saveCfg()
end)

silentFovRow.OnApply(function(text, box)
    local v = tonumber(text)
    if v and v >= 20 then SILENT_FOV = math.clamp(math.floor(v), 20, 400) end
    box.Text = tostring(SILENT_FOV)
    saveCfg()
end)

silentDistRow.OnApply(function(text, box)
    local v = tonumber(text)
    if v and v >= 50 then SILENT_MAX_DIST = math.clamp(math.floor(v), 50, 2000) end
    box.Text = tostring(SILENT_MAX_DIST)
    saveCfg()
end)

triggerDelayRow.OnApply(function(text, box)
    local v = tonumber(text)
    if v and v >= 0.01 then TRIGGER_DELAY = math.clamp(v, 0.01, 1) end
    box.Text = tostring(TRIGGER_DELAY)
    saveCfg()
end)

autoDelayRow.OnApply(function(text, box)
    local v = tonumber(text)
    if v and v >= 0.01 then AUTO_SHOOT_DELAY = math.clamp(v, 0.01, 1) end
    box.Text = tostring(AUTO_SHOOT_DELAY)
    saveCfg()
end)

trRadRow.OnApply(function(text, box)
    local v = tonumber(text)
    if v and v >= 5 then tornadoRadius = math.clamp(math.floor(v), 5, 80) end
    box.Text = tostring(tornadoRadius)
    if tornadoOn then destroyTornado() startTornado() end
    saveCfg()
end)

trHeightRow.OnApply(function(text, box)
    local v = tonumber(text)
    if v and v >= 10 then tornadoHeight = math.clamp(math.floor(v), 10, 150) end
    box.Text = tostring(tornadoHeight)
    if tornadoOn then destroyTornado() startTornado() end
    saveCfg()
end)

trSpeedRow.OnApply(function(text, box)
    local v = tonumber(text)
    if v and v > 0 then tornadoSpeed = math.clamp(v, 0.2, 8) end
    box.Text = tostring(tornadoSpeed)
    saveCfg()
end)

trSpinRow.OnApply(function(text, box)
    local v = tonumber(text)
    if v and v >= 20 then tornadoSpin = math.clamp(math.floor(v), 20, 600) end
    box.Text = tostring(tornadoSpin)
    saveCfg()
end)

trCountRow.OnApply(function(text, box)
    local v = tonumber(text)
    if v and v >= 10 then tornadoMaxParts = math.clamp(math.floor(v), 10, 200) end
    box.Text = tostring(tornadoMaxParts)
    if tornadoOn then destroyTornado() startTornado() end
    saveCfg()
end)

-- ============ ESP ============
local function createHighlight(plr)
    if Anti.Highlights[plr] then return end
    local char = plr.Character
    if not char then return end
    local hl = Instance.new("Highlight")
    hl.FillColor = BLACK
    hl.FillTransparency = 0.55
    hl.OutlineColor = BLACK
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

-- ============ TRACERS ============
local tracerContainer = Instance.new("Frame")
tracerContainer.Size = UDim2.new(1, 0, 1, 0)
tracerContainer.BackgroundTransparency = 1
tracerContainer.Parent = screenGui

local function createTracer(plr)
    if Anti.TracerFrames[plr] then return Anti.TracerFrames[plr] end
    local line = Instance.new("Frame")
    line.BackgroundColor3 = BLACK
    line.BorderSizePixel = 0
    line.AnchorPoint = Vector2.new(0.5, 0.5)
    line.BackgroundTransparency = 0.1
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
        if p ~= player and p.Character then
            local targetPart = p.Character:FindFirstChild("HumanoidRootPart")
                or p.Character:FindFirstChild("Head")
            if targetPart then
                local pos, onScreen = cam:WorldToViewportPoint(targetPart.Position)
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

-- ============ ANTI-FLING ============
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
    return score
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

antiApi.clicked(function()
    Anti.AntiFling = not Anti.AntiFling
    antiApi.set(Anti.AntiFling)
    setStatus(Anti.AntiFling and "Anti-Fling ON" or "Anti-Fling OFF")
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

antiApi.set(true)
espApi.set(true)
trcApi.set(true)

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
            Anti.FlingerMark[attacker] = tick()
            Anti.LastAttacker = attacker
        end
        teleportBack()
    end
end)

-- ============ TOP INFO BAR ============
do
    local infoBar = Instance.new("Frame")
    infoBar.AnchorPoint = Vector2.new(0.5, 0)
    infoBar.Position = UDim2.new(0.5, 0, 0, 5)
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
    restoreFlyAnim()
    flying, noclipOn, speedHackOn, infJumpOn, targetFlingOn = false, false, false, false, false
    featureState.Fly, featureState.Noclip, featureState.Speed, featureState.InfJump, featureState.TFling = false, false, false, false, false
    flyApi.set(false)
    noclipApi.set(false)
    hackApi.set(false)
    infApi.set(false)
    tfApi.set(false)
    if tornadoOn then
        task.wait(0.5)
        destroyTornado()
        startTornado()
    end
    setStatus("Респавн • защита активна")
    task.wait(1)
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if hrp then Anti.SafePos = hrp.Position end
end)

Players.PlayerRemoving:Connect(function(plr)
    removeHighlight(plr)
    removeTracer(plr)
    Anti.FlingerMark[plr] = nil
    Anti.Scores[plr] = nil
    Anti.VelHistory[plr] = nil
    tracerTargets[plr] = nil
    if Anti.LastAttacker == plr then Anti.LastAttacker = nil end
end)

-- ============ APPLY SAVED ============
do
    speedRow.box.Text = tostring(flySpeed)
    wsRow.box.Text = tostring(SPEED_MULT)
    aimFovRow.box.Text = tostring(AIMBOT_FOV)
    aimSmoothRow.box.Text = tostring(AIMBOT_SMOOTH)
    aimDistRow.box.Text = tostring(AIMBOT_MAX_DIST)
    silentFovRow.box.Text = tostring(SILENT_FOV)
    silentDistRow.box.Text = tostring(SILENT_MAX_DIST)
    triggerDelayRow.box.Text = tostring(TRIGGER_DELAY)
    autoDelayRow.box.Text = tostring(AUTO_SHOOT_DELAY)
    trRadRow.box.Text = tostring(tornadoRadius)
    trHeightRow.box.Text = tostring(tornadoHeight)
    trSpeedRow.box.Text = tostring(tornadoSpeed)
    trSpinRow.box.Text = tostring(tornadoSpin)
    trCountRow.box.Text = tostring(tornadoMaxParts)
    refreshIgnoreBox()
    aimCircleApi.set(SHOW_FOV_CIRCLE)
    aimNpcApi.set(AIM_AT_NPC)
    autoShootApi.set(AUTO_SHOOT)
    autoLosApi.set(AUTO_SHOOT_CHECK_LOS)
    autoLosCamApi.set(AUTO_SHOOT_LOS_FROM_CAMERA)
    autoAimBtnPicker.set(AUTO_SHOOT_AIM_BUTTON)
    autoFireBtnPicker.set(AUTO_SHOOT_FIRE_BUTTON)

    if type(savedStates) == "table" then
        if savedStates.Anti == false then Anti.AntiFling = false antiApi.set(false) end
        if savedStates.ESP == false then Anti.ESP = false espApi.set(false) end
        if savedStates.Tracers == false then Anti.Tracers = false trcApi.set(false) end
        task.delay(2, function()
            pcall(function()
                if savedStates.InfJump then setInfJump(true) end
                if savedStates.Noclip then setNoclip(true) end
                if savedStates.Speed then setSpeedHack(true) end
                if savedStates.Tornado then setTornado(true) end
                if savedStates.Aimbot then toggleFeature("Aimbot") end
                if savedStates.SilentAim then toggleFeature("SilentAim") end
                if savedStates.TriggerBot then toggleFeature("TriggerBot") end
            end)
        end)
    end
    setStatus("Настройки загружены")
end

print("[AGONY v16] + Аим на NPC | Y — Silent | G — Trigger | U — Aimbot | T — Tornado | конфиг: " .. CFG_FILE)