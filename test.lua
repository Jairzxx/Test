--[[
    ╔══════════════════════════════════════════════════════════════╗
    ║      NexusHub — MM2 Multi-Role Suite                         ║
    ║      Version: 2.0.0                                          ║
    ║      Author:  Nyx                                            ║
    ║      Executors (PC): Real, Xeno                              ║
    ║      Keybinds: RightShift (fling) / RightControl (panel)     ║
    ╚══════════════════════════════════════════════════════════════╝
]]

--=============================================================
-- SERVICES
--=============================================================

local Players           = game:GetService("Players")
local RunService        = game:GetService("RunService")
local UserInputService  = game:GetService("UserInputService")
local TweenService      = game:GetService("TweenService")
local HttpService       = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace         = game:GetService("Workspace")
local CoreGui           = game:GetService("CoreGui")
local LocalPlayer       = Players.LocalPlayer

--=============================================================
-- CONFIG
--=============================================================

local Config = {
    Version        = "2.0.0",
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
    CoinSearchInterval = 2,
}

--=============================================================
-- PALETTE
--=============================================================

local Palette = {
    bg       = Color3.fromRGB(18, 18, 22),
    bg2      = Color3.fromRGB(24, 24, 30),
    bg3      = Color3.fromRGB(32, 32, 40),
    stroke   = Color3.fromRGB(45, 45, 55),
    text     = Color3.fromRGB(235, 235, 240),
    text_dim = Color3.fromRGB(140, 140, 155),
    accent   = Color3.fromRGB(120, 130, 255),
    accent2  = Color3.fromRGB(160, 110, 255),
    success  = Color3.fromRGB(90, 200, 130),
    danger   = Color3.fromRGB(230, 90, 90),
    warn     = Color3.fromRGB(255, 180, 80),
    murderer = Color3.fromRGB(220, 70, 70),
    sheriff  = Color3.fromRGB(80, 150, 255),
    innocent = Color3.fromRGB(90, 200, 130),
    coin     = Color3.fromRGB(255, 210, 80),
}

--=============================================================
-- STATE + FLAGS
--=============================================================

local state = {
    start_time    = tick(),
    executor_name = "Unknown",
    ui_parent     = nil,
    my_role       = "Unknown",
    fling_conn    = nil,
    saved_cframe  = nil,
    esp_conn      = nil,
    role_conn     = nil,
    noclip_conn   = nil,
    fly_conn      = nil,
    farm_conn     = nil,
    aim_conn      = nil,
    esp_objects   = {},
    tracer_objects= {},
    coin_cache    = {},
}

local Flags = {
    -- troll
    FlingAll      = false,
    -- murderer
    KillAll       = false,
    KillAura      = false,
    AutoKnife     = false,
    KnifeTP       = false,
    TargetPriority= "Nearest",
    -- sheriff
    AutoShoot     = false,
    Aimbot        = false,
    SilentAim     = false,
    Prediction    = true,
    AutoDodge     = false,
    -- innocent
    AutoAvoid     = false,
    -- esp
    EspMurderer   = false,
    EspSheriff    = false,
    EspInnocent   = false,
    EspCoins      = false,
    EspGun        = false,
    EspKnife      = false,
    Tracers       = false,
    ShowDistance  = false,
    -- movement
    SpeedHack     = false,
    SpeedValue    = 30,
    JumpPower     = false,
    JumpValue     = 100,
    InfiniteJump  = false,
    Fly           = false,
    Noclip        = false,
    -- farm
    AutoFarm      = false,
    AutoPickup    = false,
    -- automation
    AutoEquip     = false,
    RoundNotifier = false,
    AntiAFK       = false,
    AutoRejoin    = false,
}

--=============================================================
-- HELPERS
--=============================================================

local function make(class, props, children)
    local inst = Instance.new(class)
    for k, v in pairs(props or {}) do
        if k ~= "Parent" then inst[k] = v end
    end
    for _, child in ipairs(children or {}) do child.Parent = inst end
    if props and props.Parent then inst.Parent = props.Parent end
    return inst
end

local function corner(r) return make("UICorner", { CornerRadius = UDim.new(0, r) }) end
local function stroke(c, t) return make("UIStroke", { Color = c or Palette.stroke, Thickness = t or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }) end

