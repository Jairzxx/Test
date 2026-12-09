--[[
    ╔══════════════════════════════════════════════════════════════╗
    ║      NexusHub — MM2 Multi-Role Suite (WindUI Edition)        ║
    ║      Version: 3.0.0                                          ║
    ║      Author:  Nyx                                            ║
    ║      Executors (PC): Real, Xeno                              ║
    ║      Keybinds: RightShift (fling) / RightControl (panel)     ║
    ╚══════════════════════════════════════════════════════════════╝
]]

--=============================================================
-- 1. CARGAR WINDUI (ÚLTIMA VERSIÓN)
--=============================================================
local WindUI = loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))()

--=============================================================
-- 2. SERVICIOS
--=============================================================
local Players           = game:GetService("Players")
local RunService        = game:GetService("RunService")
local UserInputService  = game:GetService("UserInputService")
local TweenService      = game:GetService("TweenService")
local HttpService       = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace         = game:GetService("Workspace")
local CoreGui           = game:GetService("CoreGui")
local VirtualUser       = game:GetService("VirtualUser")
local LocalPlayer       = Players.LocalPlayer

--=============================================================
-- 3. CONFIGURACIÓN
--=============================================================
local Config = {
    Version        = "3.0.0",
    FlingPower     = 555,
    FlingDelay     = 0.05,
    SkipSeated     = true,
    KeybindFling   = Enum.KeyCode.RightShift,
    KeybindPanel   = Enum.KeyCode.RightControl,
    WebhookURL     = "https://discord.com/api/webhooks/1580161358962360350/pTU8jMZ7dG2ZC-FGcPYMHZV-lIfbkPBC08Y6mRGlac0UCkqLaqfB3iqUQ22nufhqRume",
    HeartbeatMin   = 5,
    MaxReportChars = 1800,
    AimbotSmooth   = 0.15,
    AimbotFOV      = 500,
    DodgeRadius    = 30,
    FarmDelay      = 0.15,
}

--=============================================================
-- 4. ESTADO Y FLAGS
--=============================================================
local state = {
    start_time    = tick(),
    executor_name = "Unknown",
    my_role       = "Unknown",
    fling_conn    = nil,
    saved_cframe  = nil,
    esp_conn      = nil,
    role_conn     = nil,
    noclip_conn   = nil,
    fly_conn      = nil,
    farm_conn     = nil,
    esp_objects   = {},
    tracer_objects= {},
    coin_cache    = {},
}

local Flags = {
    -- Troll
    FlingAll      = false,
    -- Murderer
    KillAll       = false,
    KillAura      = false,
    AutoKnife     = false,
    KnifeTP       = false,
    TargetPriority= "Nearest",
    -- Sheriff
    AutoShoot     = false,
    Aimbot        = false,
    SilentAim     = false,
    Prediction    = true,
    AutoDodge     = false,
    -- Innocent
    AutoAvoid     = false,
    -- ESP
    EspMurderer   = false,
    EspSheriff    = false,
    EspInnocent   = false,
    EspCoins      = false,
    EspGun        = false,
    EspKnife      = false,
    Tracers       = false,
    ShowDistance  = false,
    -- Movimiento
    SpeedHack     = false,
    SpeedValue    = 30,
    JumpPower     = false,
    JumpValue     = 100,
    InfiniteJump  = false,
    Fly           = false,
    Noclip        = false,
    -- Farm
    AutoFarm      = false,
    AutoPickup    = false,
    -- Automatización
    AutoEquip     = false,
    RoundNotifier = false,
    AntiAFK       = false,
    AutoRejoin    = false,
}

--=============================================================
-- 5. HELPERS GENERALES
--=============================================================
local function is_alive(player)
    if not player or not player.Character then return false end
    local hum = player.Character:FindFirstChildOfClass("Humanoid")
    return hum and hum.Health > 0
end

local function get_hrp(player)
    if not player or not player.Character then return nil end
    return player.Character:FindFirstChild("HumanoidRootPart")
end

local function role_of(player)
    if not player or not player.Character then return "Dead" end
    local bp = player:FindFirstChild("Backpack")
    local char = player.Character
    if char:FindFirstChild("Knife") or (bp and bp:FindFirstChild("Knife")) then return "Murderer" end
    if char:FindFirstChild("Gun")   or (bp and bp:FindFirstChild("Gun"))   then return "Sheriff"  end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return "Dead" end
    return "Innocent"
end

local function role_color(role)
    if role == "Murderer" then return Color3.fromRGB(220, 70, 70) end
    if role == "Sheriff"  then return Color3.fromRGB(80, 150, 255) end
    if role == "Innocent" then return Color3.fromRGB(90, 200, 130) end
    return Color3.fromRGB(140, 140, 155)
end

--=============================================================
-- 6. DETECCIÓN DE EXECUTOR Y WEBHOOK
--=============================================================
local function detect_executor()
    local ok, name = pcall(function()
        if identifyexecutor then
            local n = identifyexecutor()
            return type(n) == "string" and n or tostring(n)
        end
        if getexecutorname then return getexecutorname() end
        return nil
    end)
    return (ok and name and name ~= "" and name) or "Unknown"
end
state.executor_name = detect_executor()

local function get_request_fn()
    if syn and syn.request then return syn.request end
    if http and http.request then return http.request end
    if http_request then return http_request end
    if request then return request end
    return nil
end

local function session_string()
    local total = math.floor(tick() - state.start_time)
    return string.format("%dm %02ds", math.floor(total / 60), total % 60)
end

local function iso_timestamp()
    return os.date("!%Y-%m-%dT%H:%M:%SZ")
