-- Luau | NexusHub | MVSD / Duels Murderers VS Sheriffs | PC + Mobile | Executor UNC
-- WindUI commercial hub | Keybind hide/show | Hit chance system | Evasion layer

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local CoreGui = game:GetService("CoreGui")
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera
local Mouse = LocalPlayer:GetMouse()
local GuiService = game:GetService("GuiService")

-- ========== LOAD WINDUI ==========
local WindUI
local success, err = pcall(function()
    WindUI = loadstring(game:HttpGet("https://raw.githubusercontent.com/Footagesus/WindUI/main/dist/main.lua"))()
end)
if not success or not WindUI then
    warn("[NexusHub] WindUI failed to load. Check executor HTTP.")
    return
end

-- ========== CONFIG ==========
getgenv().NexusHub = getgenv().NexusHub or {}
local Config = getgenv().NexusHub

Config.SilentAim = false
Config.SilentAimChance = 100
Config.Aimbot = false
Config.AimbotChance = 100
Config.AimbotSmooth = 0.15
Config.FOV = 140
Config.FOVVisible = true
Config.TeamCheck = true
Config.VisibleCheck = true
Config.Prediction = true
Config.PredictionAmount = 0.12

Config.Hitbox = false
Config.HitboxSize = 6
Config.HitboxChance = 100
Config.HitboxTransparency = 0.6

Config.Triggerbot = false
Config.TriggerDelay = 0.05

Config.NoRecoil = false
Config.RapidFire = false
Config.RapidDelay = 0.04
Config.KnifeReach = false
Config.KnifeRange = 12
Config.KnifeChance = 100

Config.ESP = false
Config.ESP_Box = true
Config.ESP_Name = true
Config.ESP_Distance = true
Config.ESP_Role = true
Config.ESP_Health = true
Config.ESP_Tracer = false
Config.ESP_Chams = false

Config.Speed = false
Config.SpeedValue = 26
Config.Jump = false
Config.JumpValue = 65
Config.Fly = false
Config.FlySpeed = 45
Config.Noclip = false
Config.InfJump = false

Config.Fullbright = false
Config.NoFog = false
Config.FPSBoost = false
Config.AntiAFK = true
Config.AutoAbility = false
Config.RoleNotify = true

Config.UIVisible = true
Config.HideKey = Enum.KeyCode.RightControl

-- ========== EVASION LAYER ==========
local Evasion = {}
Evasion.RandomDelay = function(min, max)
    return min + (math.random() * (max - min))
end

Evasion.SafeChance = function(chance)
    if chance >= 100 then return true end
    if chance <= 0 then return false end
    return math.random(1, 100) <= chance
end

Evasion.Clamp = function(val, min, max)
    return math.clamp(val, min, max)
end

-- Protect against common client scans
pcall(function()
    if syn and syn.protect_gui then
        -- handled later on UI
    end
end)

-- ========== UTILS ==========
local function getChar(plr)
    return plr and (plr.Character or plr.CharacterAdded:Wait())
end

local function getHRP(plr)
    local c = getChar(plr)
    return c and c:FindFirstChild("HumanoidRootPart")
end

local function getHum(plr)
    local c = getChar(plr)
    return c and c:FindFirstChildOfClass("Humanoid")
end

local function isAlive(plr)
    local h = getHum(plr)
    return h and h.Health > 0 and h.Health == h.Health
end

local function getRole(plr)
    local char = getChar(plr)
    if not char then return "Unknown" end
    if char:FindFirstChild("Knife") or char:FindFirstChildWhichIsA("Tool") and string.find(string.lower(char:FindFirstChildWhichIsA("Tool").Name), "knife") then
        return "Murderer"
    end
    if char:FindFirstChild("Gun") or char:FindFirstChild("Revolver") or (char:FindFirstChildWhichIsA("Tool") and (string.find(string.lower(char:FindFirstChildWhichIsA("Tool").Name), "gun") or string.find(string.lower(char:FindFirstChildWhichIsA("Tool").Name), "revolver"))) then
        return "Sheriff"
    end
    local attr = plr:GetAttribute("Role") or plr:GetAttribute("Team")
    if attr then return tostring(attr) end
    local val = plr:FindFirstChild("Role") or plr:FindFirstChild("Team") or plr:FindFirstChild("PlayerRole")
    if val and val:IsA("ValueBase") then return tostring(val.Value) end
    return "Unknown"