local function tween(inst, t, props, style)
    local ti = TweenInfo.new(t or 0.2, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    local tw = TweenService:Create(inst, ti, props); tw:Play(); return tw
end

local function is_alive(player)
    if not player or not player.Character then return false end
    local hum = player.Character:FindFirstChildOfClass("Humanoid")
    return hum and hum.Health > 0
end

local function get_hrp(player)
    if not player or not player.Character then return nil end
    return player.Character:FindFirstChild("HumanoidRootPart")
end

--=============================================================
-- UI PARENT / EXECUTOR / REQUEST
--=============================================================

local function resolve_ui_parent()
    if gethui then
        local ok, hui = pcall(gethui)
        if ok and hui then return hui end
    end
    if get_hidden_gui then
        local ok, hui = pcall(get_hidden_gui)
        if ok and hui then return hui end
    end
    return CoreGui
end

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

local function get_request_fn()
    if syn and syn.request then return syn.request end
    if http and http.request then return http.request end
    if http_request then return http_request end
    if request then return request end
    return nil
end

state.ui_parent     = resolve_ui_parent()
state.executor_name = detect_executor()

--=============================================================
-- ROLE DETECTION
--=============================================================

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
    if role == "Murderer" then return Palette.murderer end
    if role == "Sheriff"  then return Palette.sheriff  end
    if role == "Innocent" then return Palette.innocent end
    return Palette.text_dim
end

--=============================================================
-- REMOTE DISCOVERY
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

--=============================================================
-- WEBHOOK
--=============================================================

local function session_string()
    local total = math.floor(tick() - state.start_time)
    return string.format("%dm %02ds", math.floor(total / 60), total % 60)
end

local function iso_timestamp() return os.date("!%Y-%m-%dT%H:%M:%SZ") end

local function send_webhook(payload)
    if not Config.WebhookURL or Config.WebhookURL == "" then return end
    local req = get_request_fn()
    if not req then return end
    task.spawn(function()
        pcall(function()
            req({ Url = Config.WebhookURL, Method = "POST",
                Headers = { ["Content-Type"] = "application/json" },
                Body = HttpService:JSONEncode(payload) })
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
    send_webhook({ username = "NexusHub",
        embeds = {{ title = title, color = color, description = desc,
            fields = base_fields(),
            footer = { text = "NexusHub v" .. Config.Version },
            timestamp = iso_timestamp() }} })
end

local function log_execution() log_embed("🟢 Script Ejecutado", 3066993, ("**%s** cargó NexusHub."):format(LocalPlayer.Name)) end
local function log_heartbeat() log_embed("🕒 Sesión Activa",   9807270, "Heartbeat automático.") end
local function log_toggle(a)   log_embed("⚡ " .. a, (a:find("ON") and 3447003) or 15158332, ("**%s** cambió un flag."):format(LocalPlayer.Name)) end
local function log_report(t)   log_embed("📩 Nuevo Reporte",   15105570, "```\n" .. tostring(t) .. "\n```") end

task.spawn(log_execution)
task.spawn(function()
    while task.wait(Config.HeartbeatMin * 60) do
        if LocalPlayer.Parent then log_heartbeat() else break end
    end
end)

--=============================================================
-- ESP SYSTEM
--=============================================================

local function esp_label_for(player, role)
    local txt = player.Name
    if Flags.ShowDistance then
        local my_root = get_hrp(LocalPlayer)
        local t_root  = get_hrp(player)
        if my_root and t_root then
            txt = txt .. (" [%dm]"):format(math.floor((my_root.Position - t_root.Position).Magnitude))
        end
    end
    return ("[%s] %s"):format(role, txt)
end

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
                lbl.TextColor3 = Palette.coin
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

local function update_tracers()
    local cam = Workspace.CurrentCamera
    if not cam then return end
    local view = cam.ViewportSize

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and Flags.Tracers and is_alive(plr) then
            local role = role_of(plr)
            local show = (role == "Murderer" and Flags.EspMurderer)
                      or (role == "Sheriff"  and Flags.EspSheriff)
                      or (role == "Innocent" and Flags.EspInnocent)
            if show then
                local head = plr.Character:FindFirstChild("Head")
                if head then
                    local screen, onscreen = cam:WorldToViewportPoint(head.Position)
                    if onscreen then
                        if not state.tracer_objects[plr] then
                            local f = Instance.new("Frame")
                            f.BackgroundColor3 = role_color(role)
                            f.BorderSizePixel = 0
                            f.AnchorPoint = Vector2.new(0, 0.5)
                            f.ZIndex = 10
                            f.Parent = screen_gui
                            state.tracer_objects[plr] = f
                        end
                        local origin = Vector2.new(view.X / 2, view.Y)
                        local target = Vector2.new(screen.X, screen.Y)
                        local delta = target - origin
                        local dist = delta.Magnitude
                        local angle = math.deg(math.atan2(delta.Y, delta.X))
                        local tr = state.tracer_objects[plr]
                        tr.Position = UDim2.fromOffset(origin.X, origin.Y)
                        tr.Size = UDim2.fromOffset(dist, 1)
                        tr.Rotation = angle
                        tr.BackgroundColor3 = role_color(role)
                        tr.Visible = true
                    else
                        if state.tracer_objects[plr] then state.tracer_objects[plr].Visible = false end
                    end
                end
            else
                if state.tracer_objects[plr] then state.tracer_objects[plr].Visible = false end
            end
        else
            if state.tracer_objects[plr] then state.tracer_objects[plr].Visible = false end
        end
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
                    esp.label.Text = esp_label_for(plr, role)
                    esp.label.TextColor3 = role_color(role)
                end
            else
                clear_esp(plr)
            end
        end
    end
    update_tracers()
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
    if state.tracer_objects[plr] then state.tracer_objects[plr]:Destroy() end
    state.tracer_objects[plr] = nil
end)

--=============================================================
-- MOVEMENT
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
-- TELEPORTS
--=============================================================

local function teleport_to(pos)
    local hrp = get_hrp(LocalPlayer)
    if hrp then hrp.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0)) end
end

local function tp_to_player(plr)
    local hrp = get_hrp(plr)
    if hrp then teleport_to(hrp.Position) end
end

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

--=============================================================
-- AUTOFARM (walk + noclip)
--=============================================================

local function farm_step()
    local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
    local my = get_hrp(LocalPlayer)
    if not hum or not my then return end

    local coin = find_nearest_coin()
    if not coin then return end

    local dist = (coin.Position - my.Position).Magnitude
    if dist < 4 then
        -- ya está encima, el server da la moneda por proximidad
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
    start_noclip() -- noclip automático mientras farmea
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
-- AIM SYSTEM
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
-- ROLE ACTIONS
--=============================================================