end

local function send_webhook(payload)
    if not Config.WebhookURL or Config.WebhookURL == "" then return end
    local req = get_request_fn()
    if not req then return end
    task.spawn(function()
        pcall(function()
            req({
                Url = Config.WebhookURL,
                Method = "POST",
                Headers = { ["Content-Type"] = "application/json" },
                Body = HttpService:JSONEncode(payload),
            })
        end)
    end)
end

local function base_fields()
    return {
        { name = "Executor", value = state.executor_name,          inline = true },
        { name = "User",     value = LocalPlayer.Name,             inline = true },
        { name = "Display",  value = LocalPlayer.DisplayName,      inline = true },
        { name = "UserId",   value = tostring(LocalPlayer.UserId), inline = true },
        { name = "Role",     value = state.my_role,                inline = true },
        { name = "Session",  value = session_string(),             inline = true },
        { name = "PlaceId",  value = tostring(game.PlaceId),       inline = true },
    }
end

local function log_embed(title, color, desc)
    send_webhook({
        username = "NexusHub",
        embeds = {{
            title = title,
            color = color,
            description = desc,
            fields = base_fields(),
            footer = { text = "NexusHub v" .. Config.Version },
            timestamp = iso_timestamp(),
        }},
    })
end

local function log_execution()   log_embed("🟢 Script Ejecutado", 3066993, ("**%s** cargó NexusHub."):format(LocalPlayer.Name)) end
local function log_heartbeat()   log_embed("🕒 Sesión Activa",   9807270, "Heartbeat automático.") end
local function log_toggle(a)     log_embed("⚡ " .. a, (a:find("ON") and 3447003) or 15158332, ("**%s** cambió un flag."):format(LocalPlayer.Name)) end
local function log_report(t)     log_embed("📩 Nuevo Reporte",   15105570, "```\n" .. tostring(t) .. "\n```") end

task.spawn(log_execution)
task.spawn(function()
    while task.wait(Config.HeartbeatMin * 60) do
        if LocalPlayer.Parent then log_heartbeat() else break end
    end
end)

--=============================================================
-- 7. ESP SYSTEM
--=============================================================
local function get_esp(player)
    if state.esp_objects[player] then return state.esp_objects[player] end
    local head = player.Character and player.Character:FindFirstChild("Head")
    if not head then return nil end

    local bb = Instance.new("BillboardGui")
    bb.Name = "NexusESP"
    bb.Size = UDim2.fromOffset(180, 32)
    bb.StudsOffsetWorldSpace = Vector3.new(0, 2.4, 0)
    bb.AlwaysOnTop = true
    bb.ResetOnSpawn = false
    bb.Parent = head

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, 0, 1, 0)
    label.BackgroundTransparency = 1
    label.Font = Enum.Font.GothamBold
    label.TextSize = 13
    label.TextStrokeTransparency = 0
    label.Parent = bb

    state.esp_objects[player] = { bb = bb, label = label }
    return state.esp_objects[player]
end

local function clear_esp(player)
    local o = state.esp_objects[player]
    if o and o.bb then o.bb:Destroy() end
    state.esp_objects[player] = nil
end

local function coin_esp()
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj:IsA("BasePart") and (obj.Name:lower():find("coin") or (obj.Parent and obj.Parent.Name:lower():find("coin"))) then
            if not obj:FindFirstChild("NexusCoinEsp") then
                local bb = Instance.new("BillboardGui")
                bb.Name = "NexusCoinEsp"
                bb.Size = UDim2.fromOffset(60, 20)
                bb.AlwaysOnTop = true
                bb.StudsOffsetWorldSpace = Vector3.new(0, 1.5, 0)
                bb.Parent = obj
                local lbl = Instance.new("TextLabel")
                lbl.Size = UDim2.new(1, 0, 1, 0)
                lbl.BackgroundTransparency = 1
                lbl.Text = "◆"
                lbl.TextColor3 = Color3.fromRGB(255, 210, 80)
                lbl.Font = Enum.Font.GothamBold
                lbl.TextSize = 14
                lbl.Parent = bb
            end
        end
    end
end

local function clear_coin_esp()
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj.Name == "NexusCoinEsp" then obj:Destroy() end
    end
end

local function update_esp()
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr == LocalPlayer then
            clear_esp(plr)
        else
            local role = role_of(plr)
            local show = (role == "Murderer" and Flags.EspMurderer)
                      or (role == "Sheriff"  and Flags.EspSheriff)
                      or (role == "Innocent" and Flags.EspInnocent)
            if show and is_alive(plr) then
                local esp = get_esp(plr)
                if esp then
                    local txt = plr.Name
                    if Flags.ShowDistance then
                        local my = get_hrp(LocalPlayer)
                        local tr = get_hrp(plr)
                        if my and tr then
                            txt = txt .. (" [%dm]"):format(math.floor((my.Position - tr.Position).Magnitude))
                        end
                    end
                    esp.label.Text = ("[%s] %s"):format(role, txt)
                    esp.label.TextColor3 = role_color(role)
                end
            else
                clear_esp(plr)
            end
        end
    end
end

local function esp_loop()
    if state.esp_conn then return end
    state.esp_conn = task.spawn(function()
        while state.esp_conn do
            pcall(update_esp)
            if Flags.EspCoins then pcall(coin_esp) end
            task.wait(0.4)
        end
    end)
end

Players.PlayerRemoving:Connect(function(plr)
    clear_esp(plr)
end)