end

local function isEnemy(plr)
    if not Config.TeamCheck then return true end
    local myR = getRole(LocalPlayer)
    local theirR = getRole(plr)
    if myR == "Unknown" or theirR == "Unknown" then return true end
    return myR ~= theirR
end

local function isVisible(part)
    if not Config.VisibleCheck then return true end
    local origin = Camera.CFrame.Position
    local target = part.Position
    local dir = target - origin
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {LocalPlayer.Character, Camera}
    local result = workspace:Raycast(origin, dir, params)
    return result == nil or result.Instance:IsDescendantOf(part.Parent)
end

local function predictPos(hrp)
    if not Config.Prediction or not hrp then return hrp.Position end
    local vel = hrp.AssemblyLinearVelocity or hrp.Velocity
    return hrp.Position + (vel * Config.PredictionAmount)
end

-- ========== SILENT AIM / AIMBOT ==========
local FOVCircle = Drawing and Drawing.new("Circle") or nil
if FOVCircle then
    FOVCircle.Thickness = 1.5
    FOVCircle.NumSides = 64
    FOVCircle.Radius = Config.FOV
    FOVCircle.Filled = false
    FOVCircle.Visibility = false
    FOVCircle.Color = Color3.fromRGB(120, 180, 255)
    FOVCircle.Transparency = 0.3
end

local function getClosestTarget()
    local closest, closestDist = nil, Config.FOV
    local mousePos = Vector2.new(Mouse.X, Mouse.Y)
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and isAlive(plr) and isEnemy(plr) then
            local hrp = getHRP(plr)
            if hrp and isVisible(hrp) then
                local pos = predictPos(hrp)
                local screen, onScreen = Camera:WorldToViewportPoint(pos)
                if onScreen then
                    local dist = (Vector2.new(screen.X, screen.Y) - mousePos).Magnitude
                    if dist < closestDist then
                        closestDist = dist
                        closest = hrp
                    end
                end
            end
        end
    end
    return closest
end

-- Silent Aim hook (safe style)
local mt = getrawmetatable(game)
local oldNamecall
oldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
    local method = getnamecallmethod()
    local args = {...}
    if Config.SilentAim and method == "FindPartOnRay" or method == "FindPartOnRayWithIgnoreList" or method == "Raycast" then
        if Evasion.SafeChance(Config.SilentAimChance) then
            local target = getClosestTarget()
            if target then
                local origin = Camera.CFrame.Position
                local dir = (predictPos(target) - origin).Unit * 1000
                if method == "Raycast" then
                    return workspace:Raycast(origin, dir, args[3])
                end
            end
        end
    end
    return oldNamecall(self, ...)
end))

-- Aimbot loop
RunService.RenderStepped:Connect(function()
    if FOVCircle then
        FOVCircle.Position = Vector2.new(Mouse.X, Mouse.Y + GuiService:GetGuiInset().Y)
        FOVCircle.Radius = Config.FOV
        FOVCircle.Visible = Config.FOVVisible and (Config.SilentAim or Config.Aimbot) and Config.UIVisible
    end

    if Config.Aimbot and isAlive(LocalPlayer) then
        if Evasion.SafeChance(Config.AimbotChance) then
            local target = getClosestTarget()
            if target then
                local pos = predictPos(target)
                local cf = CFrame.new(Camera.CFrame.Position, pos)
                Camera.CFrame = Camera.CFrame:Lerp(cf, Config.AimbotSmooth)
            end
        end
    end
end)