local function do_kill(target)
    if not target or not target.Character then return end
    local remote = Remotes.Knife
    local hrp = get_hrp(target)
    if not remote or not hrp then return end
    pcall(function()
        if remote:IsA("RemoteEvent") then remote:FireServer(target, hrp) end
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
-- FLING (SkidFling)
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
-- START LOOPS
--=============================================================

esp_loop()
role_loop()

--=============================================================
-- UI: ROOT
--=============================================================

local screen_gui = make("ScreenGui", {
    Name = "NexusHubUI", ResetOnSpawn = false, IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = state.ui_parent,
})

--=============================================================
-- FLOATING QUICK PANEL
--=============================================================

local panel = make("Frame", {
    Name = "QuickPanel",
    Size = UDim2.fromOffset(180, 420),
    Position = UDim2.new(1, -200, 0.5, -210),
    BackgroundColor3 = Palette.bg, BorderSizePixel = 0,
    Active = true, Draggable = true, Parent = screen_gui,
}, { corner(8), stroke(Palette.stroke, 1) })

local panel_header = make("TextLabel", {
    Size = UDim2.new(1, 0, 0, 26),
    BackgroundTransparency = 1,
    Text = "NEXUS — QUICK", Font = Enum.Font.GothamBold,
    TextSize = 11, TextColor3 = Palette.text, Parent = panel,
})

local panel_list = make("Frame", {
    Size = UDim2.new(1, -12, 1, -54),
    Position = UDim2.fromOffset(6, 28),
    BackgroundTransparency = 1, Parent = panel,
})

local panel_buttons = {}
local panel_y = 0

local function make_quick(label, flag, role_req)
    local btn = make("TextButton", {
        Size = UDim2.new(1, 0, 0, 26),
        Position = UDim2.fromOffset(0, panel_y),
        BackgroundColor3 = Palette.bg3, Text = "", AutoButtonColor = false,
        BorderSizePixel = 0, Parent = panel_list,
    }, { corner(5), stroke(Palette.stroke, 1) })
    panel_y += 30

    local dot = make("Frame", {
        Size = UDim2.fromOffset(6, 6), Position = UDim2.fromOffset(8, 10),
        BackgroundColor3 = Palette.text_dim, BorderSizePixel = 0, Parent = btn,
    }, { corner(3) })

    local lbl = make("TextLabel", {
        Size = UDim2.new(1, -20, 1, 0), Position = UDim2.fromOffset(20, 0),
        BackgroundTransparency = 1, Text = label, Font = Enum.Font.GothamMedium,
        TextSize = 10, TextColor3 = Palette.text, TextXAlignment = Enum.TextXAlignment.Left, Parent = btn,
    })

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

make_quick("AUTO-SHOOT", "AutoShoot", "Sheriff")
make_quick("AIMBOT",     "Aimbot",    "Sheriff")
make_quick("KILL ALL",   "KillAll",   "Murderer")
make_quick("AUTO-KNIFE", "AutoKnife", "Murderer")
make_quick("ESP MURD",   "EspMurderer",  nil)
make_quick("ESP SHER",   "EspSheriff",   nil)
make_quick("ESP INNO",   "EspInnocent",  nil)
make_quick("FLING",      "FlingAll",     nil)
make_quick("FARM",       "AutoFarm",     nil)
make_quick("AVOID",      "AutoAvoid", "Innocent")
make_quick("NOCLIP",     "Noclip",       nil)
make_quick("FLY",        "Fly",          nil)

-- panel footer (menu + eye)
local footer = make("Frame", {
    Size = UDim2.new(1, -12, 0, 22),
    Position = UDim2.new(0, 6, 1, -26),
    BackgroundTransparency = 1, Parent = panel,
})

local menu_btn = make("TextButton", {
    Size = UDim2.new(0.5, -3, 1, 0),
    BackgroundColor3 = Palette.bg3, Text = "≡ MENU", TextColor3 = Palette.text,
    Font = Enum.Font.GothamBold, TextSize = 9, AutoButtonColor = false,
    BorderSizePixel = 0, Parent = footer,
}, { corner(4), stroke(Palette.stroke, 1) })

local eye_btn = make("TextButton", {
    Size = UDim2.new(0.5, -3, 1, 0), Position = UDim2.new(0.5, 3, 0, 0),
    BackgroundColor3 = Palette.bg3, Text = "◉ HIDE", TextColor3 = Palette.text,
    Font = Enum.Font.GothamBold, TextSize = 9, AutoButtonColor = false,
    BorderSizePixel = 0, Parent = footer,
}, { corner(4), stroke(Palette.stroke, 1) })

-- refresh quick buttons visual
task.spawn(function()
    while panel.Parent do
        for flag, e in pairs(panel_buttons) do
            local locked = e.role_req and state.my_role ~= e.role_req
            if Flags[flag] then
                e.dot.BackgroundColor3 = Palette.success
                e.btn.BackgroundColor3 = Palette.bg3:Lerp(Palette.accent, 0.25)
                e.lbl.TextColor3 = Palette.text
            else
                e.dot.BackgroundColor3 = Palette.text_dim
                e.btn.BackgroundColor3 = Palette.bg3
                e.lbl.TextColor3 = Palette.text_dim
            end
            if locked then
                e.btn.BackgroundTransparency = 0.6
                e.lbl.TextColor3 = Palette.text_dim
            else
                e.btn.BackgroundTransparency = 0
            end
        end
        task.wait(0.3)
    end
end)

--=============================================================
-- MAIN MENU WINDOW
--=============================================================

local WINDOW_W, WINDOW_H = 560, 420

local main = make("Frame", {
    Name = "Main",
    Size = UDim2.fromOffset(WINDOW_W, WINDOW_H),
    Position = UDim2.new(0.5, -WINDOW_W/2, 0.5, -WINDOW_H/2),
    BackgroundColor3 = Palette.bg, BorderSizePixel = 0,
    Active = true, Draggable = true, Visible = false, Parent = screen_gui,
}, { corner(10), stroke(Palette.stroke, 1) })

make("Frame", {
    Size = UDim2.new(1, 0, 0, 120),
    BackgroundColor3 = Palette.accent, BackgroundTransparency = 0.92,
    BorderSizePixel = 0, Parent = main,
}, { corner(10),
    make("UIGradient", {
        Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.85), NumberSequenceKeypoint.new(1, 1) }),
        Rotation = 90 }) })