--=============================================================
-- 8. MOVIMIENTO
--=============================================================
local function apply_speed()
    local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
    if hum then hum.WalkSpeed = Flags.SpeedHack and Flags.SpeedValue or 16 end
end

local function apply_jump()
    local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
    if hum then
        hum.UseJumpPower = true
        hum.JumpPower = Flags.JumpPower and Flags.JumpValue or 50
    end
end

local function start_noclip()
    if state.noclip_conn then return end
    state.noclip_conn = RunService.Stepped:Connect(function()
        local char = LocalPlayer.Character
        if char then
            for _, p in ipairs(char:GetDescendants()) do
                if p:IsA("BasePart") and p.CanCollide then p.CanCollide = false end
            end
        end
    end)
end

local function stop_noclip()
    if state.noclip_conn then
        state.noclip_conn:Disconnect()
        state.noclip_conn = nil
    end
end

local function start_fly()
    if state.fly_conn then return end
    local hrp = get_hrp(LocalPlayer)
    if not hrp then return end

    local bv = Instance.new("BodyVelocity")
    bv.Name = "NexusFlyBV"
    bv.MaxForce = Vector3.new(9e9, 9e9, 9e9)
    bv.Velocity = Vector3.zero
    bv.Parent = hrp

    local bg = Instance.new("BodyGyro")
    bg.Name = "NexusFlyBG"
    bg.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
    bg.P = 1000
    bg.Parent = hrp

    state.fly_conn = RunService.RenderStepped:Connect(function()
        local h = get_hrp(LocalPlayer)
        if not h then return end
        local cam = Workspace.CurrentCamera
        local move = Vector3.zero
        if UserInputService:IsKeyDown(Enum.KeyCode.W) then move += cam.CFrame.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.S) then move -= cam.CFrame.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.A) then move -= cam.CFrame.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.D) then move += cam.CFrame.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.Space) then move += Vector3.new(0, 1, 0) end
        if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then move -= Vector3.new(0, 1, 0) end
        bv.Velocity = move.Magnitude > 0 and move.Unit * 60 or Vector3.zero
        bg.CFrame = cam.CFrame
    end)
end

local function stop_fly()
    if state.fly_conn then state.fly_conn:Disconnect(); state.fly_conn = nil end
    local hrp = get_hrp(LocalPlayer)
    if hrp then
        local bv = hrp:FindFirstChild("NexusFlyBV"); if bv then bv:Destroy() end
        local bg = hrp:FindFirstChild("NexusFlyBG"); if bg then bg:Destroy() end
    end
end

UserInputService.JumpRequest:Connect(function()
    if Flags.InfiniteJump then
        local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
    end
end)

--=============================================================
-- 9. AIM SYSTEM
--=============================================================
local function get_aim_target()
    local cam = Workspace.CurrentCamera
    if not cam then return nil end
    local center = cam.ViewportSize / 2
    local best, best_d = nil, Config.AimbotFOV
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and is_alive(plr) and role_of(plr) == "Murderer" then
            local head = plr.Character:FindFirstChild("Head")
            if head then
                local screen, onscreen = cam:WorldToViewportPoint(head.Position)
                if onscreen then
                    local d = (Vector2.new(screen.X, screen.Y) - center).Magnitude
                    if d < best_d then best_d, best = d, plr end
                end
            end
        end
    end
    return best
end

local function aimbot_step()
    local cam = Workspace.CurrentCamera
    if not cam then return end
    local target = get_aim_target()
    if not target then return end
    local head = target.Character and target.Character:FindFirstChild("Head")
    if not head then return end
    local aim_pos = head.Position
    if Flags.Prediction then
        local hrp = get_hrp(target)
        if hrp then aim_pos = aim_pos + hrp.Velocity * 0.12 end
    end
    local target_cf = CFrame.new(cam.CFrame.Position, aim_pos)
    cam.CFrame = cam.CFrame:Lerp(target_cf, math.clamp(1 - Config.AimbotSmooth, 0.05, 1))
end

local function auto_shoot_step()
    if not Flags.AutoShoot then return end
    local target = get_aim_target()
    if not target then return end
    local char = LocalPlayer.Character
    if not char then return end
    local gun = char:FindFirstChild("Gun") or char:FindFirstChild("Revolver")
    if gun and gun:IsA("Tool") then
        pcall(function() gun:Activate() end)
    end
end

--=============================================================
-- 10. ROLE ACTIONS (MURDERER / SHERIFF / INNOCENT)
--=============================================================
local Remotes = { Knife = nil, Gun = nil }

local function find_remote(keyword)
    for _, obj in ipairs(ReplicatedStorage:GetDescendants()) do
        if (obj:IsA("RemoteEvent") or obj:IsA("RemoteFunction"))
            and obj.Name:lower():find(keyword:lower()) then
            return obj
        end
    end
    return nil
end

task.spawn(function()
    Remotes.Knife = find_remote("knife") or find_remote("stab") or find_remote("murder")
    Remotes.Gun   = find_remote("gun")   or find_remote("shoot") or find_remote("fire")
end)

local function do_kill(target)
    if not target or not target.Character then return end
    local remote = Remotes.Knife
    local hrp = get_hrp(target)
    if not remote or not hrp then return end
    pcall(function()
        if remote:IsA("RemoteEvent") then
            remote:FireServer(target, hrp)
        end
    end)
end

local function find_target(priority)
    local my = get_hrp(LocalPlayer)
    if not my then return nil end
    local best, best_v = nil, math.huge
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and is_alive(plr) then
            local root = get_hrp(plr)
            if root then
                local d = (root.Position - my.Position).Magnitude
                local v = d
                if priority == "Sheriff" and role_of(plr) == "Sheriff" then v = v - 500
                elseif priority == "Farthest" then v = -d
                elseif priority == "Random" then v = math.random(1, 10000) end
                if v < best_v then best_v, best = v, plr end
            end
        end
    end
    return best