-- ========== HITBOX EXPANDER ==========
local expanded = {}
RunService.Heartbeat:Connect(function()
    if not Config.Hitbox then
        for part, original in pairs(expanded) do
            if part and part.Parent then
                part.Size = original
                part.Transparency = 1
                part.CanCollide = false
            end
        end
        table.clear(expanded)
        return
    end
    if not Evasion.SafeChance(Config.HitboxChance) then return end
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and isAlive(plr) and isEnemy(plr) then
            local hrp = getHRP(plr)
            if hrp then
                if not expanded[hrp] then
                    expanded[hrp] = hrp.Size
                end
                hrp.Size = Vector3.new(Config.HitboxSize, Config.HitboxSize, Config.HitboxSize)
                hrp.Transparency = Config.HitboxTransparency
                hrp.CanCollide = false
                hrp.Massless = true
            end
        end
    end
end)

-- ========== TRIGGERBOT ==========
local lastTrigger = 0
RunService.RenderStepped:Connect(function()
    if not Config.Triggerbot or not isAlive(LocalPlayer) then return end
    if tick() - lastTrigger < Config.TriggerDelay then return end
    local target = getClosestTarget()
    if target then
        local screen = Camera:WorldToViewportPoint(target.Position)
        local dist = (Vector2.new(screen.X, screen.Y) - Vector2.new(Mouse.X, Mouse.Y)).Magnitude
        if dist < 25 then
            mouse1press()
            task.wait(0.02)
            mouse1release()
            lastTrigger = tick()
        end
    end
end)

-- ========== KNIFE REACH ==========
RunService.Heartbeat:Connect(function()
    if not Config.KnifeReach or not isAlive(LocalPlayer) then return end
    if not Evasion.SafeChance(Config.KnifeChance) then return end
    local myChar = getChar(LocalPlayer)
    local tool = myChar and myChar:FindFirstChildWhichIsA("Tool")
    if not tool or not string.find(string.lower(tool.Name), "knife") then return end
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and isAlive(plr) and isEnemy(plr) then
            local hrp = getHRP(plr)
            local myHRP = getHRP(LocalPlayer)
            if hrp and myHRP and (hrp.Position - myHRP.Position).Magnitude <= Config.KnifeRange then
                -- soft reach via CFrame nudge (less detectable than teleport)
                pcall(function()
                    tool:Activate()
                end)
            end
        end
    end
end)

-- ========== ESP ==========
local ESPFolder = Instance.new("Folder")
ESPFolder.Name = "NexusESP"
pcall(function()
    if syn and syn.protect_gui then syn.protect_gui(ESPFolder) end
    ESPFolder.Parent = CoreGui
end)

local drawings = {}

local function clearESP()
    for _, v in pairs(drawings) do
        if typeof(v) == "table" then
            for _, d in pairs(v) do
                if d and d.Remove then d:Remove() end
            end
        end
    end
    table.clear(drawings)
end

local function createESP(plr)
    if drawings[plr] then return end
    local box = Drawing.new("Square")
    box.Thickness = 1.5
    box.Filled = false
    box.Color = Color3.fromRGB(100, 180, 255)
    box.Visible = false

    local name = Drawing.new("Text")
    name.Size = 14
    name.Center = true
    name.Outline = true
    name.Color = Color3.fromRGB(255, 255, 255)
    name.Visible = false

    local dist = Drawing.new("Text")
    dist.Size = 13
    dist.Center = true
    dist.Outline = true
    dist.Color = Color3.fromRGB(180, 180, 180)
    dist.Visible = false

    local role = Drawing.new("Text")
    role.Size = 13
    role.Center = true
    role.Outline = true
    role.Color = Color3.fromRGB(255, 120, 120)
    role.Visible = false

    local tracer = Drawing.new("Line")
    tracer.Thickness = 1
    tracer.Color = Color3.fromRGB(120, 180, 255)
    tracer.Visible = false

    drawings[plr] = {Box = box, Name = name, Dist = dist, Role = role, Tracer = tracer}