local titlebar = make("Frame", { Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 1, Parent = main })

make("TextLabel", {
    Size = UDim2.new(1, -120, 0, 44), Position = UDim2.fromOffset(18, 0),
    BackgroundTransparency = 1, Text = "NEXUS", Font = Enum.Font.GothamBold,
    TextSize = 16, TextColor3 = Palette.text, TextXAlignment = Enum.TextXAlignment.Left, Parent = titlebar,
})
make("TextLabel", {
    Size = UDim2.new(1, -120, 0, 44), Position = UDim2.fromOffset(74, 0),
    BackgroundTransparency = 1, Text = "HUB", Font = Enum.Font.GothamMedium,
    TextSize = 11, TextColor3 = Palette.text_dim, TextXAlignment = Enum.TextXAlignment.Left, Parent = titlebar,
})

local status_dot = make("Frame", {
    Size = UDim2.fromOffset(8, 8), Position = UDim2.new(1, -110, 0, 18),
    BackgroundColor3 = Palette.text_dim, BorderSizePixel = 0, Parent = titlebar,
}, { corner(4) })

local status_label = make("TextLabel", {
    Size = UDim2.fromOffset(80, 20), Position = UDim2.new(1, -100, 0, 12),
    BackgroundTransparency = 1, Text = "IDLE", Font = Enum.Font.GothamMedium,
    TextSize = 10, TextColor3 = Palette.text_dim, TextXAlignment = Enum.TextXAlignment.Left, Parent = titlebar,
})

local close_btn = make("TextButton", {
    Size = UDim2.fromOffset(20, 20), Position = UDim2.new(1, -30, 0, 12),
    BackgroundColor3 = Palette.bg3, Text = "×", TextColor3 = Palette.text_dim,
    Font = Enum.Font.GothamBold, TextSize = 16, AutoButtonColor = false,
    BorderSizePixel = 0, Parent = titlebar,
}, { corner(4) })
close_btn.MouseEnter:Connect(function() tween(close_btn, 0.15, { BackgroundColor3 = Palette.danger, TextColor3 = Palette.text }) end)
close_btn.MouseLeave:Connect(function() tween(close_btn, 0.15, { BackgroundColor3 = Palette.bg3, TextColor3 = Palette.text_dim }) end)
close_btn.MouseButton1Click:Connect(function() main.Visible = false end)

-- sidebar
local sidebar = make("Frame", {
    Size = UDim2.new(0, 140, 1, -60), Position = UDim2.fromOffset(8, 50),
    BackgroundColor3 = Palette.bg2, BorderSizePixel = 0, Parent = main,
}, { corner(8) })

local tabs_def = {
    { id = "role",     label = "Role",     icon = "◈" },
    { id = "visual",   label = "Visual",   icon = "◉" },
    { id = "aim",      label = "Aim",      icon = "◎" },
    { id = "movement", label = "Movement", icon = "➤" },
    { id = "farm",     label = "Farm",     icon = "◆" },
    { id = "auto",     label = "Auto",     icon = "⚙" },
    { id = "fling",    label = "Fling",    icon = "⚡" },
    { id = "settings", label = "Config",   icon = "☰" },
    { id = "report",   label = "Report",   icon = "✎" },
    { id = "about",    label = "Info",     icon = "ℹ" },
}

local tab_buttons = {}
local current_tab = "role"

for i, t in ipairs(tabs_def) do
    local btn = make("TextButton", {
        Size = UDim2.new(1, -16, 0, 30), Position = UDim2.fromOffset(8, 6 + (i-1) * 34),
        BackgroundColor3 = Palette.bg3, BackgroundTransparency = 1, Text = "",
        AutoButtonColor = false, BorderSizePixel = 0, Parent = sidebar,
    }, { corner(6) })
    local icon = make("TextLabel", {
        Size = UDim2.fromOffset(24, 30), Position = UDim2.fromOffset(10, 0),
        BackgroundTransparency = 1, Text = t.icon, Font = Enum.Font.GothamBold,
        TextSize = 12, TextColor3 = Palette.text_dim, Parent = btn,
    })
    local lbl = make("TextLabel", {
        Size = UDim2.new(1, -40, 1, 0), Position = UDim2.fromOffset(36, 0),
        BackgroundTransparency = 1, Text = t.label, Font = Enum.Font.GothamMedium,
        TextSize = 11, TextColor3 = Palette.text_dim, TextXAlignment = Enum.TextXAlignment.Left, Parent = btn,
    })
    tab_buttons[t.id] = { btn = btn, icon = icon, lbl = lbl }
    btn.MouseEnter:Connect(function() if current_tab ~= t.id then tween(btn, 0.15, { BackgroundTransparency = 0.85 }) end end)
    btn.MouseLeave:Connect(function() if current_tab ~= t.id then tween(btn, 0.15, { BackgroundTransparency = 1 }) end end)