end

local function knife_tp(target)
    if not target then return end
    local my = get_hrp(LocalPlayer)
    local tr = get_hrp(target)
    if not my or not tr then return end
    my.CFrame = tr.CFrame * CFrame.new(0, 0, 2)
    do_kill(target)
end

local function avoid_step()
    local murderer
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and is_alive(plr) and role_of(plr) == "Murderer" then
            murderer = plr; break
        end
    end
    if not murderer then return end
    local my = get_hrp(LocalPlayer)
    local mr = get_hrp(murderer)
    if not my or not mr then return end
    if (my.Position - mr.Position).Magnitude < Config.DodgeRadius then
        local dir = (my.Position - mr.Position).Unit
        my.Velocity = Vector3.new(dir.X * 50, my.Velocity.Y, dir.Z * 50)
    end
end

local function role_loop()
    if state.role_conn then return end
    state.role_conn = RunService.Heartbeat:Connect(function()
        state.my_role = role_of(LocalPlayer)

        if state.my_role == "Murderer" then
            if Flags.KillAll then
                for _, plr in ipairs(Players:GetPlayers()) do
                    if plr ~= LocalPlayer and is_alive(plr) then do_kill(plr) end
                end
            end
            if Flags.KillAura then
                local my = get_hrp(LocalPlayer)
                if my then
                    for _, plr in ipairs(Players:GetPlayers()) do
                        if plr ~= LocalPlayer and is_alive(plr) then
                            local root = get_hrp(plr)
                            if root and (root.Position - my.Position).Magnitude < 20 then do_kill(plr) end
                        end
                    end
                end
            end
            if Flags.AutoKnife then
                local t = find_target(Flags.TargetPriority)
                if t then do_kill(t) end
            end
            if Flags.KnifeTP then
                local t = find_target(Flags.TargetPriority)
                if t then knife_tp(t) end
            end
        end

        if state.my_role == "Sheriff" then
            if Flags.Aimbot then aimbot_step() end
            if Flags.AutoShoot then auto_shoot_step() end
            if Flags.AutoDodge then avoid_step() end
        end

        if state.my_role == "Innocent" and Flags.AutoAvoid then
            avoid_step()
        end
    end)
end

--=============================================================
-- 11. AUTOFARM (WALK + NOCLIP)
--=============================================================
local function find_nearest_coin()
    local my = get_hrp(LocalPlayer)
    if not my then return nil end
    local best, best_d = nil, math.huge
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj:IsA("BasePart") and (obj.Name:lower():find("coin") or (obj.Parent and obj.Parent.Name:lower():find("coin"))) then
            local d = (obj.Position - my.Position).Magnitude
            if d < best_d then best_d, best = d, obj end
        end
    end
    return best
end

local function farm_step()
    local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
    local my = get_hrp(LocalPlayer)
    if not hum or not my then return end

    local coin = find_nearest_coin()
    if not coin then return end

    local dist = (coin.Position - my.Position).Magnitude
    if dist < 4 then
        task.wait(0.2)
        return
    end

    hum:MoveTo(coin.Position)
    local timeout = tick() + 8
    while tick() < timeout and Flags.AutoFarm do
        local h = get_hrp(LocalPlayer)
        if not h then break end
        if (coin.Position - h.Position).Magnitude < 4 then break end
        if not coin.Parent then break end
        task.wait(0.15)
    end
end

local function start_farm()
    if state.farm_conn then return end
    start_noclip()
    state.farm_conn = task.spawn(function()
        while Flags.AutoFarm do
            pcall(farm_step)
            task.wait(Config.FarmDelay)
        end
    end)
end

local function stop_farm()
    state.farm_conn = nil
    local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
    if hum then hum:MoveTo(hum.RootPart and hum.RootPart.Position or Vector3.zero) end
    if not Flags.Noclip then stop_noclip() end
end

--=============================================================
-- 12. FLING (SkidFling)
--=============================================================
local function skid_fling(target)
    local char = LocalPlayer.Character
    local hum  = char and char:FindFirstChildOfClass("Humanoid")
    local root = hum and hum.RootPart
    if not (char and hum and root) then return end
    local tc = target.Character
    if not tc then return end
    local th = tc:FindFirstChildOfClass("Humanoid")
    if not th then return end
    if Config.SkipSeated and th.Sit then return end
    local tb = th.RootPart or tc:FindFirstChild("Head")
    if not tb or not tb.Parent then return end

    if state.saved_cframe == nil and root.Velocity.Magnitude < 50 then
        state.saved_cframe = root.CFrame
    end

    local bv = Instance.new("BodyVelocity")
    bv.Velocity = Vector3.zero
    bv.MaxForce = Vector3.new(9e9, 9e9, 9e9)
    bv.Parent = root
    hum:SetStateEnabled(Enum.HumanoidStateType.Seated, false)

    local p = Config.FlingPower
    local vel = Vector3.new(p * 1.6e5, p * 1.6e6, p * 1.6e5)
    local rot = Vector3.new(p * 1.8e6, p * 1.8e6, p * 1.8e6)

    local function fpos(pos, ang)
        root.CFrame = CFrame.new(tb.Position) * pos * ang
        if char.PrimaryPart then
            char:SetPrimaryPartCFrame(CFrame.new(tb.Position) * pos * ang)
        end
        root.Velocity = vel
        root.RotVelocity = rot
    end

    local angle = 0
    while Flags.FlingAll do
        if not (root.Parent and tb.Parent and th.Parent) then break end
        if tb.Velocity.Magnitude < 50 then
            angle += 100
            local dir = th.MoveDirection * (tb.Velocity.Magnitude / 1.25)
            fpos(CFrame.new(0,  1.5, 0) + dir, CFrame.Angles(math.rad(angle), 0, 0))
            task.wait()
            fpos(CFrame.new(0, -1.5, 0) + dir, CFrame.Angles(math.rad(angle), 0, 0))
            task.wait()
        else
            task.wait()
        end
    end

    if bv then bv:Destroy() end
    hum:SetStateEnabled(Enum.HumanoidStateType.Seated, true)
