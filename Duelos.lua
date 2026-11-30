--[[
    ASSASSIN HUB v2.0  -  Duelo de Asesinos  [MOVIL / iOS]
    Aimbot a cabeza con linea de vision + ESP rojo + UI tactil roja
    Botones grandes, FOV proporcional a pantalla, sin dependencia de teclado.

    iOS:
      1. Instala Delta iOS (IPA por sideload / direct install) y su key
      2. Repo publico con assassin.lua y version.txt (ej: 2.1)
      3. Raw de assassin.lua -> en Delta: loadstring(game:HttpGet("URL"))()

    Al actualizar: sube VERSION y version.txt. Anade ?v=3 a la URL del loader.
--]]

local VERSION = 2.0
local VERSION_URL = "https://raw.githubusercontent.com/TU_USUARIO/TU_REPO/main/version.txt"

-- ================== CONFIG ==================
local Config = {
    AimFOVScale = 0.28,   -- radio del FOV como fraccion de la ALTURA de pantalla
    AimSmooth   = 0.40,   -- 1 = instantaneo, 0.3 = suave (recomendado movil)
    MaxDistance = 700,
    ESPColor    = Color3.fromRGB(255, 25, 25),
}
-- ============================================

if getgenv then
    if type(getgenv().AssassinHubCleanup) == "function" then
        pcall(getgenv().AssassinHubCleanup)
    end
end
if game:GetService("Players").LocalPlayer then
    local pg = game:GetService("Players").LocalPlayer:FindFirstChild("PlayerGui")
    if pg and pg:FindFirstChild("AssassinHub") then pg.AssassinHub:Destroy() end
end