end

local content = make("Frame", {
    Size = UDim2.new(1, -164, 1, -60), Position = UDim2.fromOffset(156, 50),
    BackgroundColor3 = Palette.bg2, BorderSizePixel = 0, Parent = main,
}, { corner(8) })

local pages = {}
local function make_page(id)
    local page = make("Frame", {
        Size = UDim2.new(1, -20, 1, -20), Position = UDim2.fromOffset(10, 10),
        BackgroundTransparency = 1, Visible = false, Parent = content,
    })
    pages[id] = page
    return page
end

local function set_tab(id)
    current_tab = id
    for tid, t in pairs(tab_buttons) do
        if tid == id then
            tween(t.btn, 0.15, { BackgroundTransparency = 0, BackgroundColor3 = Palette.bg3 })
            tween(t.icon, 0.15, { TextColor3 = Palette.accent })
            tween(t.lbl,  0.15, { TextColor3 = Palette.text })
        else
            tween(t.btn, 0.15, { BackgroundTransparency = 1 })
            tween(t.icon, 0.15, { TextColor3 = Palette.text_dim })
            tween(t.lbl,  0.15, { TextColor3 = Palette.text_dim })
        end
    end
    for pid, page in pairs(pages) do page.Visible = (pid == id) end
end

for _, t in ipairs(tabs_def) do
    tab_buttons[t.id].btn.MouseButton1Click:Connect(function() set_tab(t.id) end)
end

--=============================================================
-- WIDGET HELPERS
--=============================================================

local function make_toggle(parent, label, y, flag, on_change)
    local card = make("Frame", {
        Size = UDim2.new(1, 0, 0, 40), Position = UDim2.fromOffset(0, y),
        BackgroundColor3 = Palette.bg3, BorderSizePixel = 0, Parent = parent,
    }, { corner(6), stroke(Palette.stroke, 1) })

    make("TextLabel", {
        Size = UDim2.new(1, -70, 1, 0), Position = UDim2.fromOffset(14, 0),
        BackgroundTransparency = 1, Text = label, Font = Enum.Font.GothamMedium,
        TextSize = 11, TextColor3 = Palette.text, TextXAlignment = Enum.TextXAlignment.Left, Parent = card,
    })

    local bg = make("Frame", {
        Size = UDim2.fromOffset(38, 18), Position = UDim2.new(1, -50, 0.5, -9),
        BackgroundColor3 = Palette.bg, BorderSizePixel = 0, Parent = card,
    }, { corner(9), stroke(Palette.stroke, 1) })

    local knob = make("Frame", {
        Size = UDim2.fromOffset(12, 12), Position = UDim2.fromOffset(3, 3),
        BackgroundColor3 = Palette.text_dim, BorderSizePixel = 0, Parent = bg,
    }, { corner(6) })

    local hit = make("TextButton", {
        Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "", Parent = card,
    })

    local function refresh()
        if Flags[flag] then
            tween(bg, 0.15, { BackgroundColor3 = Palette.accent })
            tween(knob, 0.15, { Position = UDim2.fromOffset(21, 3), BackgroundColor3 = Palette.text })
        else
            tween(bg, 0.15, { BackgroundColor3 = Palette.bg })
            tween(knob, 0.15, { Position = UDim2.fromOffset(3, 3), BackgroundColor3 = Palette.text_dim })
        end
    end
    refresh()

    hit.MouseButton1Click:Connect(function()
        Flags[flag] = not Flags[flag]
        refresh()
        log_toggle(string.format("%s %s", flag, Flags[flag] and "ON" or "OFF"))
        if on_change then on_change(Flags[flag]) end
    end)

    -- sync every 0.3s if changed externally
    task.spawn(function()
        while card.Parent do
            refresh()
            task.wait(0.4)
        end
    end)

    return card
end

local function make_dropdown(parent, label, y, options, current, callback)
    local card = make("Frame", {
        Size = UDim2.new(1, 0, 0, 40), Position = UDim2.fromOffset(0, y),
        BackgroundColor3 = Palette.bg3, BorderSizePixel = 0, Parent = parent,
    }, { corner(6), stroke(Palette.stroke, 1) })

    make("TextLabel", {
        Size = UDim2.new(1, -170, 1, 0), Position = UDim2.fromOffset(14, 0),
        BackgroundTransparency = 1, Text = label, Font = Enum.Font.GothamMedium,
        TextSize = 11, TextColor3 = Palette.text, TextXAlignment = Enum.TextXAlignment.Left, Parent = card,
    })

    local vb = make("TextButton", {
        Size = UDim2.fromOffset(140, 26), Position = UDim2.new(1, -152, 0.5, -13),
        BackgroundColor3 = Palette.bg, Text = current, TextColor3 = Palette.accent,
        Font = Enum.Font.GothamBold, TextSize = 10, AutoButtonColor = false,
        BorderSizePixel = 0, Parent = card,
    }, { corner(4), stroke(Palette.stroke, 1) })

    local idx = 1
    for i, o in ipairs(options) do if o == current then idx = i end end
    vb.MouseButton1Click:Connect(function()
        idx = idx + 1; if idx > #options then idx = 1 end
        vb.Text = options[idx]
        callback(options[idx])
    end)

    return card
end