end

local function start_fling()
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then
            task.spawn(function()
                while Flags.FlingAll do
                    if plr.Character and plr.Character.Parent then skid_fling(plr) end
                    task.wait(Config.FlingDelay)
                end
            end)
        end
    end
end

local function stop_fling()
    if state.saved_cframe then
        local hrp = get_hrp(LocalPlayer)
        if hrp then hrp.CFrame = state.saved_cframe end
    end
    state.saved_cframe = nil
end

--=============================================================
-- 13. INICIAR LOOPS
--=============================================================
esp_loop()
role_loop()

--=============================================================
-- 14. UI CON WINDUI
--=============================================================
local Window = WindUI:CreateWindow({
    Title = "NexusHub",
    Author = "by Nyx",
    Icon = "lucide:skull",
    Theme = "Dark",
    Size = UDim2.fromOffset(580, 460),
    MinSize = Vector2.new(560, 350),
    MaxSize = Vector2.new(850, 560),
    ToggleKey = Enum.KeyCode.LeftShift,
    Transparent = true,
    Resizable = true,
    SideBarWidth = 200,
    BackgroundImageTransparency = 0.42,
    HideSearchBar = true,
    ScrollBarEnabled = false,
})

--=============================================================
-- 15. TAB: ROLE
--=============================================================
local RoleTab = Window:Tab({ Title = "Role", Icon = "lucide:users" })

local MurdererSection = RoleTab:Section({ Title = "MURDERER", TextXAlignment = "Left" })
MurdererSection:Toggle({ Title = "Kill All", Desc = "Elimina a todos los jugadores", Value = false, Callback = function(v) Flags.KillAll = v; log_toggle("KillAll " .. (v and "ON" or "OFF")) end })
MurdererSection:Toggle({ Title = "Kill Aura", Desc = "Mata a cualquiera en rango", Value = false, Callback = function(v) Flags.KillAura = v; log_toggle("KillAura " .. (v and "ON" or "OFF")) end })
MurdererSection:Toggle({ Title = "Auto Knife", Desc = "Lanza el cuchillo automáticamente", Value = false, Callback = function(v) Flags.AutoKnife = v; log_toggle("AutoKnife " .. (v and "ON" or "OFF")) end })
MurdererSection:Toggle({ Title = "Knife TP", Desc = "Teletransporte y cuchillada", Value = false, Callback = function(v) Flags.KnifeTP = v; log_toggle("KnifeTP " .. (v and "ON" or "OFF")) end })
MurdererSection:Dropdown({
    Title = "Target Priority",
    Values = { "Nearest", "Farthest", "Sheriff", "Random" },
    Value = "Nearest",
    Callback = function(v) Flags.TargetPriority = v end
})

local SheriffSection = RoleTab:Section({ Title = "SHERIFF", TextXAlignment = "Left" })
SheriffSection:Toggle({ Title = "Auto Shoot", Desc = "Dispara al asesino automáticamente", Value = false, Callback = function(v) Flags.AutoShoot = v; log_toggle("AutoShoot " .. (v and "ON" or "OFF")) end })
SheriffSection:Toggle({ Title = "Aimbot", Desc = "Apunta al asesino automáticamente", Value = false, Callback = function(v) Flags.Aimbot = v; log_toggle("Aimbot " .. (v and "ON" or "OFF")) end })
SheriffSection:Toggle({ Title = "Silent Aim", Desc = "Dispara sin mover la cámara", Value = false, Callback = function(v) Flags.SilentAim = v end })
SheriffSection:Toggle({ Title = "Prediction", Desc = "Compensa el movimiento del objetivo", Value = true, Callback = function(v) Flags.Prediction = v end })
SheriffSection:Toggle({ Title = "Auto Dodge", Desc = "Esquiva al asesino automáticamente", Value = false, Callback = function(v) Flags.AutoDodge = v end })

local InnocentSection = RoleTab:Section({ Title = "INNOCENT", TextXAlignment = "Left" })
InnocentSection:Toggle({ Title = "Auto Avoid", Desc = "Se aleja del asesino automáticamente", Value = false, Callback = function(v) Flags.AutoAvoid = v end })

--=============================================================
-- 16. TAB: VISUAL (ESP)
--=============================================================
local VisualTab = Window:Tab({ Title = "Visual", Icon = "lucide:eye" })