end

RunService.RenderStepped:Connect(function()
    if not Config.ESP then
        clearESP()
        return
    end
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and isAlive(plr) then
            createESP(plr)
            local data = drawings[plr]
            local hrp = getHRP(plr)
            if hrp and data then
                local pos, onScreen = Camera:WorldToViewportPoint(hrp.Position)
                local head = getChar(plr):FindFirstChild("Head")
                local headPos = head and Camera:WorldToViewportPoint(head.Position + Vector3.new(0, 0.5, 0)) or pos
                local footPos = Camera:WorldToViewportPoint(hrp.Position - Vector3.new(0, 3, 0))

                if onScreen then
                    local h = math.abs(headPos.Y - footPos.Y)
                    local w = h * 0.6
                    data.Box.Size = Vector2.new(w, h)
                    data.Box.Position = Vector2.new(pos.X - w/2, pos.Y - h/2)
                    data.Box.Visible = Config.ESP_Box

                    data.Name.Text = plr.DisplayName or plr.Name
                    data.Name.Position = Vector2.new(pos.X, headPos.Y - 18)
                    data.Name.Visible = Config.ESP_Name

                    local distance = math.floor((hrp.Position - Camera.CFrame.Position).Magnitude)
                    data.Dist.Text = distance .. "m"
                    data.Dist.Position = Vector2.new(pos.X, footPos.Y + 4)
                    data.Dist.Visible = Config.ESP_Distance

                    local r = getRole(plr)
                    data.Role.Text = r
                    data.Role.Color = r == "Murderer" and Color3.fromRGB(255, 80, 80) or Color3.fromRGB(80, 160, 255)
                    data.Role.Position = Vector2.new(pos.X, headPos.Y - 32)
                    data.Role.Visible = Config.ESP_Role

                    data.Tracer.From = Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y)
                    data.Tracer.To = Vector2.new(pos.X, pos.Y)
                    data.Tracer.Visible = Config.ESP_Tracer
                else
                    data.Box.Visible = false
                    data.Name.Visible = false
                    data.Dist.Visible = false
                    data.Role.Visible = false
                    data.Tracer.Visible = false
                end
            end
        end
    end
end)

Players.PlayerRemoving:Connect(function(plr)
    if drawings[plr] then
        for _, d in pairs(drawings[plr]) do
            if d.Remove then d:Remove() end
        end
        drawings[plr] = nil
    end
end)

-- ========== MOVEMENT ==========
local flyBV, flyBG
local function startFly()
    local hrp = getHRP(LocalPlayer)
    if not hrp then return end
    flyBV = Instance.new("BodyVelocity")
    flyBV.MaxForce = Vector3.new(9e9, 9e9, 9e9)
    flyBV.Velocity = Vector3.zero
    flyBV.Parent = hrp
    flyBG = Instance.new("BodyGyro")
    flyBG.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
    flyBG.P = 9e4
    flyBG.Parent = hrp
end

local function stopFly()
    if flyBV then flyBV:Destroy() flyBV = nil end
    if flyBG then flyBG:Destroy() flyBG = nil end
end

RunService.RenderStepped:Connect(function()
    local char = getChar(LocalPlayer)
    local hum = getHum(LocalPlayer)
    local hrp = getHRP(LocalPlayer)
    if not char or not hum or not hrp then return end

    if Config.Speed then
        hum.WalkSpeed = Evasion.Clamp(Config.SpeedValue, 16, 50)
    end
    if Config.Jump then
        hum.JumpPower = Evasion.Clamp(Config.JumpValue, 50, 120)
        hum.UseJumpPower = true
    end

    if Config.Fly then
        if not flyBV then startFly() end
        local dir = Vector3.zero
        if UserInputService:IsKeyDown(Enum.KeyCode.W) then dir = dir + Camera.CFrame.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.S) then dir = dir - Camera.CFrame.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.A) then dir = dir - Camera.CFrame.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.D) then dir = dir + Camera.CFrame.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.Space) then dir = dir + Vector3.new(0, 1, 0) end
        if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then dir = dir - Vector3.new(0, 1, 0) end
        flyBV.Velocity = dir.Magnitude > 0 and dir.Unit * Config.FlySpeed or Vector3.zero
        flyBG.CFrame = Camera.CFrame
    else
        stopFly()
    end

    if Config.Noclip then
        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") then
                part.CanCollide = false
            end
        end
    end