local ok, err = pcall(function()

local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace        = game:GetService("Workspace")
local LocalPlayer      = Players.LocalPlayer
local PlayerGui        = LocalPlayer:WaitForChild("PlayerGui")

local camera = Workspace.CurrentCamera
local Connections = {}

local function bind(signal, fn)
    local c = signal:Connect(fn)
    table.insert(Connections, c)
    return c
end

bind(Workspace:GetPropertyChangedSignal("CurrentCamera"), function()
    if Workspace.CurrentCamera then camera = Workspace.CurrentCamera end
end)

local aimbotOn, espOn = false, true
local currentTarget = nil

local function getFOV()
    if not camera then return 200 end
    return camera.ViewportSize.Y * Config.AimFOVScale
end

-- ================== UI ==================
local gui = Instance.new("ScreenGui")
gui.Name = "AssassinHub"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 99
gui.Parent = PlayerGui

local function new(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    o.Parent = parent
    return o
end

local W = 208
local main = new("Frame", {
    Size = UDim2.fromOffset(W, 178),
    Position = UDim2.new(0, 12, 0, 72),
    BackgroundColor3 = Color3.fromRGB(18, 10, 10),
    BorderSizePixel = 0,
}, gui)
new("UICorner", { CornerRadius = UDim.new(0, 10) }, main)
new("UIStroke", { Color = Config.ESPColor, Thickness = 2 }, main)

local bar = new("Frame", {
    Size = UDim2.fromOffset(W, 34),
    BackgroundColor3 = Color3.fromRGB(120, 12, 12),
    BorderSizePixel = 0,
}, main)
new("UICorner", { CornerRadius = UDim.new(0, 10) }, bar)

new("TextLabel", {
    Size = UDim2.new(1, -60, 1, 0),
    Position = UDim2.fromOffset(12, 0),
    BackgroundTransparency = 1,
    Text = "ASSASSIN HUB",
    TextColor3 = Color3.fromRGB(255, 255, 255),
    TextSize = 15,
    Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Left,
}, bar)

local function makeDraggable(frame, handle)
    local dragging, startPos, startFrame
    bind(handle.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            startPos = input.Position
            startFrame = frame.Position
            bind(input.Changed, function()
                if input.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)
    bind(UserInputService.InputChanged, function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch) then
            local d = input.Position - startPos
            frame.Position = UDim2.new(
                startFrame.X.Scale, startFrame.X.Offset + d.X,
                startFrame.Y.Scale, startFrame.Y.Offset + d.Y)
        end
    end)
end
makeDraggable(main, bar)

local function styleButton(btn, state)
    btn.BackgroundColor3 = state and Color3.fromRGB(200, 22, 22) or Color3.fromRGB(45, 12, 12)
    btn.TextColor3 = state and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(150, 150, 150)
end

local function toggleButton(text, y, getter, setter)
    local btn = new("TextButton", {
        Size = UDim2.new(1, -24, 0, 44),
        Position = UDim2.fromOffset(12, y),
        Text = text,
        TextSize = 15,
        Font = Enum.Font.GothamBold,
        BorderSizePixel = 0,
        AutoButtonColor = false,
    }, main)
    new("UICorner", { CornerRadius = UDim.new(0, 8) }, btn)
    styleButton(btn, getter())
    bind(btn.MouseButton1Click, function()
        setter(not getter())
        styleButton(btn, getter())
    end)
    return btn
end

local aimBtn = toggleButton("AIMBOT  OFF", 42, function() return aimbotOn end, function(v)
    aimbotOn = v
    aimBtn.Text = "AIMBOT  " .. (v and "ON" or "OFF")
    if not v then currentTarget = nil end
end)

local espBtn = toggleButton("ESP  ON", 92, function() return espOn end, function(v)
    espOn = v
    espBtn.Text = "ESP  " .. (v and "ON" or "OFF")
end)

new("TextLabel", {
    Size = UDim2.new(1, -24, 0, 20),
    Position = UDim2.fromOffset(12, 146),
    BackgroundTransparency = 1,
    Text = "Arrastra la barra para mover",
    TextColor3 = Color3.fromRGB(140, 140, 140),
    TextSize = 11,
    Font = Enum.Font.Gotham,
    TextXAlignment = Enum.TextXAlignment.Left,
}, main)

local versionLabel = new("TextLabel", {
    Size = UDim2.fromOffset(52, 20),
    Position = UDim2.new(1, -64, 0, 146),
    BackgroundTransparency = 1,
    Text = "v" .. VERSION,
    TextColor3 = Color3.fromRGB(120, 120, 120),
    TextSize = 11,
    Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Right,
}, main)

local pill = new("TextButton", {
    Size = UDim2.fromOffset(84, 34),
    Position = UDim2.new(0, 12, 0, 72),
    BackgroundColor3 = Color3.fromRGB(120, 12, 12),
    Text = "HUB",
    TextColor3 = Color3.fromRGB(255, 255, 255),
    TextSize = 14,
    Font = Enum.Font.GothamBold,
    BorderSizePixel = 0,
    Visible = false,
}, gui)
new("UICorner", { CornerRadius = UDim.new(0, 8) }, pill)
new("UIStroke", { Color = Config.ESPColor, Thickness = 2 }, pill)
makeDraggable(pill, pill)

bind(new("TextButton", {
    Size = UDim2.fromOffset(34, 26),
    Position = UDim2.new(1, -40, 0, 4),
    BackgroundColor3 = Color3.fromRGB(80, 8, 8),
    Text = "-",
    TextColor3 = Color3.fromRGB(255, 255, 255),
    TextSize = 18,
    Font = Enum.Font.GothamBold,
    BorderSizePixel = 0,
}, bar).MouseButton1Click, function()
    pill.Position = main.Position
    main.Visible = false
    pill.Visible = true
end)

bind(pill.MouseButton1Click, function()
    main.Position = pill.Position
    pill.Visible = false
    main.Visible = true
end)

local fovCircle = new("Frame", {
    Position = UDim2.fromScale(0.5, 0.5),
    AnchorPoint = Vector2.new(0.5, 0.5),
    BackgroundTransparency = 1,
    Visible = false,
}, gui)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, fovCircle)
new("UIStroke", { Color = Config.ESPColor, Thickness = 1.5, Transparency = 0.55 }, fovCircle)

-- ================== VERSION ==================
local function toNumber(v)
    local maj, min = tostring(v):match("(%d+)%.(%d+)")
    if not maj then return tonumber(v) or 0 end
    return tonumber(maj) * 1000 + tonumber(min)
end

task.spawn(function()
    local success, remote = pcall(function() return game:HttpGet(VERSION_URL, true) end)
    if not success or not remote then
        warn("[Assassin Hub] sin conexion al repo para comprobar version.")
        return
    end
    local clean = remote:gsub("%s", "")
    if clean == "" then return end
    if toNumber(clean) > toNumber(VERSION) then
        versionLabel.Text = "v" .. VERSION .. ">" .. clean
        versionLabel.TextColor3 = Color3.fromRGB(255, 200, 40)
        warn(("[Assassin Hub] NUEVA VERSION v%s. Tienes v%s."):format(clean, VERSION))
    else
        versionLabel.Text = "v" .. VERSION .. " ok"
        versionLabel.TextColor3 = Color3.fromRGB(80, 200, 120)
    end
end)

-- ================== ESP ==================
local espFolder = new("Folder", { Name = "ESP" }, PlayerGui)
local espData = {}

local function removeESP(plr)
    local d = espData[plr]
    if d then
        if d.highlight then d.highlight:Destroy() end
        if d.billboard then d.billboard:Destroy() end
        espData[plr] = nil
    end
end

local function buildESP(plr)
    if plr == LocalPlayer then return end
    removeESP(plr)
    local char = plr.Character
    if not char then return end
    local head = char:FindFirstChild("Head")
    if not head then return end

    local hl = new("Highlight", {
        Name = "AssassinESP",
        Adornee = char,
        DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
        FillColor = Config.ESPColor,
        FillTransparency = 0.72,
        OutlineColor = Config.ESPColor,
        OutlineTransparency = 0,
    }, char)

    local bb = new("BillboardGui", {
        Name = "AssassinESPText",
        Adornee = head,
        AlwaysOnTop = true,
        Size = UDim2.fromOffset(240, 40),
        StudsOffsetWorldSpace = Vector3.new(0, 1.7, 0),
        MaxDistance = Config.MaxDistance,
    }, espFolder)

    local txt = new("TextLabel", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = plr.Name,
        TextColor3 = Config.ESPColor,
        TextSize = 15,
        Font = Enum.Font.GothamBold,
        TextStrokeTransparency = 0,
        TextStrokeColor3 = Color3.fromRGB(0, 0, 0),
    }, bb)
    new("UIStroke", { Color = Color3.fromRGB(0, 0, 0), Thickness = 2 }, txt)

    espData[plr] = { highlight = hl, billboard = bb, text = txt }