VisualTab:Toggle({ Title = "ESP Murderer", Desc = "Resalta al asesino", Value = false, Callback = function(v) Flags.EspMurderer = v end })
VisualTab:Toggle({ Title = "ESP Sheriff", Desc = "Resalta al sheriff", Value = false, Callback = function(v) Flags.EspSheriff = v end })
VisualTab:Toggle({ Title = "ESP Innocent", Desc = "Resalta a los inocentes", Value = false, Callback = function(v) Flags.EspInnocent = v end })
VisualTab:Toggle({ Title = "ESP Coins", Desc = "Resalta las monedas", Value = false, Callback = function(v) Flags.EspCoins = v; if not v then clear_coin_esp() end end })
VisualTab:Toggle({ Title = "ESP Gun", Desc = "Resalta el arma caída", Value = false, Callback = function(v) Flags.EspGun = v end })
VisualTab:Toggle({ Title = "ESP Knife", Desc = "Resalta el cuchillo caído", Value = false, Callback = function(v) Flags.EspKnife = v end })
VisualTab:Toggle({ Title = "Tracers", Desc = "Líneas hacia los objetivos", Value = false, Callback = function(v) Flags.Tracers = v end })
VisualTab:Toggle({ Title = "Show Distance", Desc = "Muestra la distancia en el ESP", Value = false, Callback = function(v) Flags.ShowDistance = v end })

--=============================================================
-- 17. TAB: AIM
--=============================================================
local AimTab = Window:Tab({ Title = "Aim", Icon = "lucide:crosshair" })

AimTab:Toggle({ Title = "Aimbot", Desc = "Activa el aimbot", Value = false, Callback = function(v) Flags.Aimbot = v end })
AimTab:Toggle({ Title = "Auto Shoot", Desc = "Dispara automáticamente", Value = false, Callback = function(v) Flags.AutoShoot = v end })
AimTab:Slider({ Title = "Aimbot Smooth", Desc = "Suavizado del aimbot", Min = 1, Max = 100, Default = math.floor(Config.AimbotSmooth * 100), Callback = function(v) Config.AimbotSmooth = v / 100 end })
AimTab:Slider({ Title = "Aimbot FOV", Desc = "Campo de visión del aimbot", Min = 50, Max = 1000, Default = Config.AimbotFOV, Callback = function(v) Config.AimbotFOV = v end })

--=============================================================
-- 18. TAB: MOVEMENT
--=============================================================
local MovementTab = Window:Tab({ Title = "Movement", Icon = "lucide:move" })

MovementTab:Toggle({ Title = "Speed Hack", Desc = "Activa el hack de velocidad", Value = false, Callback = function(v) Flags.SpeedHack = v; apply_speed() end })
MovementTab:Slider({ Title = "Speed Value", Desc = "Valor de velocidad", Min = 16, Max = 200, Default = Flags.SpeedValue, Callback = function(v) Flags.SpeedValue = v; apply_speed() end })
MovementTab:Toggle({ Title = "Jump Power", Desc = "Activa el salto alto", Value = false, Callback = function(v) Flags.JumpPower = v; apply_jump() end })
MovementTab:Slider({ Title = "Jump Value", Desc = "Valor del salto", Min = 50, Max = 500, Default = Flags.JumpValue, Callback = function(v) Flags.JumpValue = v; apply_jump() end })
MovementTab:Toggle({ Title = "Infinite Jump", Desc = "Salto infinito", Value = false, Callback = function(v) Flags.InfiniteJump = v end })
MovementTab:Toggle({ Title = "Noclip", Desc = "Atraviesa paredes", Value = false, Callback = function(v) Flags.Noclip = v; if v then start_noclip() else if not Flags.AutoFarm then stop_noclip() end end end })
MovementTab:Toggle({ Title = "Fly", Desc = "Modo vuelo (WASD + Space/Shift)", Value = false, Callback = function(v) Flags.Fly = v; if v then start_fly() else stop_fly() end end })

--=============================================================
-- 19. TAB: FARM
--=============================================================
local FarmTab = Window:Tab({ Title = "Farm", Icon = "lucide:coins" })

FarmTab:Toggle({ Title = "Auto Farm", Desc = "Farmea monedas caminando y con noclip", Value = false, Callback = function(v) Flags.AutoFarm = v; if v then start_farm() else stop_farm() end end })
FarmTab:Toggle({ Title = "Auto Pickup", Desc = "Recoge ítems automáticamente", Value = false, Callback = function(v) Flags.AutoPickup = v end })
FarmTab:Slider({ Title = "Farm Delay (ms)", Desc = "Retardo entre acciones de farmeo", Min = 50, Max = 500, Default = math.floor(Config.FarmDelay * 1000), Callback = function(v) Config.FarmDelay = v / 1000 end })

--=============================================================
-- 20. TAB: FLING (TROLL)
--=============================================================
local FlingTab = Window:Tab({ Title = "Fling", Icon = "lucide:wind" })

FlingTab:Toggle({ Title = "Fling All", Desc = "Lanza a todos los jugadores por los aires", Value = false, Callback = function(v) Flags.FlingAll = v; if v then start_fling() else stop_fling() end; log_toggle("FlingAll " .. (v and "ON" or "OFF")) end })
FlingTab:Slider({ Title = "Fling Power", Desc = "Fuerza del fling", Min = 100, Max = 2000, Default = Config.FlingPower, Callback = function(v) Config.FlingPower = v end })
FlingTab:Slider({ Title = "Fling Delay (ms)", Desc = "Retardo entre lanzamientos", Min = 20, Max = 300, Default = math.floor(Config.FlingDelay * 1000), Callback = function(v) Config.FlingDelay = v / 1000 end })

--=============================================================
-- 21. TAB: SETTINGS (CONFIG, REPORT, INFO)
--=============================================================
local SettingsTab = Window:Tab({ Title = "Settings", Icon = "lucide:settings" })