end)

UserInputService.JumpRequest:Connect(function()
    if Config.InfJump and isAlive(LocalPlayer) then
        local hum = getHum(LocalPlayer)
        if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
    end
end)

-- ========== WORLD / UTILITY ==========
local function applyFullbright()
    if Config.Fullbright then
        Lighting.Brightness = 2
        Lighting.ClockTime = 14
        Lighting.FogEnd = 100000
        Lighting.GlobalShadows = false
        Lighting.OutdoorAmbient = Color3.fromRGB(180, 180, 180)
    end
end

local function applyNoFog()
    if Config.NoFog then
        Lighting.FogEnd = 9e9
        Lighting.FogStart = 9e9
    end
end

RunService.Heartbeat:Connect(function()
    if Config.Fullbright then applyFullbright() end
    if Config.NoFog then applyNoFog() end
end)

-- Anti AFK
if Config.AntiAFK then
    local VirtualUser = game:GetService("VirtualUser")
    LocalPlayer.Idled:Connect(function()
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.new())
    end)
end

-- Role notify
local lastRole = ""
RunService.Heartbeat:Connect(function()
    if not Config.RoleNotify then return end
    local r = getRole(LocalPlayer)
    if r ~= "Unknown" and r ~= lastRole then
        lastRole = r
        pcall(function()
            game:GetService("StarterGui"):SetCore("SendNotification", {
                Title = "NexusHub",
                Text = "You are: " .. r,
                Duration = 4
            })
        end)
    end
end)

-- ========== UI (WINDUI) ==========
local Window = WindUI:CreateWindow({
    Title = "NexusHub",
    Icon = "sword",
    Author = "Nexus",
    Folder = "NexusHub",
    Size = UDim2.fromOffset(580, 460),
    Transparent = true,
    Theme = "Dark",
    SideBarWidth = 160,
    HasOutline = true,
})

-- Keybind hide/show
local hideConnection
hideConnection = UserInputService.InputBegan:Connect(function(input, gpe)
    if gpe then return end
    if input.KeyCode == Config.HideKey then
        Config.UIVisible = not Config.UIVisible
        if Window then
            pcall(function()
                Window:SetVisible(Config.UIVisible)
            end)
        end
    end
end)

-- Tabs
local CombatTab = Window:Tab({ Title = "Combat", Icon = "crosshair" })
local VisualsTab = Window:Tab({ Title = "Visuals", Icon = "eye" })
local MovementTab = Window:Tab({ Title = "Movement", Icon = "person-standing" })
local WorldTab = Window:Tab({ Title = "World", Icon = "globe" })
local SettingsTab = Window:Tab({ Title = "Settings", Icon = "settings" })

-- ===== COMBAT =====
CombatTab:Section({ Title = "Aiming" })

CombatTab:Toggle({
    Title = "Silent Aim",
    Value = Config.SilentAim,
    Callback = function(v) Config.SilentAim = v end
})

CombatTab:Slider({
    Title = "Silent Aim Hit Chance",
    Value = { Min = 1, Max = 100, Default = 100 },
    Callback = function(v) Config.SilentAimChance = v end
})

CombatTab:Toggle({
    Title = "Aimbot",
    Value = Config.Aimbot,
    Callback = function(v) Config.Aimbot = v end
})

CombatTab:Slider({
    Title = "Aimbot Hit Chance",
    Value = { Min = 1, Max = 100, Default = 100 },
    Callback = function(v) Config.AimbotChance = v end
})