local function make_slider(parent, label, y, min_v, max_v, initial, callback)
    local card = make("Frame", {
        Size = UDim2.new(1, 0, 0, 60), Position = UDim2.fromOffset(0, y),
        BackgroundColor3 = Palette.bg3, BorderSizePixel = 0, Parent = parent,
    }, { corner(6), stroke(Palette.stroke, 1) })

    make("TextLabel", {
        Size = UDim2.new(1, -100, 0, 20), Position = UDim2.fromOffset(14, 8),
        BackgroundTransparency = 1, Text = label, Font = Enum.Font.GothamBold,
        TextSize = 11, TextColor3 = Palette.text, TextXAlignment = Enum.TextXAlignment.Left, Parent = card,
    })

    local val_lbl = make("TextLabel", {
        Size = UDim2.fromOffset(60, 20), Position = UDim2.new(1, -74, 0, 8),
        BackgroundTransparency = 1, Text = tostring(initial), Font = Enum.Font.GothamBold,
        TextSize = 11, TextColor3 = Palette.accent, TextXAlignment = Enum.TextXAlignment.Right, Parent = card,
    })

    local bar_bg = make("Frame", {
        Size = UDim2.new(1, -28, 0, 6), Position = UDim2.fromOffset(14, 40),
        BackgroundColor3 = Palette.bg, BorderSizePixel = 0, Parent = card,
    }, { corner(3) })

    local rel0 = math.clamp((initial - min_v) / (max_v - min_v), 0, 1)
    local bar_fill = make("Frame", {
        Size = UDim2.new(rel0, 0, 1, 0), BackgroundColor3 = Palette.accent,
        BorderSizePixel = 0, Parent = bar_bg,
    }, { corner(3) })

    local hit = make("TextButton", {
        Size = UDim2.new(1, 0, 0, 16), Position = UDim2.new(0, 0, 0.5, -8),
        BackgroundTransparency = 1, Text = "", Parent = bar_bg,
    })

    local dragging_here = false
    local function apply(x)
        local rel = math.clamp((x - bar_bg.AbsolutePosition.X) / bar_bg.AbsoluteSize.X, 0, 1)
        local v = math.floor(min_v + (max_v - min_v) * rel)
        val_lbl.Text = tostring(v)
        tween(bar_fill, 0.1, { Size = UDim2.new(rel, 0, 1, 0) })
        callback(v)
    end

    hit.MouseButton1Down:Connect(function() dragging_here = true; apply(UserInputService:GetMouseLocation().X) end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging_here and input.UserInputType == Enum.UserInputType.MouseMovement then apply(input.Position.X) end
    end)
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then dragging_here = false end
    end)

    return card
end

local function section(parent, title, y, color)
    local f = make("Frame", { Size = UDim2.new(1, 0, 0, 18), Position = UDim2.fromOffset(0, y),
        BackgroundTransparency = 1, Parent = parent })
    make("TextLabel", {
        Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = title,
        Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = color or Palette.accent,
        TextXAlignment = Enum.TextXAlignment.Left, Parent = f,
    })
    return f
end

--=============================================================
-- PAGE: ROLE
--=============================================================

local page_role = make_page("role")

local role_badge = make("TextLabel", {
    Size = UDim2.new(1, 0, 0, 36), BackgroundColor3 = Palette.bg3,
    BorderSizePixel = 0, Text = "DETECTANDO ROL...", Font = Enum.Font.GothamBold,
    TextSize = 13, TextColor3 = Palette.text, Parent = page_role,
}, { corner(6), stroke(Palette.stroke, 1) })

local role_scroll = make("ScrollingFrame", {
    Size = UDim2.new(1, 0, 1, -44), Position = UDim2.fromOffset(0, 44),
    BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4,
    ScrollBarImageColor3 = Palette.accent, CanvasSize = UDim2.new(0, 0, 0, 700),
    Parent = page_role,
})

local y = 0
section(role_scroll, "MURDERER", y, Palette.murderer); y += 20
make_toggle(role_scroll, "Kill All",   y, "KillAll");   y += 44
make_toggle(role_scroll, "Kill Aura",  y, "KillAura");  y += 44
make_toggle(role_scroll, "Auto Knife", y, "AutoKnife"); y += 44
make_toggle(role_scroll, "Knife TP",   y, "KnifeTP");   y += 44
make_dropdown(role_scroll, "Target Priority", y, { "Nearest", "Farthest", "Sheriff", "Random" }, Flags.TargetPriority, function(v) Flags.TargetPriority = v end)
y += 50

section(role_scroll, "SHERIFF", y, Palette.sheriff); y += 20
make_toggle(role_scroll, "Auto Shoot", y, "AutoShoot"); y += 44
make_toggle(role_scroll, "Aimbot",     y, "Aimbot");    y += 44
make_toggle(role_scroll, "Silent Aim", y, "SilentAim"); y += 44
make_toggle(role_scroll, "Prediction", y, "Prediction");y += 44
make_toggle(role_scroll, "Auto Dodge", y, "AutoDodge"); y += 44

section(role_scroll, "INNOCENT", y, Palette.innocent); y += 20
make_toggle(role_scroll, "Auto Avoid", y, "AutoAvoid"); y += 44

section(role_scroll, "ESP (ALL ROLES)", y, Palette.accent); y += 20
make_toggle(role_scroll, "ESP Murderer", y, "EspMurderer"); y += 44
make_toggle(role_scroll, "ESP Sheriff",  y, "EspSheriff");  y += 44
make_toggle(role_scroll, "ESP Innocent", y, "EspInnocent"); y += 44

role_scroll.CanvasSize = UDim2.new(0, 0, 0, y + 20)