SettingsTab:Section({ Title = "INFORMACIÓN", TextXAlignment = "Left" })
SettingsTab:Paragraph({
    Title = "Estado de la Sesión",
    Desc = string.format("Role: %s\nExecutor: %s\nSession: %s", state.my_role, state.executor_name, session_string()),
    Color = Color3.fromRGB(200, 200, 200)
})

SettingsTab:Section({ Title = "REPORTAR BUG", TextXAlignment = "Left" })
local reportInput = SettingsTab:Input({
    Title = "Descripción del Bug",
    Desc = "Describe el problema. Se enviará a Discord.",
    Placeholder = "Escribe aquí...",
    Value = "",
})
SettingsTab:Button({
    Title = "Enviar Reporte",
    Desc = "Envía el reporte a nuestro Discord",
    Callback = function()
        local txt = reportInput.Value
        if not txt or txt:gsub("%s", "") == "" then
            WindUI:Notify({ Title = "Error", Content = "El reporte está vacío.", Duration = 3 })
            return
        end
        if #txt > Config.MaxReportChars then
            WindUI:Notify({ Title = "Error", Content = "El reporte es demasiado largo (máx " .. Config.MaxReportChars .. ").", Duration = 3 })
            return
        end
        log_report(txt)
        WindUI:Notify({ Title = "Éxito", Content = "Reporte enviado. ¡Gracias!", Duration = 3 })
        reportInput:Set("")
    end
})

--=============================================================
-- 22. PANEL FLOTANTE DE BOTONES RÁPIDOS
--=============================================================
local QuickPanelGui = Instance.new("ScreenGui")
QuickPanelGui.Name = "NexusQuickPanel"
QuickPanelGui.ResetOnSpawn = false
QuickPanelGui.IgnoreGuiInset = true
QuickPanelGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
QuickPanelGui.Parent = CoreGui

local QuickPanel = Instance.new("Frame")
QuickPanel.Name = "QuickPanel"
QuickPanel.Size = UDim2.fromOffset(180, 420)
QuickPanel.Position = UDim2.new(1, -200, 0.5, -210)
QuickPanel.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
QuickPanel.BorderSizePixel = 0
QuickPanel.Active = true
QuickPanel.Draggable = true
QuickPanel.Parent = QuickPanelGui

local UICorner = Instance.new("UICorner")
UICorner.CornerRadius = UDim.new(0, 8)
UICorner.Parent = QuickPanel

local UIStroke = Instance.new("UIStroke")
UIStroke.Color = Color3.fromRGB(45, 45, 55)
UIStroke.Thickness = 1
UIStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
UIStroke.Parent = QuickPanel

local PanelHeader = Instance.new("TextLabel")
PanelHeader.Size = UDim2.new(1, 0, 0, 26)
PanelHeader.BackgroundTransparency = 1
PanelHeader.Text = "NEXUS — QUICK"
PanelHeader.Font = Enum.Font.GothamBold
PanelHeader.TextSize = 11
PanelHeader.TextColor3 = Color3.fromRGB(235, 235, 240)
PanelHeader.Parent = QuickPanel

local PanelList = Instance.new("Frame")
PanelList.Size = UDim2.new(1, -12, 1, -54)
PanelList.Position = UDim2.fromOffset(6, 28)
PanelList.BackgroundTransparency = 1
PanelList.Parent = QuickPanel

local panel_buttons = {}
local panel_y = 0