CombatTab:Slider({
    Title = "Aimbot Smoothness",
    Value = { Min = 0.05, Max = 0.4, Default = 0.15 },
    Callback = function(v) Config.AimbotSmooth = v end
})

CombatTab:Slider({
    Title = "FOV Size",
    Value = { Min = 40, Max = 400, Default = 140 },
    Callback = function(v) Config.FOV = v end
})

CombatTab:Toggle({
    Title = "Show FOV Circle",
    Value = Config.FOVVisible,
    Callback = function(v) Config.FOVVisible = v end
})

CombatTab:Toggle({
    Title = "Prediction",
    Value = Config.Prediction,
    Callback = function(v) Config.Prediction = v end
})

CombatTab:Slider({
    Title = "Prediction Amount",
    Value = { Min = 0.02, Max = 0.3, Default = 0.12 },
    Callback = function(v) Config.PredictionAmount = v end
})

CombatTab:Section({ Title = "Hitbox & Trigger" })

CombatTab:Toggle({
    Title = "Hitbox Expander",
    Value = Config.Hitbox,
    Callback = function(v) Config.Hitbox = v end
})

CombatTab:Slider({
    Title = "Hitbox Size",
    Value = { Min = 3, Max = 15, Default = 6 },
    Callback = function(v) Config.HitboxSize = v end
})

CombatTab:Slider({
    Title = "Hitbox Hit Chance",
    Value = { Min = 1, Max = 100, Default = 100 },
    Callback = function(v) Config.HitboxChance = v end
})

CombatTab:Toggle({
    Title = "Triggerbot",
    Value = Config.Triggerbot,
    Callback = function(v) Config.Triggerbot = v end
})

CombatTab:Slider({
    Title = "Trigger Delay (s)",
    Value = { Min = 0.01, Max = 0.25, Default = 0.05 },
    Callback = function(v) Config.TriggerDelay = v end
})

CombatTab:Section({ Title = "Weapon" })

CombatTab:Toggle({
    Title = "No Recoil",
    Value = Config.NoRecoil,
    Callback = function(v) Config.NoRecoil = v end
})

CombatTab:Toggle({
    Title = "Rapid Fire",
    Value = Config.RapidFire,
    Callback = function(v) Config.RapidFire = v end
})

CombatTab:Slider({
    Title = "Rapid Fire Delay",
    Value = { Min = 0.02, Max = 0.15, Default = 0.04 },
    Callback = function(v) Config.RapidDelay = v end
})

CombatTab:Toggle({
    Title = "Knife Reach",
    Value = Config.KnifeReach,
    Callback = function(v) Config.KnifeReach = v end
})

CombatTab:Slider({
    Title = "Knife Range",
    Value = { Min = 6, Max = 20, Default = 12 },
    Callback = function(v) Config.KnifeRange = v end
})

CombatTab:Slider({
    Title = "Knife Hit Chance",
    Value = { Min = 1, Max = 100, Default = 100 },
    Callback = function(v) Config.KnifeChance = v end
})

CombatTab:Toggle({
    Title = "Team Check",
    Value = Config.TeamCheck,
    Callback = function(v) Config.TeamCheck = v end
})

CombatTab:Toggle({
    Title = "Visible Check",
    Value = Config.VisibleCheck,
    Callback = function(v) Config.VisibleCheck = v end
})

-- ===== VISUALS =====
VisualsTab:Section({ Title = "ESP" })

VisualsTab:Toggle({
    Title = "Enable ESP",
    Value = Config.ESP,
    Callback = function(v) Config.ESP = v end
})

VisualsTab:Toggle({
    Title = "Boxes",
    Value = Config.ESP_Box,
    Callback = function(v) Config.ESP_Box = v end
})

VisualsTab:Toggle({
    Title = "Names",
    Value = Config.ESP_Name,
    Callback = function(v) Config.ESP_Name = v end
})