task.spawn(function()
    while role_badge.Parent do
        local role = state.my_role
        role_badge.Text = "ROLE: " .. role:upper()
        role_badge.TextColor3 = role_color(role)
        task.wait(1)
    end
end)

--=============================================================
-- PAGE: VISUAL
--=============================================================

local page_visual = make_page("visual")
local vy = 0
section(page_visual, "ESP", vy); vy += 20
make_toggle(page_visual, "ESP Murderer", vy, "EspMurderer"); vy += 44
make_toggle(page_visual, "ESP Sheriff",  vy, "EspSheriff");  vy += 44
make_toggle(page_visual, "ESP Innocent", vy, "EspInnocent"); vy += 44
make_toggle(page_visual, "ESP Coins",    vy, "EspCoins", function(on) if not on then clear_coin_esp() end end); vy += 44
make_toggle(page_visual, "ESP Gun",      vy, "EspGun");      vy += 44
make_toggle(page_visual, "ESP Knife",    vy, "EspKnife");    vy += 44
make_toggle(page_visual, "Tracers",      vy, "Tracers");     vy += 44
make_toggle(page_visual, "Show Distance",vy, "ShowDistance");vy += 44

--=============================================================
-- PAGE: AIM
--=============================================================

local page_aim = make_page("aim")
local ay = 0
section(page_aim, "AIM CONFIG", ay); ay += 20
make_toggle(page_aim, "Aimbot",     ay, "Aimbot");     ay += 44
make_toggle(page_aim, "Auto Shoot", ay, "AutoShoot");  ay += 44
make_toggle(page_aim, "Silent Aim", ay, "SilentAim");  ay += 44
make_toggle(page_aim, "Prediction", ay, "Prediction"); ay += 44
make_slider(page_aim, "Aimbot Smooth", ay, 1, 100, math.floor(Config.AimbotSmooth * 100), function(v) Config.AimbotSmooth = v / 100 end); ay += 64
make_slider(page_aim, "Aimbot FOV",    ay, 50, 1000, Config.AimbotFOV, function(v) Config.AimbotFOV = v end); ay += 64

--=============================================================
-- PAGE: MOVEMENT
--=============================================================

local page_mv = make_page("movement")
local my = 0
section(page_mv, "MOVEMENT", my); my += 20
make_toggle(page_mv, "Speed Hack", my, "SpeedHack", apply_speed); my += 44
make_slider(page_mv, "Speed Value", my, 16, 200, Flags.SpeedValue, function(v) Flags.SpeedValue = v; apply_speed() end); my += 64
make_toggle(page_mv, "Jump Power", my, "JumpPower", apply_jump); my += 44
make_slider(page_mv, "Jump Value", my, 50, 500, Flags.JumpValue, function(v) Flags.JumpValue = v; apply_jump() end); my += 64
make_toggle(page_mv, "Infinite Jump", my, "InfiniteJump"); my += 44
make_toggle(page_mv, "Noclip", my, "Noclip", function(on) if on then start_noclip() else if not Flags.AutoFarm then stop_noclip() end end end); my += 44
make_toggle(page_mv, "Fly", my, "Fly", function(on) if on then start_fly() else stop_fly() end end); my += 44

--=============================================================
-- PAGE: FARM
--=============================================================

local page_farm = make_page("farm")
local fy = 0
section(page_farm, "AUTOFARM (walk + noclip)", fy); fy += 20
make_toggle(page_farm, "Auto Farm", fy, "AutoFarm", function(on) if on then start_farm() else stop_farm() end end); fy += 44
make_toggle(page_farm, "Auto Pickup", fy, "AutoPickup"); fy += 44
make_toggle(page_farm, "Noclip (manual)", fy, "Noclip", function(on) if on then start_noclip() else if not Flags.AutoFarm then stop_noclip() end end end); fy += 44
make_slider(page_farm, "Farm Delay (ms)", fy, 50, 500, math.floor(Config.FarmDelay * 1000), function(v) Config.FarmDelay = v / 1000 end); fy += 64

make("TextLabel", {
    Size = UDim2.new(1, 0, 0, 40), Position = UDim2.fromOffset(0, fy),
    BackgroundTransparency = 1, Text = "El farm usa caminata + noclip automático. Se cancela al desactivar.",
    Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = Palette.text_dim,
    TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, Parent = page_farm,
})

--=============================================================
-- PAGE: AUTO
--=============================================================

local page_auto = make_page("auto")
local oy = 0
section(page_auto, "AUTOMATION", oy); oy += 20
make_toggle(page_auto, "Auto Equip",      oy, "AutoEquip");      oy += 44
make_toggle(page_auto, "Round Notifier",  oy, "RoundNotifier");  oy += 44
make_toggle(page_auto, "Anti-AFK",        oy, "AntiAFK");        oy += 44
make_toggle(page_auto, "Auto Rejoin",     oy, "AutoRejoin");     oy += 44

--=============================================================
-- PAGE: FLING
--=============================================================

local page_fling = make_page("fling")
local gly = 0
section(page_fling, "TROLL", gly); gly += 20
make_toggle(page_fling, "Fling All", gly, "FlingAll", function(on) if on then start_fling() else stop_fling() end end); gly += 44
make_slider(page_fling, "Fling Power", gly, 100, 2000, Config.FlingPower, function(v) Config.FlingPower = v end); gly += 64
make_slider(page_fling, "Fling Delay (ms)", gly, 20, 300, math.floor(Config.FlingDelay * 1000), function(v) Config.FlingDelay = v / 1000 end); gly += 64