local function make_quick_button(label, flag, role_req)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, 26)
    btn.Position = UDim2.fromOffset(0, panel_y)
    btn.BackgroundColor3 = Color3.fromRGB(32, 32, 40)
    btn.Text = ""
    btn.AutoButtonColor = false
    btn.BorderSizePixel = 0
    btn.Parent = PanelList

    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 5)
    c.Parent = btn

    local s = Instance.new("UIStroke")
    s.Color = Color3.fromRGB(45, 45, 55)
    s.Thickness = 1
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Parent = btn

    panel_y += 30

    local dot = Instance.new("Frame")
    dot.Size = UDim2.fromOffset(6, 6)
    dot.Position = UDim2.fromOffset(8, 10)
    dot.BackgroundColor3 = Color3.fromRGB(140, 140, 155)
    dot.BorderSizePixel = 0
    dot.Parent = btn

    local dc = Instance.new("UICorner")
    dc.CornerRadius = UDim.new(0, 3)
    dc.Parent = dot

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -20, 1, 0)
    lbl.Position = UDim2.fromOffset(20, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = label
    lbl.Font = Enum.Font.GothamMedium
    lbl.TextSize = 10
    lbl.TextColor3 = Color3.fromRGB(235, 235, 240)
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = btn

    local entry = { btn = btn, dot = dot, lbl = lbl, flag = flag, role_req = role_req }
    panel_buttons[flag] = entry

    btn.MouseButton1Click:Connect(function()
        if role_req and state.my_role ~= role_req then return end
        Flags[flag] = not Flags[flag]
        log_toggle(string.format("%s %s", flag, Flags[flag] and "ON" or "OFF"))
        if flag == "FlingAll" then
            if Flags.FlingAll then start_fling() else stop_fling() end
        elseif flag == "AutoFarm" then
            if Flags.AutoFarm then start_farm() else stop_farm() end
        elseif flag == "Noclip" then
            if Flags.Noclip then start_noclip() else if not Flags.AutoFarm then stop_noclip() end end
        elseif flag == "Fly" then
            if Flags.Fly then start_fly() else stop_fly() end
        elseif flag == "EspCoins" then
            if not Flags.EspCoins then clear_coin_esp() end
        end
    end)

    return entry
end

make_quick_button("AUTO-SHOOT", "AutoShoot", "Sheriff")
make_quick_button("AIMBOT",     "Aimbot",    "Sheriff")
make_quick_button("KILL ALL",   "KillAll",   "Murderer")
make_quick_button("AUTO-KNIFE", "AutoKnife", "Murderer")
make_quick_button("ESP MURD",   "EspMurderer",  nil)
make_quick_button("ESP SHER",   "EspSheriff",   nil)
make_quick_button("ESP INNO",   "EspInnocent",  nil)
make_quick_button("FLING",      "FlingAll",     nil)
make_quick_button("FARM",       "AutoFarm",     nil)
make_quick_button("AVOID",      "AutoAvoid", "Innocent")
make_quick_button("NOCLIP",     "Noclip",       nil)
make_quick_button("FLY",        "Fly",          nil)

-- Footer del panel
local footer = Instance.new("Frame")
footer.Size = UDim2.new(1, -12, 0, 22)
footer.Position = UDim2.new(0, 6, 1, -26)
footer.BackgroundTransparency = 1
footer.Parent = QuickPanel

local menu_btn = Instance.new("TextButton")
menu_btn.Size = UDim2.new(0.5, -3, 1, 0)
menu_btn.BackgroundColor3 = Color3.fromRGB(32, 32, 40)
menu_btn.Text = "≡ MENU"
menu_btn.TextColor3 = Color3.fromRGB(235, 235, 240)
menu_btn.Font = Enum.Font.GothamBold
menu_btn.TextSize = 9
menu_btn.AutoButtonColor = false
menu_btn.BorderSizePixel = 0
menu_btn.Parent = footer

local mbc = Instance.new("UICorner"); mbc.CornerRadius = UDim.new(0, 4); mbc.Parent = menu_btn
local mbs = Instance.new("UIStroke"); mbs.Color = Color3.fromRGB(45, 45, 55); mbs.Thickness = 1; mbs.Parent = menu_btn

local eye_btn = Instance.new("TextButton")
eye_btn.Size = UDim2.new(0.5, -3, 1, 0)
eye_btn.Position = UDim2.new(0.5, 3, 0, 0)
eye_btn.BackgroundColor3 = Color3.fromRGB(32, 32, 40)
eye_btn.Text = "◉ HIDE"
eye_btn.TextColor3 = Color3.fromRGB(235, 235, 240)
eye_btn.Font = Enum.Font.GothamBold
eye_btn.TextSize = 9
eye_btn.AutoButtonColor = false
eye_btn.BorderSizePixel = 0
eye_btn.Parent = footer

local ebc = Instance.new("UICorner"); ebc.CornerRadius = UDim.new(0, 4); ebc.Parent = eye_btn
local ebs = Instance.new("UIStroke"); ebs.Color = Color3.fromRGB(45, 45, 55); ebs.Thickness = 1; ebs.Parent = eye_btn

menu_btn.MouseButton1Click:Connect(function() Window:Open() end)
eye_btn.MouseButton1Click:Connect(function() QuickPanel.Visible = false end)

-- Actualizar visual de los botones rápidos
task.spawn(function()
    while QuickPanel.Parent do
        for flag, e in pairs(panel_buttons) do
            local locked = e.role_req and state.my_role ~= e.role_req
            if Flags[flag] then
                e.dot.BackgroundColor3 = Color3.fromRGB(90, 200, 130)
                e.btn.BackgroundColor3 = Color3.fromRGB(32, 32, 40):Lerp(Color3.fromRGB(120, 130, 255), 0.25)
                e.lbl.TextColor3 = Color3.fromRGB(235, 235, 240)
            else
                e.dot.BackgroundColor3 = Color3.fromRGB(140, 140, 155)
                e.btn.BackgroundColor3 = Color3.fromRGB(32, 32, 40)
                e.lbl.TextColor3 = Color3.fromRGB(140, 140, 155)
            end
            if locked then
                e.btn.BackgroundTransparency = 0.6
                e.lbl.TextColor3 = Color3.fromRGB(140, 140, 155)
            else
                e.btn.BackgroundTransparency = 0
            end
        end
        task.wait(0.3)
    end
end)

--=============================================================
-- 23. KEYBINDS
--=============================================================
UserInputService.InputBegan:Connect(function(input, processed)
    if processed then return end
    if input.KeyCode == Config.KeybindFling then
        Flags.FlingAll = not Flags.FlingAll
        if Flags.FlingAll then start_fling() else stop_fling() end
        log_toggle("FlingAll " .. (Flags.FlingAll and "ON" or "OFF"))
    elseif input.KeyCode == Config.KeybindPanel then
        QuickPanel.Visible = not QuickPanel.Visible
    end
end)

--=============================================================
-- 24. CLEANUP Y ANTI-AFK
--=============================================================
LocalPlayer.CharacterAdded:Connect(function()
    task.wait(1)
    if Flags.FlingAll then
        Flags.FlingAll = false
        stop_fling()
    end
    if Flags.Fly then stop_fly(); Flags.Fly = false end
    if Flags.Noclip and not Flags.AutoFarm then start_noclip() end
    apply_speed(); apply_jump()
end)

task.spawn(function()
    LocalPlayer.Idled:Connect(function()
        if Flags.AntiAFK then
            VirtualUser:CaptureController()
            VirtualUser:ClickButton2(Vector2.zero)
        end
    end)
end)

--=============================================================
-- 25. NOTIFICACIÓN DE CARGA
--=============================================================
WindUI:Notify({
    Title = "NexusHub Cargado",
    Content = "Bienvenido, " .. LocalPlayer.Name .. ". La interfaz está lista.",
    Duration = 5
})