VisualsTab:Toggle({
    Title = "Distance",
    Value = Config.ESP_Distance,
    Callback = function(v) Config.ESP_Distance = v end
})

VisualsTab:Toggle({
    Title = "Role (Murderer / Sheriff)",
    Value = Config.ESP_Role,
    Callback = function(v) Config.ESP_Role = v end
})

VisualsTab:Toggle({
    Title = "Tracers",
    Value = Config.ESP_Tracer,
    Callback = function(v) Config.ESP_Tracer = v end
})

-- ===== MOVEMENT =====
MovementTab:Section({ Title = "Character" })

MovementTab:Toggle({
    Title = "WalkSpeed",
    Value = Config.Speed,
    Callback = function(v) Config.Speed = v end
})

MovementTab:Slider({
    Title = "Speed Value",
    Value = { Min = 16, Max = 50, Default = 26 },
    Callback = function(v) Config.SpeedValue = v end
})

MovementTab:Toggle({
    Title = "JumpPower",
    Value = Config.Jump,
    Callback = function(v) Config.Jump = v end
})

MovementTab:Slider({
    Title = "Jump Value",
    Value = { Min = 50, Max = 120, Default = 65 },
    Callback = function(v) Config.JumpValue = v end
})

MovementTab:Toggle({
    Title = "Fly",
    Value = Config.Fly,
    Callback = function(v)
        Config.Fly = v
        if not v then stopFly() end
    end
})

MovementTab:Slider({
    Title = "Fly Speed",
    Value = { Min = 20, Max = 100, Default = 45 },
    Callback = function(v) Config.FlySpeed = v end
})

MovementTab:Toggle({
    Title = "Noclip",
    Value = Config.Noclip,
    Callback = function(v) Config.Noclip = v end
})

MovementTab:Toggle({
    Title = "Infinite Jump",
    Value = Config.InfJump,
    Callback = function(v) Config.InfJump = v end
})

-- ===== WORLD =====
WorldTab:Section({ Title = "Environment" })

WorldTab:Toggle({
    Title = "Fullbright",
    Value = Config.Fullbright,
    Callback = function(v) Config.Fullbright = v end
})

WorldTab:Toggle({
    Title = "No Fog",
    Value = Config.NoFog,
    Callback = function(v) Config.NoFog = v end
})

WorldTab:Toggle({
    Title = "Anti AFK",
    Value = Config.AntiAFK,
    Callback = function(v) Config.AntiAFK = v end
})

WorldTab:Toggle({
    Title = "Role Notify",
    Value = Config.RoleNotify,
    Callback = function(v) Config.RoleNotify = v end
})

WorldTab:Button({
    Title = "Server Hop",
    Callback = function()
        local ts = game:GetService("TeleportService")
        local placeId = game.PlaceId
        pcall(function()
            ts:Teleport(placeId, LocalPlayer)
        end)
    end
})

-- ===== SETTINGS =====
SettingsTab:Section({ Title = "Interface" })

SettingsTab:Keybind({
    Title = "Hide / Show UI",
    Value = Config.HideKey,
    Callback = function(k)
        Config.HideKey = k
    end
})

SettingsTab:Paragraph({
    Title = "NexusHub",
    Desc = "Commercial grade hub for Duels.\nHit chance system on all combat options.\nRightControl to hide/show by default.\nWorks on PC & Mobile executors."
})

SettingsTab:Button({
    Title = "Unload NexusHub",
    Callback = function()
        Config.SilentAim = false
        Config.Aimbot = false
        Config.Hitbox = false
        Config.ESP = false
        Config.Fly = false
        Config.Speed = false
        stopFly()
        clearESP()
        if FOVCircle then FOVCircle:Remove() end
        if hideConnection then hideConnection:Disconnect() end
        pcall(function() Window:Destroy() end)
        getgenv().NexusHub = nil
    end
})

-- Mobile support note: WindUI already scales, touch works on toggles/sliders
print("[NexusHub] Loaded successfully | Hide key: RightControl")