end

local function hookPlayer(p)
    if p == LocalPlayer then return end
    bind(p.CharacterAdded, function()
        task.wait(0.6)
        if espOn then buildESP(p) end
    end)
end

for _, p in ipairs(Players:GetPlayers()) do
    buildESP(p)
    hookPlayer(p)
end
bind(Players.PlayerAdded, hookPlayer)
bind(Players.PlayerRemoving, removeESP)

-- ================== VISIBILIDAD ==================
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = true

local function isVisible(part)
    local char = LocalPlayer.Character
    local targetChar = part.Parent
    if not char or not targetChar or not camera then return false end
    local origin = camera.CFrame.Position
    local delta = part.Position - origin
    rayParams.FilterDescendantsInstances = { char, targetChar }
    local hit = Workspace:Raycast(origin, delta, rayParams)
    if not hit then return true end
    return (hit.Position - origin).Magnitude >= delta.Magnitude - 1.5
end

-- ================== OBJETIVO ==================
local function getTarget()
    if not LocalPlayer.Character or not camera then return nil end
    local center = camera.ViewportSize / 2
    local best, bestDist = nil, getFOV()

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then
            local char = plr.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            local head = char and char:FindFirstChild("Head")
            if head and hum and hum.Health > 0 then
                local dist = (camera.CFrame.Position - head.Position).Magnitude
                if dist <= Config.MaxDistance then
                    local screen, onScreen = camera:WorldToViewportPoint(head.Position)
                    if onScreen and screen.Z > 0 then
                        local delta = (Vector2.new(screen.X, screen.Y) - center).Magnitude
                        if delta < bestDist and isVisible(head) then
                            best, bestDist = head, delta
                        end
                    end
                end
            end
        end
    end
    return best
end

-- ================== LOOP ==================
bind(RunService.RenderStepped, function(dt)
    if aimbotOn then
        local fov = getFOV()
        fovCircle.Size = UDim2.fromOffset(fov * 2, fov * 2)
        fovCircle.Visible = true
    else
        fovCircle.Visible = false
    end

    if espOn then
        for plr, d in pairs(espData) do
            local char = plr.Character
            local head = char and char:FindFirstChild("Head")
            if not head or not d.highlight.Parent then
                removeESP(plr)
            else
                local dist = math.floor((camera.CFrame.Position - head.Position).Magnitude)
                d.text.Text = string.format("%s [%dm]", plr.Name, dist)
            end
        end
    end

    if not aimbotOn or not LocalPlayer.Character then
        currentTarget = nil
        return
    end

    currentTarget = getTarget()
    if currentTarget then
        local goal = CFrame.lookAt(camera.CFrame.Position, currentTarget.Position)
        local alpha = 1 - (1 - Config.AimSmooth) ^ (dt * 60)
        camera.CFrame = camera.CFrame:Lerp(goal, math.clamp(alpha, 0, 1))
    end
end)

-- ================== CLEANUP ==================
local function cleanup()
    for _, c in ipairs(Connections) do
        pcall(function() c:Disconnect() end)
    end
    table.clear(Connections)
    for plr in pairs(espData) do
        pcall(removeESP, plr)
    end
    pcall(function() gui:Destroy() end)
end

if getgenv then
    getgenv().AssassinHubCleanup = cleanup
end

end)

if not ok then
    warn("[Assassin Hub] error: " .. tostring(err))
end