--=============================================================
-- PAGE: SETTINGS
--=============================================================

local page_settings = make_page("settings")
local sy = 0
section(page_settings, "KEYBINDS", sy); sy += 20
make("TextLabel", {
    Size = UDim2.new(1, 0, 0, 60), Position = UDim2.fromOffset(0, sy),
    BackgroundTransparency = 1,
    Text = "RightShift — Fling toggle\nRightControl — Ocultar/Mostrar panel rápido",
    Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = Palette.text_dim,
    TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
    Parent = page_settings,
})
sy += 70

section(page_settings, "STATE", sy); sy += 20
local state_label = make("TextLabel", {
    Size = UDim2.new(1, 0, 0, 60), Position = UDim2.fromOffset(0, sy),
    BackgroundTransparency = 1, Text = "",
    Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = Palette.text_dim,
    TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
    Parent = page_settings,
})

task.spawn(function()
    while state_label.Parent do
        state_label.Text = string.format(
            "Role: %s\nSession: %s\nExecutor: %s\nWebhook: enabled",
            state.my_role, session_string(), state.executor_name
        )
        task.wait(1)
    end
end)

--=============================================================
-- PAGE: REPORT
--=============================================================

local page_report = make_page("report")
local ry = 0
section(page_report, "REPORTAR BUG", ry); ry += 20

local report_box = make("TextBox", {
    Size = UDim2.new(1, 0, 0, 140), Position = UDim2.fromOffset(0, ry),
    BackgroundColor3 = Palette.bg3, BorderSizePixel = 0, Text = "",
    PlaceholderText = "Describe el bug...", PlaceholderColor3 = Palette.text_dim,
    TextColor3 = Palette.text, Font = Enum.Font.Gotham, TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
    ClearTextOnFocus = false, MultiLine = true, Parent = page_report,
}, { corner(6), stroke(Palette.stroke, 1) })
make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8),
    PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), Parent = report_box })
ry += 150

local submit_btn = make("TextButton", {
    Size = UDim2.new(0, 140, 0, 32), Position = UDim2.fromOffset(0, ry),
    BackgroundColor3 = Palette.accent, Text = "Enviar Reporte", TextColor3 = Palette.text,
    Font = Enum.Font.GothamBold, TextSize = 11, AutoButtonColor = false,
    BorderSizePixel = 0, Parent = page_report,
}, { corner(6) })

local feedback = make("TextLabel", {
    Size = UDim2.new(1, -150, 0, 32), Position = UDim2.fromOffset(150, ry),
    BackgroundTransparency = 1, Text = "", Font = Enum.Font.GothamMedium,
    TextSize = 11, TextColor3 = Palette.success, TextXAlignment = Enum.TextXAlignment.Left,
    Parent = page_report,
})

submit_btn.MouseEnter:Connect(function() tween(submit_btn, 0.15, { BackgroundColor3 = Palette.accent2 }) end)
submit_btn.MouseLeave:Connect(function() tween(submit_btn, 0.15, { BackgroundColor3 = Palette.accent }) end)

local rcooldown = false
submit_btn.MouseButton1Click:Connect(function()
    if rcooldown then return end
    local txt = report_box.Text
    if not txt or txt:gsub("%s", "") == "" then
        feedback.TextColor3 = Palette.danger; feedback.Text = "Vacío."; return
    end
    if #txt > Config.MaxReportChars then
        feedback.TextColor3 = Palette.danger
        feedback.Text = ("Muy largo (máx %d)."):format(Config.MaxReportChars); return
    end
    rcooldown = true
    log_report(txt)
    feedback.TextColor3 = Palette.success; feedback.Text = "Enviado."
    report_box.Text = ""
    task.wait(8); rcooldown = false; feedback.Text = ""
end)

--=============================================================
-- PAGE: INFO
--=============================================================

local page_about = make_page("about")
make("TextLabel", {
    Size = UDim2.new(1, 0, 0, 200), BackgroundTransparency = 1,
    Text = string.format(
        "NexusHub v%s\n\nMethod: SkidFling + Role Suite + Farm\nExecutors: Real, Xeno (PC)\nExecutor: %s\nUser: %s (%d)\n\nKeybinds:\n  RightShift — Fling\n  RightControl — Panel rápido\n\nWebhook: enabled\nESP: active",
        Config.Version, state.executor_name, LocalPlayer.Name, LocalPlayer.UserId
    ),
    Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = Palette.text_dim,
    TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
    Parent = page_about,
})

--=============================================================
-- INIT
--=============================================================

set_tab("role")

--=============================================================
-- KEYBINDS
--=============================================================

UserInputService.InputBegan:Connect(function(input, processed)
    if processed then return end
    if input.KeyCode == Config.KeybindFling then
        Flags.FlingAll = not Flags.FlingAll
        if Flags.FlingAll then start_fling() else stop_fling() end
        log_toggle("FlingAll " .. (Flags.FlingAll and "ON" or "OFF"))
    elseif input.KeyCode == Config.KeybindPanel then
        panel.Visible = not panel.Visible
    end
end)

-- quick panel buttons
menu_btn.MouseButton1Click:Connect(function() main.Visible = not main.Visible end)
eye_btn.MouseButton1Click:Connect(function() panel.Visible = false end)

--=============================================================
-- CLEANUP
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

-- Anti-AFK
task.spawn(function()
    local vu = game:GetService("VirtualUser")
    LocalPlayer.Idled:Connect(function()
        if Flags.AntiAFK then
            vu:CaptureController()
            vu:ClickButton2(Vector2.zero)
        end
    end)
end)
